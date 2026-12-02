# Setting up a repo

What a repo needs before the issue pipeline can run on it. The workflows themselves come in the next phase.

## 1. GitHub App

Claude acts through its own GitHub App, so everything it does shows as `<app-name>[bot]` and a PR it opens still triggers CI. Create the app once, at **github.com → Settings → Developer settings → GitHub Apps → New GitHub App**:

- **Webhook:** turn it off. Actions gets its events from the repo.
- **Repository permissions:** Contents, Issues and Pull requests read and write. Metadata read.
- **Where it can be installed:** only on this account.

Then generate a private key, and install the app on each repo that uses the pipeline.

## 2. Secrets

Set these on each repo with `gh secret set <NAME> --repo <owner/repo>`, which prompts for the value so it stays out of your shell history:

| Secret | Value |
| --- | --- |
| `AI_APP_ID` | The app's ID, from its settings page |
| `AI_APP_PRIVATE_KEY` | The whole `.pem` file you generated |
| `CLAUDE_CODE_OAUTH_TOKEN` | The output of `claude setup-token`, which bills your Claude subscription |
| `PROJECT_TOKEN` | Optional. A classic token with only the `project` scope, used to move issues on a user-owned project board. GitHub Apps can't. |

## 3. Labels

```sh
scripts/setup-labels.sh <owner/repo> [<owner/repo> ...]
```

It creates `ai`, the label you add to hand over an issue, plus the status labels Claude sets as it works. Running it again updates them in place.
