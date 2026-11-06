  2. Test with your real .env (required)

  My tests set BOBNET_FLEET on the command line, so your actual .env hasn't been exercised yet:
  bobnet build
  cd /tmp && bobnet --fleet bash -lc 'ls /work | head -3; ls /run/bobnet/tokens'   # firstmate files; vexa-ventures-llc
  cd ~/src/work/commercial-rei && bobnet bash -lc 'gh-axi pr list | head -2'      # token for that repo
  cd ~/src/work && bobnet claude                                                  # should be refused

  3. Check your existing Claude login still works (quick)

  bobnet claude in a checkout should open without asking you to log in. It uses the same bobnet-home volume as before. If it asks you to log in, stop and tell me before committing.

  4. Add the three new files

  They're untracked, and without them the image won't build:
  docker/bobnet-token.sh  docker/gh-wrapper.sh  docker/git-credential.sh
  git add -A from the bobnet folder picks them up. .env stays out because it's ignored.

  5. Read the README's "Design intent" section (recommended)

  It's the part of bobnet meant to stay stable, and I changed two of its rules:
  - The container may touch only "the one folder it mounts" (the fleet, or one checkout), instead of "the one repo".
  - Agents get tokens per account (fleet) or per repo (checkout), with access managed on GitHub. That replaces "tokens limited to one repo".

  Make sure that wording says what you intend.

  6. Commit with your own login

  Your README says bobnet is maintained by you, never by agents or the App. So commit and push from the host with your normal git identity, not inside a bobnet session. One commit with a message along the lines
  of "Fleet and checkout modes; one token per account" covers it.

  Can wait until after the commit (they're on GitHub or in firstmate, not in this code): installing the App on ausjm, Pi's login, firstmate's crew harness, branch protection, and the first real firstmate task.
  TESTING.md tracks the ones still to run.
