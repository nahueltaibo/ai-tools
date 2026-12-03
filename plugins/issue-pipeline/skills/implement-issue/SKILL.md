---
name: implement-issue
description: >-
  Use when implementing a code change, such as "implement #96", "build this issue", or "make this change". Runs an Opus implementer, up to 3 Sonnet review rounds, a QA pass with screenshots for UI changes, then opens the PR with that proof. Not for planning, questions, docs-only edits, or reviews.
---

# Implement Issue

The main session orchestrates and doesn't write the code. Subagents do the work, and the main session triages, decides, and opens the PR.

```mermaid
flowchart TD
  A[Main: read issue, create branch] --> B[Opus implementer]
  B --> C[Sonnet reviewer]
  C --> D{Main triages:<br/>must-fix findings?}
  D -- yes, round < 3 --> E[Implementer fixes]
  E --> C
  D -- no, or round 3 done --> F[QA agent]
  F --> G{Passed?}
  G -- no --> E
  G -- yes --> H[Main: push, open PR with proof]
```

## Setup

- If it's a GitHub issue, follow the `github-issues` skill to start it: read it, check acceptance criteria, mark it In Progress.
- Branch off the default branch. Use the repo's naming convention, or `<issue>-<short-slug>`.
- **Look for an earlier attempt first.** A branch for the issue on origin, or a PR that closes it, means a build stopped partway. Check it out and continue from where it stopped: rerun the checks, finish what's missing, and update that PR instead of opening another.

## Implement

Spawn one Agent with `model: "opus"`. Give it:

- The issue text, acceptance criteria, and any plan the issue holds.
- The branch name, and the project's check command from `AGENTS.md` or `CLAUDE.md`.
- The ask: implement it, run the checks until they pass, commit one logical change per commit, and report the files changed and anything left undone.

Keep its agent ID. Every fix round goes back to this same agent with `SendMessage`, so it keeps its context.

## Review

Spawn a separate Agent with `model: "sonnet"`. It must never be the implementer. Give it the issue, the acceptance criteria, and the diff range (`git diff <default-branch>...HEAD`). Ask for findings with a file, line, severity, and a concrete failure scenario. It reviews only and doesn't edit.

The main session triages each finding:

- **Fix**: a real bug, a missed criterion, or a broken project convention.
- **Skip**: a matter of taste, already handled, or out of scope. Note the reason.

Send the fix list to the implementer. Then ask the same reviewer, via `SendMessage`, to check the fixes and look again. Stop after a round with no fix-worthy findings, or after 3 rounds. Unresolved findings after round 3 go in the PR description.

## QA

Spawn an Agent with `model: "sonnet"`, separate from the implementer and the reviewer. It checks the acceptance criteria against the running result, not the code:

- Run the project's full check command.
- **UI changes:** start the app the way the project docs say, drive it with Playwright, and take a screenshot of each changed screen or state. Save them where the project's browser rules say (e.g. `.playwright-mcp/`).
- **No UI:** record the proof instead, such as test output, a CLI run, or a before/after log.
- Report each criterion as passed or failed, with its proof file paths.

On a failure, send it to the implementer, then run QA again. If the second QA run still fails, stop and report to the user.

## Open the PR

- Push the branch.
- Upload screenshots to an orphan `pr-assets` branch, under `<branch>/`, so they don't land in the feature branch. Link each one as `https://github.com/<owner>/<repo>/blob/pr-assets/<branch>/<file>?raw=true`, which renders in private repos too.
- Write the description: the change, why, risk, then a **Proof** section with screenshots or output per criterion. Add any skipped review findings with their reasons.
- Link the issue and tick the validated checkboxes, per the `github-issues` skill.
- Report the PR URL and anything QA couldn't validate.

## CI Mode

When `GITHUB_ACTIONS=true` or `AI_PIPELINE=unattended`, follow the CI mode rules in the `github-issues` skill. For this skill that means:

- **Start** by setting `ai:in-progress`. The workflow only starts a build after the owner approved the plan, so don't ask whether to go ahead.
- **The checkout is already isolated.** Branch in place instead of making a worktree.
- **UI proof** comes from the runner. Start web apps the way the project docs say and drive them with Playwright. Run desktop apps under a virtual display (`Xvfb :99 &` with `DISPLAY=:99`). Use an Android device when the job's environment names one through `ADB_SERVER_SOCKET`, following Android Phone below.

### Android Phone

`ADB_SERVER_SOCKET` and `ANDROID_SERIAL` already point plain `adb` commands at a shared phone. Other jobs use it too, so hold its lock only while you use it:

1. **Take the lock:** `adb shell mkdir /data/local/tmp/ci.lock`. It succeeds for only one job. Then write `"${GITHUB_RUN_ID:-$AI_PIPELINE_RUN} $(date +%s)"` to `/data/local/tmp/ci.lock/owner`.
2. **If it's taken**, read `owner`. Older than 30 minutes means a dead job: remove the lock and take it. Otherwise retry every 30 seconds for up to 10 minutes. Then skip the phone and say in the PR which Android criteria still need a manual check.
3. **Prepare:** wake and unlock it (`input keyevent KEYCODE_WAKEUP`, `wm dismiss-keyguard`), then install with `adb install -r`. Only after the install succeeds, `pm clear` the app you installed.
   - **If the install fails**, follow the project's notes for that error, such as in `AGENTS.md`. With no notes, or if it still fails, release the lock and stop QA. Report the error, and don't clear, uninstall or touch any app on the phone.
4. **Drive it:** `uiautomator dump` reads the screen, `input tap`, `input text` and `input swipe` act on it, and `adb exec-out screencap -p > <file>.png` takes screenshots.
5. **Release:** `adb shell rm -rf /data/local/tmp/ci.lock` as soon as QA is done. The workflow or dispatcher also releases it if the run dies holding it.
- **When QA fails twice**, push the branch, comment the failing criteria and their output on the issue, set `ai:blocked`, and stop. Don't open the PR.
- **After the PR opens**, comment on the issue with its link and one line per criterion, then set `ai:in-review`.
