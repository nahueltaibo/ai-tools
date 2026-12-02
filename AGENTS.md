# Agent notes

## This repo is public

Anyone can read every file and every commit here, forever. Deleting a file later doesn't take it out of git history. So before you add or change anything, check it holds nothing personal:

- **No secrets.** No tokens, API keys, passwords, private keys or `.env` files, not even as an example default. Scripts read secrets from the environment or `gh auth token`.
- **No personal details.** No email addresses, home or LAN IPs, hostnames, device serials or names of family members.
- **No private infrastructure.** No homelab hostnames, runner labels, internal URLs or names of private repos. Make them inputs, variables or placeholders like `<runner-label>`.
- **No personal config.** Machine-specific settings, memories and `CLAUDE.md` rules for one person belong in `~/.claude`, not here.

If a change needs any of these, stop and ask. When in doubt, leave it out.

## What's here

- [`.claude-plugin/marketplace.json`](.claude-plugin/marketplace.json): the plugin marketplace.
- [`plugins/issue-pipeline`](plugins/issue-pipeline): skills that plan and build GitHub issues, from a chat or from GitHub Actions.
- [`scripts`](scripts): setup helpers. They take repo names as arguments.
- [`docs/setup.md`](docs/setup.md): how to wire a repo into the pipeline.

## Changing a skill

- Keep each `SKILL.md` working in both modes: an interactive chat, and CI mode when `GITHUB_ACTIONS=true`.
- Write each `description` as a `>-` block. Unquoted, YAML cuts it at the first ` #`, such as in "implement #96".
- Bump `version` in the plugin's `plugin.json` so installs pick up the change.
- Run `claude plugin validate .` before you push.
