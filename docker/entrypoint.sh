#!/bin/sh
set -eu
umask 077
HARNESS=/run/bobnet-harness
EXTRAS=/opt/npm-extras

# Compose passes unset .env values as empty strings; git would treat "" as set.
for k in GIT_AUTHOR_NAME GIT_COMMITTER_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_EMAIL; do
  eval "[ -n \"\${$k:-}\" ] || unset $k"
done

# Lavish treats wildcard hosts as loopback-only, which Docker's port forwarding
# can't reach; a concrete address makes it listen there plus loopback.
LAVISH_AXI_HOST="$(hostname -i | cut -d' ' -f1)"
export LAVISH_AXI_HOST

merge_json() {
  src="$1"; dst="$2"
  [ -f "$src" ] || return 0
  mkdir -p "$(dirname "$dst")"
  tmp="$(mktemp "$dst.XXXXXX")"
  if [ -f "$dst" ]; then
    jq -s '.[0] * .[1]' "$dst" "$src" > "$tmp" || { rm -f "$tmp"; return 1; }
  else
    cp "$src" "$tmp"
  fi
  mv "$tmp" "$dst"
}

# Reinstall BOBNET_NPM_EXTRAS only when the list changes; removed packages go away.
install_extras() {
  want="$(printf '%s\n' ${BOBNET_NPM_EXTRAS:-} | sort -u)"
  have="$(cat "$EXTRAS/.installed" 2>/dev/null || true)"
  [ "$want" != "$have" ] || return 0
  rm -rf "$EXTRAS/bin" "$EXTRAS/lib" "$EXTRAS/.installed"
  [ -n "$want" ] || return 0
  echo "bobnet: installing extras:" $want >&2
  if npm install -g --prefix "$EXTRAS" --no-fund --no-audit --no-update-notifier $want >&2; then
    printf '%s\n' "$want" > "$EXTRAS/.installed"
  else
    echo 'bobnet: extras install failed; continuing without them' >&2
  fi
}

# Sessions share logins. Serialize initialization so concurrent starts don't
# overwrite each other's configuration while wiring the tools.
mkdir -p "$HOME/.claude" "$HOME/.pi/agent"
exec 9>"$HOME/.bobnet-init.lock"
flock 9
install_extras
if [ -d "$HOME/.agents/skills" ]; then
  ln -sfnT "$HOME/.agents/skills" "$HOME/.claude/skills"
  ln -sfnT "$HOME/.agents/skills" "$HOME/.pi/agent/skills"
fi
merge_json "$HARNESS/claude/settings.json" "$HOME/.claude/settings.json"
merge_json "$HARNESS/pi/settings.json" "$HOME/.pi/agent/settings.json"
merge_json "$HARNESS/pi/models.json" "$HOME/.pi/agent/models.json"

# Register pi-herdr with Pi if it is installed, baked or as an extra.
settings="$HOME/.pi/agent/settings.json"
[ -f "$settings" ] || printf '{}\n' > "$settings"
for root in "$(npm root -g)" "$EXTRAS/lib/node_modules"; do
  extension="$root/@andrewjacop/pi-herdr/src/index.ts"
  [ -f "$extension" ] || continue
  tmp="$(mktemp "$settings.XXXXXX")"
  jq --arg ext "$extension" '.extensions = ((.extensions // []) + [$ext] | unique)' "$settings" > "$tmp"
  mv "$tmp" "$settings"
  break
done

flock -u 9
exec 9>&-

# Direct Pi launches get a local Herdr server for the extension. Running `herdr`
# itself starts its server normally; a shell can launch either CLI directly.
if [ "${1:-}" = pi ] && command -v herdr >/dev/null; then
  herdr server > /tmp/herdr-server.log 2>&1 &
  server_pid=$!
  count=0
  until herdr workspace list > /tmp/herdr-workspaces.json 2>/dev/null; do
    count=$((count + 1))
    if [ "$count" -ge 100 ] || ! kill -0 "$server_pid" 2>/dev/null; then
      cat /tmp/herdr-server.log >&2
      echo 'Herdr could not start' >&2
      exit 1
    fi
    sleep 0.1
  done
  if ! jq -e '.. | objects | select(has("workspace_id"))' /tmp/herdr-workspaces.json >/dev/null; then
    herdr workspace create --cwd /work --label bobnet >/dev/null
  fi
fi
exec "$@"
