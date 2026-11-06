#!/bin/sh
# gh with the token for the repo it acts on, found in this order: -R/--repo,
# a `gh api` repos/<owner>/... path, a `gh repo <cmd> owner/repo` argument,
# GH_REPO, then the current checkout's origin.
# Re-read on every call, since tokens expire after an hour.
set -e
repo="" prev=""
for a in "$@"; do
  case "$prev" in -R|--repo) repo="$a" ;; esac
  case "$a" in --repo=*) repo="${a#--repo=}" ;; -R?*) repo="${a#-R}" ;; esac
  prev="$a"
done
if [ -z "$repo" ] && [ "${1:-}" = api ]; then
  for a in "$@"; do
    # {owner} placeholders are filled in by gh from GH_REPO or the checkout; see below.
    case "$a" in /repos/\{*|repos/\{*) break ;; /repos/*|repos/*) p="${a#/}"; repo="${p#repos/}"; break ;; esac
  done
fi
# gh repo view|clone|fork|... take the repo as an argument: owner/repo or a URL.
if [ -z "$repo" ] && [ "${1:-}" = repo ]; then
  for a in "$@"; do
    case "$a" in -*) ;; */*) repo="$a"; break ;; esac
  done
fi
[ -n "$repo" ] || repo="${GH_REPO:-}"
[ -n "$repo" ] || repo="$(git remote get-url origin 2>/dev/null || true)"
token="$(bobnet-token "$repo")" || { echo "gh: no GitHub token in this session (no github.com origin)" >&2; exit 1; }
GH_TOKEN="$(cat "$token")"
export GH_TOKEN
exec /usr/bin/gh-real "$@"
