# Next steps: pick up here

Last session: 2026-11-30. Do maintenance on the host with your own git login,
by hand. All AI harness work runs inside bobnet (VISION.md, Design Rule #4).

## Where things stand

- **Vision written:** `VISION.md`. Read it before you change bobnet. bobnet is
  the box and the tokens; firstmate is its main tenant and the only thing you
  talk to; bobnet uses firstmate as it is.
- **Fleet mounts only the firstmate folder** at `/work`, as committed in
  `e993cdb`. The 2026-11-06 change that mounted all of `~/src` was dropped:
  it existed only to symlink projects, and it forced bobnet to move out of
  `~/src`. bobnet stays at `~/src/personal/bobnet`.
- **README:** fleet section now says how to add a repo (GitHub name), how work
  comes back (PR, then pull), and that local-only repos need a private GitHub
  repo first. Added the "agent code can run on the host" risk.
- **Not verified:** image build, any real session, firstmate adding a project.

## 1. Commit

```bash
cd ~/src/personal/bobnet
git status                  # expect README.md, NEXT-STEPS.md, VISION.md
git diff
git add README.md NEXT-STEPS.md VISION.md
git commit -m "Add VISION.md; fleet adds repos through GitHub"
git push
```

Decide whether `TESTING.md` is still useful or should be deleted.

## 2. Check .env (by hand, on the host, no AI harness)

All AI harness work runs inside bobnet, and no harness inside bobnet can see
this file, so you do this step yourself.

- `BOBNET_FLEET=/home/tex/src/firstmate` (absolute path; Compose does not
  expand `~`)
- `GITHUB_APP_ID`, `GIT_BOT_NAME`, `GIT_BOT_EMAIL`
- `GITHUB_APP_PEM=bobnet-gh-app.pem` (the key in `~/.config/bobnet` has this
  name, not the default `github-app.pem`)
- `BOBNET_NPM_PACKAGES` includes `gh-axi lavish-axi tasks-axi quota-axi` and
  `ccstatusline`
- Remove `BOBNET_SRC` if you added it; it no longer exists.
- No secrets: no tokens, passwords or keys in `.env`.

This check prints OK or FIX for each item, never the values:

```bash
cd ~/src/personal/bobnet && f=.env
get(){ sed -n "s/^$1=//p" $f | tail -1 | tr -d "\"'"; }
v=$(get BOBNET_FLEET); [[ "$v" == /* && -d "$v" ]] && echo "OK   BOBNET_FLEET" || echo "FIX  BOBNET_FLEET (absolute path to your firstmate clone)"
for k in GITHUB_APP_ID GIT_BOT_NAME GIT_BOT_EMAIL; do [[ -n "$(get $k)" ]] && echo "OK   $k" || echo "FIX  $k is empty"; done
[[ -r ~/.config/bobnet/$(get GITHUB_APP_PEM) && -n "$(get GITHUB_APP_PEM)" ]] && echo "OK   GITHUB_APP_PEM" || echo "FIX  GITHUB_APP_PEM (set to bobnet-gh-app.pem)"
p=$(get BOBNET_NPM_PACKAGES); for pk in gh-axi lavish-axi tasks-axi quota-axi ccstatusline; do [[ " $p " == *" $pk"[@\ ]* ]] && echo "OK   $pk" || echo "FIX  add $pk to BOBNET_NPM_PACKAGES"; done
grep -q '^BOBNET_SRC=' $f && echo "FIX  remove BOBNET_SRC" || echo "OK   no BOBNET_SRC"
grep -qiE '^[A-Z_]*(TOKEN|SECRET|PASSWORD|_KEY)=.+' $f && echo "FIX  a secret-looking value is in .env; move it out" || echo "OK   no secret-looking values"
```

## 3. Build

```bash
bobnet build
```

## 4. GitHub

1. Install the GitHub App on `ausjm` (`vexa-ventures-llc` looks done). Choose
   "Only select repositories". In fleet mode every token covers the whole
   installation.
2. Turn on branch protection on repos firstmate may push to.
3. Any repo that is only on your machine: push it to a private GitHub repo and
   add it to the App installation.

A fleet session needs a token for every installed account, so a bad install
blocks startup.

## 5. Smoke tests, in order

```bash
cd /tmp && bobnet --fleet bash -lc 'pwd; ls /run/bobnet/tokens'
#   expect: /work, then one token file per account
cd ~/src/work/<repo> && bobnet bash -lc 'gh-axi pr list | head -2'   # token for that repo
cd ~/src/work && bobnet claude                 # must be REFUSED (holds checkouts)
cd ~/src/personal/<repo> && bobnet claude      # must open with NO login prompt
```

## 6. First fleet session

1. `bobnet herdr`, then `pi` in the pane.
2. In Pi, `/login` with a provider whose terms allow Pi (ChatGPT:
   `openai-codex`). Never log in to `claude` in the fleet.
3. Set `config/crew-harness` in `~/src/firstmate` to a harness logged in there.
4. Tell firstmate: "Add `ausjm/<repo>`." Pick a low-risk repo. Confirm the
   delivery mode it proposes.
5. Give it one small task. Watch the whole loop: clone, worktree, change, PR.
   Merge on GitHub, then `git pull` in your own checkout.
6. Lavish: open the printed `localhost:<port>` link in your host browser.

## Things to remember

- Your checkouts in `~/src` are yours; firstmate works only in its own clones
  under `~/src/firstmate/projects/`. Don't edit those clones by hand.
- Add repos one at a time after the first loop works.
- Open idea (H-7 in the vision): try other orchestrators in the same box,
  under the same rules.

## For the next Claude session

Start by reading `VISION.md`, this file and `README.md`. Resume at whichever
step above failed, with its output.
