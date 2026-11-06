#!/usr/bin/env bash
# Mints GitHub App installation tokens and keeps them fresh, one per account
# (installation) in /run/bobnet/tokens/<account>; git and gh pick by the repo's
# owner. Only this container can read the App key. bin/bobnet picks the scope:
#   BOBNET_REPOSITORY=owner/repo  that one repo (a checkout session)
#   unset                         every account the App is installed on, each
#                                 token covering that installation's repos (the fleet)
# /run/bobnet/token is the default for calls with no repo to go by.
set -euo pipefail
API="https://api.github.com"
OUT=/run/bobnet
die() { echo "token-broker: $*" >&2; exit 1; }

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

api() {
  local path="$1"; shift
  curl --connect-timeout 10 --max-time 60 -sf -H "Authorization: Bearer $(app_jwt)" \
    -H "Accept: application/vnd.github+json" "$@" "$API$path"
}

# Prints "<installation id> <account>" per line for this session's scope.
find_installations() {
  local id
  if [[ -n "${BOBNET_REPOSITORY:-}" ]]; then
    id="$(api "/repos/$BOBNET_REPOSITORY/installation" | jq -er 'select(.id | type == "number") | .id')" \
      || { echo "token-broker: cannot find App installation for $BOBNET_REPOSITORY" >&2; return 1; }
    echo "$id ${BOBNET_REPOSITORY%%/*}"
    return
  fi
  api "/app/installations?per_page=100" | jq -er 'sort_by(.account.login | ascii_downcase)
      | if length == 0 then error("none") else .[] | "\(.id) \(.account.login)" end' \
    || { echo "token-broker: cannot list App installations, or there are none" >&2; return 1; }
}

mint_token() {
  # A checkout session is explicitly scoped to that repo, even if the App is
  # installed on many; the fleet gets everything each installation covers.
  local body='{}'
  [[ -z "${BOBNET_REPOSITORY:-}" ]] || body="{\"repositories\":[\"${BOBNET_REPOSITORY#*/}\"]}"
  api "/app/installations/$1/access_tokens" -X POST -d "$body" \
    | jq -er '.token | select(type == "string" and length > 0)'
}

write_tokens() {
  local id account tmp failed=0 first=1
  mkdir -p "$OUT/tokens"
  while read -r id account; do
    account="$(printf %s "$account" | tr '[:upper:]' '[:lower:]')"
    tmp="$OUT/tokens/.$account.tmp"
    if mint_token "$id" > "$tmp"; then
      chmod 600 "$tmp"
      # The first account (alphabetically) is also the default.
      if (( first )); then cp -p "$tmp" "$OUT/.token.tmp" && mv "$OUT/.token.tmp" "$OUT/token"; fi
      mv "$tmp" "$OUT/tokens/$account"
    else
      rm -f "$tmp"
      echo "token-broker: could not mint a token for $account" >&2
      failed=1
    fi
    first=0
  done <<<"$INSTALLATIONS"
  return "$failed"
}

umask 077
INSTALLATIONS="$(find_installations)" || die "could not find the App installations for this session"
SCOPE="${BOBNET_REPOSITORY:-$(cut -d' ' -f2 <<<"$INSTALLATIONS" | paste -sd, -)}"
write_tokens || die "could not mint GitHub tokens for $SCOPE"
printf '%s\n' "$SCOPE" > "$OUT/repository"
echo "token-broker: serving $SCOPE" >&2

# Tokens last an hour; refresh every 45 minutes, retry each minute on failure.
sleeper=""
trap '[[ -z "$sleeper" ]] || kill "$sleeper" 2>/dev/null; exit 0' TERM INT
delay=2700
while true; do
  sleep "$delay" & sleeper=$!
  wait "$sleeper"
  sleeper=""
  if write_tokens; then
    delay=2700
  else
    echo "token-broker: token refresh failed; retrying in 60 seconds" >&2
    delay=60
  fi
done
