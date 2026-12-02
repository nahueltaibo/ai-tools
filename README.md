# ai-tools

Claude Code plugins for working through GitHub issues.

## issue-pipeline

Skills that turn a GitHub issue into a merged PR:

- `plan-issue`: asks what's unclear, then writes the plan and acceptance criteria into the issue.
- `implement-issue`: builds it with an implementer, a reviewer and a QA pass, then opens a PR with proof.
- `github-issues`: the shared rules for issues, labels, checkboxes and PR links.
- `markdown-authoring`: the writing rules for docs the skills produce.

They work in a chat, and in GitHub Actions, where the issue thread becomes the conversation.

## Install

```sh
claude plugin marketplace add nahueltaibo/ai-tools
claude plugin install issue-pipeline@ai-tools
```

To wire a repo into the Actions pipeline, see [docs/setup.md](docs/setup.md).
