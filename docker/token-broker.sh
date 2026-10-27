#!/usr/bin/env bash
# Mints a GitHub App installation token scoped to the repo mounted at /work and
# keeps /run/bobnet/token fresh. Only this container can read the App key.
set -euo pipefail
API="https://api.github.com"
OUT=/run/bobnet
die() { echo "token-broker: $*" >&2; exit 1; }

# A linked host worktree's .git file can point outside the mounted checkout.
[[ -d /work/.git ]] || die "launch from a normal checkout; create worker worktrees inside the container"
url="$(git -c safe.directory='*' -C /work remote get-url origin)" || die "no origin remote"
if [[ "$url" =~ ^(https://github\.com/|git@github\.com:|ssh://git@github\.com/)([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+)$ ]]; then
  OWNER="${BASH_REMATCH[2]}"; REPO="${BASH_REMATCH[3]%.git}"
else
  die "origin must be a github.com repository"
fi
PEM=/run/secrets/github_app_key
[[ -n "${GITHUB_APP_ID:-}" ]] || die "set GITHUB_APP_ID in .env"
[[ -r "$PEM" ]] || die "cannot read the github_app_key secret"

b64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }

app_jwt() {
  local now iat exp header payload unsigned sig
  # iat backdated 60s to tolerate clock skew; GitHub rejects JWTs over 10 min.
  now="$(date +%s)"; iat=$((now - 60)); exp=$((now + 540))
  header="$(printf '{"alg":"RS256","typ":"JWT"}' | b64url)"
  payload="$(printf '{"iat":%s,"exp":%s,"iss":"%s"}' "$iat" "$exp" "$GITHUB_APP_ID" | b64url)"
  unsigned="$header.$payload"
  sig="$(printf %s "$unsigned" | openssl dgst -sha256 -sign "$PEM" -binary | b64url)"
  printf %s "$unsigned.$sig"
}

mint_token() {
  local jwt inst
  jwt="$(app_jwt)" || return 1
  inst="$(curl --connect-timeout 10 --max-time 60 -sf -H "Authorization: Bearer $jwt" \
          -H "Accept: application/vnd.github+json" \
          "$API/repos/$OWNER/$REPO/installation" | jq -er 'select(.id | type == "number") | .id')" \
    || { echo "token-broker: cannot find App installation for $OWNER/$REPO" >&2; return 1; }
  # Explicitly scoped to this one repo, even if the App is installed on many.
  curl --connect-timeout 10 --max-time 60 -sf -X POST \
    -H "Authorization: Bearer $jwt" \
    -H "Accept: application/vnd.github+json" \
    -d "{\"repositories\":[\"$REPO\"]}" \
    "$API/app/installations/$inst/access_tokens" | jq -er '.token | select(type == "string" and length > 0)'
}

write_token() {
  local tmp="$OUT/.token.tmp"
  if mint_token > "$tmp"; then
    chmod 600 "$tmp"
    mv "$tmp" "$OUT/token"
  else
    rm -f "$tmp"
    return 1
  fi
}

umask 077
write_token || die "could not mint GitHub token for $OWNER/$REPO"
printf '%s/%s\n' "$OWNER" "$REPO" > "$OUT/repository"
echo "token-broker: serving $OWNER/$REPO" >&2

# Tokens last an hour; refresh every 45 minutes, retry each minute on failure.
sleeper=""
trap '[[ -z "$sleeper" ]] || kill "$sleeper" 2>/dev/null; exit 0' TERM INT
delay=2700
while true; do
  sleep "$delay" & sleeper=$!
  wait "$sleeper"
  sleeper=""
  if write_token; then
    delay=2700
  else
    echo "token-broker: token refresh failed; retrying in 60 seconds" >&2
    delay=60
  fi
done
