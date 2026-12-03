---
name: plan-issue
description: >-
  Use when asked to plan, refine, or flesh out a GitHub issue before it's built (e.g. "plan #96", "write up this issue", "add acceptance criteria to #42"). The main session drafts a plan with subtasks, a Sonnet reviewer checks it against the real code for up to 3 rounds, and the issue gets updated with details, plan, and acceptance criteria. Doesn't write code.
---

# Plan Issue

```mermaid
flowchart TD
  A[Main: read issue and code] --> B[Main: draft plan]
  B --> C[Sonnet reviewer:<br/>validate against code]
  C --> D{Issues found?}
  D -- yes, round < 3 --> E[Main: revise plan]
  E --> C
  D -- no, or round 3 done --> F[Main: update the issue]
```

## Draft

Read the issue (`gh issue view <N> --comments`) and the code it touches. Then write the plan in a scratch file:

- **Context**: the problem, who it affects, and what's out of scope.
- **Approach**: the design in a few bullets, naming the real files, functions, and types it touches.
- **Subtasks**: small, ordered steps, each one a reviewable commit. Name the files each touches.
- **Acceptance criteria**: `- [ ]` checkboxes that QA can check against the running result. Say which need a screenshot.
- **Risks and open questions**: anything only the user can decide.

Ask the user about open questions that change the plan before review starts.

## Review

Spawn an Agent with `model: "sonnet"`. Give it the issue text and the plan file. Ask it to:

- Check every file, function, and type the plan names actually exists and works the way the plan assumes.
- Find blind spots: missed callers, tests, migrations, docs, platforms, edge cases, and project conventions from `AGENTS.md` or `CLAUDE.md`.
- Flag subtasks that are too big, in the wrong order, or vague.
- Flag criteria that can't be checked.
- Reply with a list of issues and improvements, each with its evidence from the code. It doesn't edit the plan.

The main session decides on each point and revises the plan. Then ask the same reviewer, via `SendMessage`, to check the revision. Stop after a round with no real issues, or after 3 rounds.

## Update the Issue

- Rewrite the issue body with the final plan: context, approach, subtasks, acceptance criteria. Keep the author's original text at the top, under **Original request**.
- Write the body to a file and run `gh issue edit <N> --body-file <file>`.
- Link dependencies, as described below.
- Tell the user about anything the reviewer raised that the plan doesn't settle.

## CI Mode

When `GITHUB_ACTIONS=true` or `AI_PIPELINE=unattended`, follow the CI mode rules in the `github-issues` skill. For this skill that means:

- **Open questions that change the plan** go in one numbered issue comment before review starts. Set `ai:needs-info` and stop. The next run starts again from Draft, with the owner's answers.
- **A change request** from the owner on a posted plan means revise the plan and run Review again.
- **After updating the issue**, post a short comment: what the plan does in a few bullets, anything the reviewer raised that the plan doesn't settle, then end with "Reply **go** to build, or tell me what to change." Set `ai:awaiting-approval`.

## Dependencies

Always link the issues a plan depends on with GitHub's native **blocked by** relation, not just text in the body. Do it for every issue you create or plan, including each issue split out of a larger plan.

```sh
R=repos/<owner>/<repo>
gh api -X POST $R/issues/<N>/dependencies/blocked_by -F issue_id=$(gh api $R/issues/<BLOCKER> --jq .id)
gh api $R/issues/<N>/dependencies/blocked_by --jq '[.[].number]'   # verify
```

- `issue_id` is the blocker's database `id`, not its number.
- Only issues can block. A pull request can't, so name a blocking PR in the body's **Depends on** line instead.
- Also check the other direction: link any open issue that this one blocks.
