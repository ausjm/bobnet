#!/bin/sh
# Prints the path of the GitHub token for an account, kept fresh by token-broker:
# that account's token if the session has one, else the default. Exits 1 with
# no token at all (a checkout without a github.com origin).
#   bobnet-token <owner | owner/repo | github URL | "">
set -eu
ref="${1:-}"
ref="${ref#*://}"; ref="${ref#git@github.com:}"; ref="${ref#github.com/}"
account="$(printf %s "${ref%%/*}" | tr '[:upper:]' '[:lower:]')"
if [ -n "$account" ] && [ -s "/run/bobnet/tokens/$account" ]; then
  echo "/run/bobnet/tokens/$account"
elif [ -s /run/bobnet/token ]; then
  echo /run/bobnet/token
else
  exit 1
fi
