# bobnet test status

Where testing stands as of 2026-10-27. Run every check from a repo the GitHub
App is installed on (`~/Documents/projects/commercial-rei` so far).

## Results

| # | Test | Status | Notes |
|---|---|---|---|
| 1 | Setup: new App key, `.env`, `bobnet build` | ✅ Done | |
| A | GitHub access: `gh auth status`, `git ls-remote`, `gh-axi pr list` | ✅ Passed | Needed **Pull requests** permission on the App, accepted on the org installation |
| B | Secrets not visible inside the container | ⬜ Not reported | |
| C | Subscription logins: `claude`, `codex`, `pi` | ⬜ Not reported | Pi's own model is still undecided (see #5) |
| D | Logins survive a restart; files in `/work` owned by you | ⬜ Not reported | |
| 4 (E) | Push with the bot identity | ✅ Passed | |
| 5 (F) | Pi directs a Claude Code worker through Herdr | ⏸ Blocked | Pi isn't configured yet; it can't use the Claude subscription (Anthropic's terms) |
| 6 (G) | Token refreshes itself (session over 45–60 min) | ⬜ Not reported | The session running this test was likely closed during #7; rerun it |
| 7 (H) | Extra npm packages + Lavish UI on the host | ✅ Passed | Needed three fixes (below) |
| 8 (I) | Cleanup after exit; `bobnet update` | ⬜ Not reported | |

## Pick up here

### B. Secrets not visible (inside `bobnet bash`)
```bash
ls /run/secrets                                     # should fail
env | grep -i -E 'key|pem|app_id'                   # should print nothing
find / -name '*.pem' -path '*github*' 2>/dev/null   # should print nothing
```

### C + D. Logins and persistence
```bash
bobnet bash        # inside: run claude, codex (and pi /login once decided), log in, exit
bobnet bash -lc 'claude --version'                  # must not ask to log in again
bobnet bash -lc 'touch /work/.bobnet-test'; ls -l .bobnet-test; rm .bobnet-test   # owned by you
```

### 5. Pi + Herdr workers (after Pi has a model)
```bash
bobnet herdr
# in the pane:
cd /work
pi -p "Reply with just: pi ok"
claude -p "Reply with just: claude ok"
herdr agent --help
pi        # then /subagents, then ask Pi to spawn a read-only claude worker
          # that summarizes README.md and reports back
```
Expected: a new pane runs Claude Code, Pi receives the summary, and `git status` shows no changes.
If it fails, note Pi's error (`HERDR_UNAVAILABLE` / `HERDR_TOO_OLD`), what the worker pane shows, and `herdr status`.

### 6. Token refresh
```bash
bobnet bash
stat -c 'token written: %y' /run/bobnet/token; sha256sum /run/bobnet/token | cut -c1-12
# after 46+ minutes: timestamp and fingerprint change
# after 60+ minutes: gh auth status, git ls-remote origin HEAD, gh-axi pr list all still work
```
Broker log (host): `docker logs -f bobnet-vexa-ventures-llc--commercial-rei-token-broker-1`.
It prints nothing on a successful refresh, only on a failure.

### 8. Cleanup + update (exit all sessions first)
```bash
docker ps -a --format '{{.Names}}' | grep bobnet || echo "no bobnet containers"
docker network ls --format '{{.Name}}' | grep bobnet || echo "no bobnet networks"
docker volume ls --format '{{.Name}}' | grep bobnet   # only bobnet-home, bobnet-npm-extras, *_herdr
bobnet update                                         # ends with "bobnet: up to date"
bobnet bash -lc 'claude --version; codex --version; pi --version; herdr --version; gh auth status 2>&1 | head -2'
```

## Fixed during testing

- **Lavish unreachable from the host:** Lavish treats `LAVISH_AXI_HOST=0.0.0.0` as
  loopback-only. The entrypoint now sets it to the container's IP address.
- **Lavish links used the wrong port:** `bin/bobnet` picks a free port from 4387
  and publishes it under the same number inside and out, so printed links work as-is.
- **Lavish 400 error:** concurrent sessions shared `~/.lavish-axi/state.json` in
  `bobnet-home`. State is now per container (`LAVISH_AXI_STATE_DIR=/tmp/lavish-axi`).

## Open items

- [ ] Commit the uncommitted fixes in `~/bobnet` (the Lavish changes and this file).
- [ ] Push `~/bobnet` to GitHub (private). This enables the `git pull` step of `bobnet update`.
- [ ] Decide Pi's own model provider within each provider's terms, then run #5.
- [ ] OpenCode config: `harness/opencode/opencode.json` was dropped from bobnet
      (the original is still in `~/agent-container/harness/opencode/`). Restore it
      if you use OpenCode; otherwise it runs with default permissions.
- [ ] Optional: remove the old launchers `~/.local/bin/agent-container` and
      `~/.local/bin/agent-sandbox` once bobnet has replaced them.
- [ ] Known gap: outbound network access from the container is unrestricted, so
      saved logins and the short-lived token could be sent out by a hijacked agent.
