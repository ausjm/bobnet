# Vision

bobnet exists so that agents can run unsupervised with full permissions while the host and the GitHub App key stay out of reach.
It is built for one person: its owner.
It owns exactly one thing: the box, and the short-lived tokens that let agents work from it.
firstmate is its main tenant, and the only thing the owner talks to.

## firstmate is the only interface
The owner gives work to firstmate and to nothing else.
firstmate decides which repos, which crewmates and which harness.
pi and Herdr are how firstmate runs its crew; bobnet gives them a place to run.
bobnet runs firstmate as it is; it does not patch, extend or work around firstmate.
bobnet does not orchestrate.
How crewmates share the box is firstmate's job, not bobnet's.
bobnet adds no second way to hand agents work, such as a command that sends tasks past firstmate.
Checkout mode stays as the owner's escape hatch, not the main path.
Other orchestrators may be tried in the same box, under the same rules.

## The host stays safe
Agents can do anything inside the container.
The container touches only the folder it mounts.
Secrets never live in the mounted folder.
bobnet never mounts itself, its .env, the App key or ~/.ssh.
All AI harness work runs inside bobnet.
A harness started on the host is outside the box, and bobnet cannot protect anything from it.
bobnet's .env holds no secrets; the App key lives outside this repo.

## The App key never comes within reach
Only token-broker holds the key.
Agents get tokens that expire in under one hour.
A feature that weakens this is removed.
The owner sets GitHub access on GitHub, with installations and branch protection.

## Zero friction for unattended work
Agents may read and change everything in ~/src; that is their job.
bobnet adds no prompts, masking, hooks or network filters that slow the crew down.
Accepted risks, such as open outbound network access, are written down, not engineered away.

## Provider terms are obeyed
Each subscription login stays in its vendor's own unmodified CLI.
bobnet does not proxy or move logins.
Claude Code stays out of the fleet completely, with or without an API key, so a subscription can never be used there by mistake.

## Simple
compose.yaml and .env are the whole configuration.
Tools are npm packages listed in .env.
bobnet update refreshes everything.
Stock images and Compose features come before custom code.
The owner maintains bobnet from the host; agents and the App never commit to it.

## Scope
bobnet is not an orchestrator, a firstmate fork or a second place to give agents work.
bobnet is not a network firewall, a secret manager or a product for other people's setups.
Keys and .env stay outside this repo's mounts and outside ~/src.

A change aligns when it makes it safer or easier to hand firstmate work and walk away.
A change should be resisted when it adds a second interface, weakens the key boundary, brings Claude Code into the fleet, or adds custom code where Compose or an upstream tool would do.
