# bobnet

A sandboxed container per repository for running Pi, Herdr and worker harnesses
(Claude Code, Codex, OpenCode) with full permissions. The configuration is
`compose.yaml` plus `.env`; `bin/bobnet` just points compose at the repo you're in.

```text
bobnet build              # build images (after editing BOBNET_NPM_PACKAGES)
bobnet update             # update everything: git pull this project, rebuild
                          # images with the newest base, Herdr and npm packages,
                          # and refresh BOBNET_NPM_EXTRAS on next start
bobnet herdr | pi | bash  # run inside the repo you're cd'd into
bobnet bash -lc 'gh auth status'
```

## Design intent

Read this before changing bobnet. The details below may drift; these shouldn't.

- **Purpose:** let agents run unattended with full permissions while the host
  stays protected. The agent may do anything inside its container; the
  container may touch nothing on the host except the one repo it was launched in.
- **The GitHub App key never enters an agent's reach.** Only a helper container
  holds it; agents get short-lived tokens limited to one repo. This is
  non-negotiable: prefer dropping a feature over weakening it.
- **bobnet is maintained from the host by its owner, never by agents or the
  App.** Committing, pushing and creating its repo use the owner's own git/gh
  login. bobnet refuses to open its own folder, so its `.env` stays unseen. To
  let agents work on bobnet's code, use a separate clone that has no `.env` or
  key in it.
- **Stay within each provider's terms.** Subscription logins stay inside each
  vendor's own unmodified CLI; nothing proxies or relocates them. Logins being
  readable inside the container is an accepted trade-off.
- **Simplicity first:** configuration is `compose.yaml` plus `.env`, tools are
  npm packages listed in `.env`, and `bobnet update` refreshes everything in one
  command. Prefer stock images and Compose features over custom code.

## What can reach what

| Container | Holds | The agent can |
|---|---|---|
| `bobnet` | Your harnesses; `/work` (the repo, read-write); the `bobnet-home` volume with each CLI's saved login | Do anything inside, including read the saved logins |
| `token-broker` | The GitHub App key, as a compose secret | Read only the token it produces: works on this one repo, expires within the hour |

The bobnet container has no Docker socket, runs as your UID with all
capabilities dropped and `no-new-privileges`, and only `/work` comes from your
host. `bin/bobnet` refuses to mount a workspace that contains this project (its
`.env`) or the App key, so an agent can't read or commit them through `/work`.

**What this protects against:** a compromised or prompt-injected agent taking
your GitHub App key out of the sandbox. **What it doesn't:** saved
subscription logins in `bobnet-home` (each CLI must hold its own login under
the providers' terms), and the short-lived GitHub token. Outbound network
access is unrestricted, so anything readable inside can be sent out. Revoke
logins from each provider's account page if you suspect a leak.

## Choosing software

- **`BOBNET_NPM_PACKAGES`** is baked into the image. Edit `.env`, then `bobnet build`.
  Pin versions with `pkg@1.2.3`.
- **`BOBNET_NPM_EXTRAS`** is installed at startup into the `bobnet-npm-extras`
  volume, only when the list changes. Removed entries are uninstalled. A one-off
  works too: `BOBNET_NPM_EXTRAS="some-tool" bobnet bash`.

## Models

- **Subscriptions** (Claude Pro/Max for Claude Code, ChatGPT for Codex, ...): log
  in once from inside the container (`bobnet bash`, then `claude` / `codex`). The
  login is saved in `bobnet-home` and shared by every repo.
- Pi itself may not use a Claude subscription (Anthropic's terms). Give it a
  subscription whose terms allow third-party tools; Pi's ChatGPT login is the
  `openai-codex` provider (`/login` inside Pi). Claude Code and Codex workers
  spawned by Pi use their own saved logins.

## Setup

```bash
mkdir -m 700 -p ~/.config/bobnet
cp /path/to/key.pem ~/.config/bobnet/github-app.pem
chmod 600 ~/.config/bobnet/github-app.pem
cp .env.example .env && chmod 600 .env   # GITHUB_APP_ID, bot name/email
ln -sfn "$PWD/bin/bobnet" ~/.local/bin/bobnet
bobnet build
```

## State

| Volume | Scope | Contents |
|---|---|---|
| `bobnet-home` | all repos | CLI logins, harness settings |
| `bobnet-npm-extras` | all repos | runtime extras |
| `<project>_herdr` | one repo | Herdr layout |
| `<project>_bobnet-run` | one session | the GitHub token (tmpfs, removed on exit) |

Ending the foreground command ends the session; detaching from Herdr does too.
To start over: `docker volume rm bobnet-home`.

## Notes

- Lavish's links work as printed: each session publishes the first free port
  from 4387 on host loopback, under the same number inside the container.
- Launch from a normal checkout. Linked host worktrees are rejected; create
  worktrees inside the container.
- If the broker can't mint a token, its log is printed. The usual causes are the
  App not installed on the repo, a wrong `GITHUB_APP_ID`, or host clock skew.
