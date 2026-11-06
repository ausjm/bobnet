#!/bin/sh
# git credential helper for github.com: the token for the remote's owner.
# credential.useHttpPath makes git send the repo path (owner/repo.git).
[ "$1" = get ] || exit 0
path=""
while IFS= read -r line; do
  case "$line" in path=*) path="${line#path=}" ;; esac
done
token="$(bobnet-token "$path")" || exit 0
printf 'username=x-access-token\npassword=%s\n' "$(cat "$token")"
