# bobnet

This document is written in ASD-STE100 Simplified Technical English.

## 1. Description

bobnet is a sandbox for AI agents. It uses Docker Compose. An agent in the
sandbox has full permissions inside its container. The agent cannot get access
to the host, except for one folder.

You can use bobnet in two modes:

- Fleet mode. A [firstmate](https://github.com/kunchenguid/firstmate) fleet
  operates on many repositories.
- Checkout mode. One harness (for example, Claude Code or Codex) operates in one
  checkout.

The configuration is in two files: `compose.yaml` and `.env`. The script
`bin/bobnet` selects the folder to mount. Then it starts Compose.

## 2. Design rules

Read these rules before you change bobnet. Other details in this document can
change. These rules must not change.

1. **Purpose.** Agents operate without supervision and with full permissions.
   The host must stay safe. The agent can do all operations inside its
   container. The container can touch only the one folder that it mounts. In
   fleet mode, this folder is the fleet. firstmate clones many repositories
   into it and operates on them at the same time. In checkout mode, this folder
   is one checkout.
2. **Protection of the GitHub App key.** Only the helper container
   (`token-broker`) holds the key. Agents get only tokens that expire in less
   than one hour. Do not make this protection weaker. If a feature makes it
   weaker, remove the feature.
3. **GitHub access is set on GitHub.** In fleet mode, each token gives access to
   all the repositories of one App installation. The App permissions apply. The
   owner sets the installations and the permissions in the GitHub settings. In
   checkout mode, the token gives access to the repository of that checkout
   only.
4. **Only the owner maintains bobnet.** The owner does this from the host, with
   the owner's own git and gh login. Agents and the App must not commit to
   bobnet. bobnet does not mount its own folder, thus agents cannot read its
   `.env` file. If you want agents to change the bobnet code, give them a
   different clone. That clone must not contain a `.env` file or a key.
5. **Obey the terms of each provider.** Each subscription login stays in the
   unchanged CLI of its vendor. bobnet does not send these logins through a
   proxy. bobnet does not move them. Agents can read the logins inside the
   container. This risk is accepted.
6. **Keep it simple.** The configuration is `compose.yaml` and `.env`. Tools are
   npm packages in `.env`. The command `bobnet update` updates all items. Use
   standard images and Compose functions. Do not add custom code if a standard
   function can do the task.

## 3. Commands

| Command | Result |
|---|---|
| `bobnet build` | Builds the images. Do this after you change `BOBNET_NPM_PACKAGES`. |
| `bobnet update` | Updates all items. Refer to [Section 8.4](#84-update-all-items). |
| `bobnet herdr` | Starts Herdr in fleet mode, from any folder. |
| `bobnet pi` | Starts Pi in fleet mode, from any folder. |
| `bobnet --fleet <command>` | Starts a different command in fleet mode. |
| `bobnet claude` | Starts Claude Code in checkout mode, in the current checkout. |
| `bobnet codex` | Starts Codex in checkout mode, in the current checkout. |
| `bobnet bash` | Starts a shell in checkout mode, in the current checkout. |
| `bobnet bash -lc 'gh auth status'` | Starts one shell command in checkout mode. |

All commands other than `build`, `update`, `herdr`, `pi` and `--fleet` start in
checkout mode.

## 4. Modes

| | Fleet mode | Checkout mode |
|---|---|---|
| Commands | `bobnet herdr`, `bobnet pi`, `bobnet --fleet <command>` | All other commands |
| Use | firstmate and its crew (Pi, Codex and other harnesses) | One harness in one checkout, for example Claude Code |
| Folder at `/work` | `BOBNET_FLEET` (your firstmate clone). The current folder has no effect. | The top level of the current checkout. If the current folder is not a checkout, bobnet mounts the folder. |
| GitHub tokens | One token for each account that has the App installed. Each token gives access to the repositories of that installation. | One token for the github.com `origin` of the checkout. If there is no github.com `origin`, there is no token and the broker does not start. |
| Home volume | `bobnet-fleet-home` | `bobnet-home` |

### 4.1 Fleet mode

To start a fleet session, do these steps:

1. Type `bobnet herdr`.
2. In the Herdr pane, type `pi`.

firstmate finds Herdr. It clones the projects that you name into
`/work/projects/`. Each crewmate operates in its own Herdr tab and in its own
treehouse worktree. All of this occurs inside the container. bobnet does not
mount your own checkouts. firstmate uses its own clones.

To give firstmate a repository, tell firstmate its GitHub name. For example:

> Add `ausjm/foo`.

firstmate clones the repository from GitHub. Crewmates push branches and open
pull requests with the tokens of the broker. You merge the pull requests on
GitHub. Then you pull the changes into your own checkout.

A repository that is only on your computer cannot go into the fleet, because
the fleet cannot see your checkouts. First, push the repository to a private
GitHub repository. Then give it to firstmate.

If you type `bobnet pi` directly, the container starts a Herdr server for Pi. If
there is no Herdr workspace, the container makes one at `/work` with the label
`bobnet`.

### 4.2 Separate home volumes

Each mode has its own home volume. Thus, the logins that you use in checkout
mode are not available to the fleet. For example, firstmate cannot start a
Claude Code crewmate with your Claude subscription, because that login is not in
the fleet home volume.

Set the crew harness of firstmate (`config/crew-harness` in the fleet) to a
harness that has a login in the fleet home volume.

## 5. Components and access

| Container | Contents | What the agent can do |
|---|---|---|
| `bobnet` | Your harnesses. `/work` (the mounted folder, read and write). The home volume of the mode, with the saved login of each CLI. | All operations inside the container. This includes to read the saved logins. |
| `token-broker` | The GitHub App key, as a Compose secret. | Read only the tokens that the broker makes: one for each installed account (fleet mode) or one for one repository (checkout mode). Each token expires in less than one hour. |

### 5.1 Protection of the `bobnet` container

- The container does not have the Docker socket.
- The container operates with your UID.
- All Linux capabilities are removed. `no-new-privileges` is set.
- Only `/work` comes from your host. The `skills/` and `harness/` folders of
  this project are also mounted, but they are read-only. Refer to
  [Section 10](#10-skills-and-harness-settings).
- The token volume is read-only in this container.

### 5.2 Protection of the `token-broker` container

- The broker does not mount `/work`. `bin/bobnet` gives the scope to the broker.
- The root filesystem of the broker is read-only.
- The broker operates with your UID. All capabilities are removed.
  `no-new-privileges` is set.
- The broker and the `bobnet` container are on different Docker networks. They
  share only the token volume.

### 5.3 Folders that bobnet does not mount

`bin/bobnet` does not mount a folder if the folder contains one of these items:

- This project (and thus its `.env` file).
- The GitHub App key.
- `~/.ssh`.

Thus, an agent cannot read or commit these items through `/work`.

In checkout mode, bobnet also does not mount these folders:

- A linked worktree of the host. The `.git` file of a linked worktree points
  outside the mount, thus git does not operate. Make worktrees inside the
  container.
- A folder that contains checkouts, for example `~/src/work`. Go into one
  repository with `cd`, then start bobnet.

NOTE: bobnet looks for checkouts at a depth of two or three folders below the
current folder only.

### 5.4 Risks

bobnet gives protection against these risks:

- A compromised agent, or an agent with a prompt injection, sends your GitHub
  App key out of the sandbox.
- An agent gets access to a part of the host outside `/work`.

bobnet does not give protection against these risks:

- An agent reads the saved subscription logins in the home volume. Each CLI must
  keep its own login, because of the provider terms.
- An agent reads the GitHub tokens. These tokens expire in less than one hour.
- An agent sends data out of the container. Outbound network access has no
  limits. Thus, an agent can send out all data that it can read.
- In fleet mode, the tokens can read and push to all repositories of all
  installations.
- In fleet mode, all crewmates share `/work`. Thus, one crewmate can change the
  worktree of a different crewmate.
- In checkout mode, an agent can read all files in the checkout. This includes
  files that git ignores, for example `.env`.
- Agents can change files that run on the host later, for example git hooks,
  `.git/config`, `package.json` scripts and `Makefile`. If you run the code of
  an agent on the host, you trust that code. Run and test agent code in bobnet.

CAUTION: DO NOT KEEP PRODUCTION SECRETS IN A `.env` FILE IN A CHECKOUT. USE
DEVELOPMENT KEYS OR KEYS WITH A LIMITED SCOPE. IF AN AGENT CAN READ A FILE, IT
CAN SEND THE FILE OUT.

CAUTION: RUN ALL AI HARNESSES INSIDE BOBNET. DO NOT START A HARNESS DIRECTLY ON
THE HOST. A HARNESS ON THE HOST OPERATES WITH YOUR USER, THUS IT CAN READ THE
BOBNET `.env` FILE AND THE GITHUB APP KEY. IF YOUR USER IS IN THE `docker`
GROUP, IT CAN GET ACCESS TO ALL OF THE HOST. A DIFFERENT LOCATION OR DIFFERENT
FILE PERMISSIONS DO NOT PREVENT THIS.

CAUTION: DO NOT PUT SECRETS IN THE BOBNET `.env` FILE. KEEP THE GITHUB APP KEY
IN `BOBNET_SECRETS_DIR`.

CAUTION: USE BRANCH PROTECTION ON GITHUB. IT IS THE LAST PROTECTION AGAINST
DAMAGE TO YOUR REPOSITORIES.

CAUTION: IF YOU THINK THAT A LOGIN IS COMPROMISED, REVOKE IT ON THE ACCOUNT PAGE
OF THE PROVIDER.

## 6. Setup

### 6.1 Install bobnet

1. Make the secrets folder:

   ```bash
   mkdir -m 700 -p ~/.config/bobnet
   ```

2. Copy the GitHub App key into the secrets folder:

   ```bash
   cp /path/to/key.pem ~/.config/bobnet/github-app.pem
   ```

3. Set the permissions of the key:

   ```bash
   chmod 600 ~/.config/bobnet/github-app.pem
   ```

4. Make the `.env` file:

   ```bash
   cp .env.example .env && chmod 600 .env
   ```

5. In `.env`, set the values. Refer to [Section 7](#7-configuration).
6. Put `bobnet` on your `PATH`:

   ```bash
   ln -sfn "$PWD/bin/bobnet" ~/.local/bin/bobnet
   ```

7. Build the images:

   ```bash
   bobnet build
   ```

8. Clone firstmate. This clone is the fleet:

   ```bash
   git clone https://github.com/kunchenguid/firstmate ~/src/firstmate
   ```

9. In `.env`, set `BOBNET_FLEET` to the path of this clone.

### 6.2 Install the GitHub App

1. Install the GitHub App on the repositories that the fleet can change.
   Select "Only select repositories" to keep the list clear.
2. Give the App the permissions that the agents need.
3. Install the App on each account or organization that the fleet must get
   access to.

NOTE: To install the App on an account that does not own it, set the App to
allow installation on all accounts.

## 7. Configuration

Set these values in `.env`:

| Variable | Function |
|---|---|
| `GITHUB_APP_ID` | The ID of the GitHub App. Necessary. |
| `GIT_BOT_NAME` | The git author and committer name for agent commits. |
| `GIT_BOT_EMAIL` | The git author and committer email for agent commits. |
| `BOBNET_FLEET` | The path of the fleet (your firstmate clone). Necessary for fleet mode. |
| `BOBNET_NPM_PACKAGES` | The npm packages in the image. Refer to [Section 8](#8-software). |
| `BOBNET_NPM_EXTRAS` | The npm packages that bobnet installs at start. Refer to [Section 8](#8-software). |
| `BOBNET_SECRETS_DIR` | The folder of the App key. The default is `~/.config/bobnet`. |
| `GITHUB_APP_PEM` | The file name of the App key in `BOBNET_SECRETS_DIR`. The default is `github-app.pem`. |

If a value in `.env` is empty, the container removes the related variable. For
example, if `GIT_BOT_NAME` is empty, git uses its own settings.

## 8. Software

### 8.1 Software in the image

The image is based on `node:22-bookworm`. It contains these tools:

- git, gh, jq, ripgrep, curl, openssl, tmux and procps.
- Herdr. The build gets the latest stable release.
- treehouse and no-mistakes (the native tools of firstmate). The build gets the
  latest releases.
- The npm packages in `BOBNET_NPM_PACKAGES`.

To change the npm packages in the image, do these steps:

1. In `.env`, change `BOBNET_NPM_PACKAGES`.
2. Type `bobnet build`.

To use a specified version, write `pkg@1.2.3`.

firstmate needs these packages in `BOBNET_NPM_PACKAGES`: `gh-axi`, `lavish-axi`,
`tasks-axi` and `quota-axi`.

The CLIs in the container do not update themselves. Use `bobnet update` to
update them.

### 8.2 Extra packages at start

bobnet installs `BOBNET_NPM_EXTRAS` into the `bobnet-npm-extras` volume when a
session starts. It does this only if the list changed. If you remove a package
from the list, bobnet removes the package from the volume. Extra packages have
priority over packages in the image.

If the installation fails, the session continues without the extra packages.

To use a package one time, put the value on the command line:

```bash
BOBNET_NPM_EXTRAS="some-tool" bobnet bash
```

### 8.3 Pi and Herdr

If the npm package `@andrewjacop/pi-herdr` is installed, bobnet adds it to the
Pi extensions at start. The package can be in the image or in the extra
packages.

### 8.4 Update all items

`bobnet update` does these steps:

1. If this project is a git checkout with an upstream branch, it does
   `git pull --ff-only`. Then it starts again with the new version of the
   script.
2. It builds the images again with no cache. It gets the latest base images,
   Herdr, treehouse, no-mistakes and npm packages.
3. It removes the record of the extra packages. Thus, bobnet installs the
   latest versions of `BOBNET_NPM_EXTRAS` at the next start.

## 9. Models and logins

### 9.1 Subscriptions

Subscriptions are, for example, Claude Pro or Max for Claude Code, or ChatGPT
for Codex. Log in one time from inside the container, in the mode that you will
use.

- `bobnet claude` saves the login in `bobnet-home`. All checkouts share this
  volume.
- `bobnet pi` (then `/login`) saves the login in `bobnet-fleet-home`.
- For other CLIs in the fleet, log in through `bobnet --fleet bash`. For
  example, type `codex login --device-auth`.

### 9.2 Terms of the providers

Pi must not use a Claude subscription. The Anthropic terms do not permit this.
Give Pi a subscription that permits tools from other companies. In Pi, the
ChatGPT login is the `openai-codex` provider (`/login` inside Pi).

CAUTION: DO NOT LOG IN TO `claude` IN FLEET MODE. KEEP CLAUDE CODE OUT OF THE
FLEET.

### 9.3 Browser logins to `localhost:1455`

Some browser logins send you to `localhost:1455`. Pi's OpenAI logins and the
Codex CLI do this. This address does not get to the container. bobnet does not
publish that port, and the CLI listens only on the loopback of the container.

To log in to OpenAI in Pi, do these steps:

1. Select *OpenAI*.
2. Sign in on the browser page.
3. Copy the address of the failed browser page. It starts with
   `http://localhost:1455/auth/callback?`.
4. Paste the address into the Pi prompt.

As an alternative, select *OpenAI Codex (legacy)*, then *Device code login*.

For the Codex CLI, type `codex login --device-auth`.

## 10. Skills and harness settings

bobnet mounts two folders of this project into the container. Both are
read-only.

| Folder | Mount point | Function |
|---|---|---|
| `skills/` | `~/.agents/skills` | Agent skills. bobnet links this folder to `~/.claude/skills` and to `~/.pi/agent/skills`. |
| `harness/` | `/run/bobnet-harness` | Settings for each harness. At start, bobnet merges them into the settings in the home volume. |

bobnet merges these harness files, if they exist:

| Source | Destination |
|---|---|
| `harness/claude/settings.json` | `~/.claude/settings.json` |
| `harness/pi/settings.json` | `~/.pi/agent/settings.json` |
| `harness/pi/models.json` | `~/.pi/agent/models.json` |

The values in `harness/` have priority over the values in the home volume.

The current `harness/claude/settings.json` sets the Claude Code status line to
`ccstatusline`. Put `ccstatusline` in `BOBNET_NPM_PACKAGES` or in
`BOBNET_NPM_EXTRAS`.

The `skills/` folder contains these skills: `drift-audit`, `gh-axi`,
`grill-me`, `grill-with-docs`, `next-issue`, `tdd`, `to-issues` and `to-prd`.

## 11. GitHub tokens

### 11.1 How the broker makes tokens

The broker keeps one token for each account in `/run/bobnet/tokens/<account>`.
The token of the first account (in alphabetical order) is also the default
token, `/run/bobnet/token`.

Tokens expire after one hour. The broker makes new tokens each 45 minutes. If
this fails, the broker tries again each minute.

In fleet mode, the session starts only if the broker gets a token for each
installed account.

### 11.2 How git and gh select a token

`git` and `gh` read the token again at each command. They select the token from
the owner of the repository.

`git` finds the owner from the URL of the remote. bobnet changes SSH GitHub
URLs (`git@github.com:` and `ssh://git@github.com/`) to HTTPS. Thus, the token
also operates for remotes with SSH URLs.

`gh` finds the owner from the first of these items that it finds:

1. `-R` or `--repo`.
2. A `gh api repos/<owner>/...` path.
3. A `gh repo <command> owner/repo` argument.
4. `GH_REPO`.
5. The `origin` of the current checkout.

If `gh` finds no owner, it uses the default token. To use the correct token,
start `gh` inside the checkout, or use `-R owner/repo`.

## 12. State

| Volume | Scope | Contents |
|---|---|---|
| `bobnet-home` | All checkout sessions | CLI logins, harness settings |
| `bobnet-fleet-home` | The fleet | CLI logins, harness settings |
| `bobnet-npm-extras` | All sessions | Extra packages |
| `<project>_herdr` | One workspace | Herdr layout |
| `<project>_bobnet-run` | One session | The GitHub tokens (tmpfs, removed at the end of the session) |

The session stops when the foreground command stops. If you detach from Herdr,
the session also stops.

If a different session for the same workspace continues to operate, bobnet does
not stop the broker.

To start again with an empty home, remove the home volume:

```bash
docker volume rm bobnet-home        # or bobnet-fleet-home
```

The fleet keeps its own state (`projects/`, `state/` and `data/` of firstmate)
in `BOBNET_FLEET` on the host. This state stays after the session stops.

## 13. Lavish links

Each session publishes one port on the host loopback. bobnet uses the first
free port from 4387 to 4486. The port number is the same inside and outside the
container. Thus, the links that Lavish shows operate on the host.

## 14. Troubleshooting

| Problem | Possible cause | Remedy |
|---|---|---|
| The broker cannot make a token. bobnet shows the broker log. | The App is not installed on the repository. | Install the App on the repository. Refer to [Section 6.2](#62-install-the-github-app). |
| | `GITHUB_APP_ID` is incorrect. | Correct `GITHUB_APP_ID` in `.env`. |
| | The host clock is incorrect. | Correct the host clock. |
| `refusing to mount ...: it holds checkouts` | The current folder contains checkouts. | Go into one checkout with `cd`. |
| `launch from a normal checkout` | The current folder is a linked worktree. | Start bobnet from the main checkout. Make worktrees inside the container. |
| `refusing to mount ...: it contains ...` | The folder contains this project, the App key or `~/.ssh`. | Start bobnet from a different folder. |
| `missing GitHub App key` | The key is not at the expected path. | Make sure that `BOBNET_SECRETS_DIR` and `GITHUB_APP_PEM` are correct. |
| `gh: no GitHub token in this session` | The checkout has no github.com `origin`. | Add a github.com `origin`, then start bobnet again. |
