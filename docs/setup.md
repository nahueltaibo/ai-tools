# Setting up a repo

What a repo needs before the issue pipeline can run on it.

## 1. GitHub App

Claude acts through its own GitHub App, so everything it does shows as `<app-name>[bot]` and a PR it opens still triggers CI. Create the app once, at **github.com → Settings → Developer settings → GitHub Apps → New GitHub App**:

- **Webhook:** turn it off. Actions gets its events from the repo.
- **Repository permissions:** Contents, Issues, Pull requests and Workflows read and write. Actions, Checks and Metadata read. Workflows lets a fix touch `.github/workflows`, and Actions and Checks let Claude read CI results. Actions at read and write also lets route rerun a failed CI run once before it spends a repair on it.
- **Where it can be installed:** only on this account.

Then generate a private key, and install the app on `ai-tools` and on each repo that uses the pipeline. Jobs use it to check out the plugin from `ai-tools`, which may be private.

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

## 4. Workflow

Copy [`templates/ai-issue.yml`](../templates/ai-issue.yml) to `.github/workflows/ai-issue.yml`. It calls the shared workflow in this repo, so fixes here reach every repo at once. While `ai-tools` is private, allow that once in its **Settings → Actions → General → Access**: "Accessible from repositories owned by the user". Set the repo's `CI_RUNNER` variable to run on a self-hosted runner. Without it, jobs run on `ubuntu-latest`.

Turn on **Settings → General → Automatically delete head branches**, so merged PR branches go away.

## How a run is routed

Every event first hits a small `route` job. It ignores anything not sent by the repo owner, except merges, failed CI and pushes to the default branch. Then it picks one stage:

| Event | Condition | Stage |
| --- | --- | --- |
| `ai` label added | | groom |
| Comment on an issue | status `ai:needs-info` | groom |
| Comment on an issue | status `ai:awaiting-approval` or `ai:blocked`, first line outside a quote is `go`, `lgtm` or `ship it` | build |
| Comment on an issue | the same statuses, anything else | groom |
| Comment on an issue | status `ai:in-progress`, first line outside a quote is `go`, `lgtm` or `ship it` | build, continuing an earlier attempt |
| Comment or review on a PR the app opened | review isn't an approval | fix |
| PR merged | | cleanup: drops the pipeline labels from the issues it closed |
| CI failed on the latest commit of a PR the app opened | first attempt, and the app can write Actions | none: route reruns the failed jobs |
| The same | otherwise | repair |
| Push to the default branch | a PR the app opened now conflicts | repair, once per conflicting PR |

Repair comments on the PR first, so you see why it started. It runs at most once per commit or conflict, and 3 times per PR. After that it comments that it stopped, and a comment from you starts a fix as usual. It never merges.

Build claims the issue with `ai:in-progress` before it starts. If it crashes, times out or is cancelled, the issue moves to `ai:blocked` with a link to the run, and `go` retries it. A build that dies too hard to release its claim leaves `ai:in-progress` behind, and `go` works there too. Either way, the build finds the branch or PR the earlier attempt left and continues from it. In Actions, builds for one issue run one at a time. A dispatcher should ignore `go` while that issue's build is still running.

## Limits

- **User-owned repos only.** The owner check compares the sender with the repo owner, which for an org repo is the org, so nothing would ever run.
- **Builds and fixes over an hour can fail to push in Actions.** App tokens expire after 60 minutes, and the build can't refresh its own. Keep `build-timeout-minutes` near 60, or use a [dispatcher](#dispatcher).
- **Claude reads the issue with full shell access.** Only add `ai` to issues whose text you trust. Text someone else wrote could try to steer it, and the job's tokens are in its environment.

## Dispatcher

Actions jobs can't outlive their one-hour app token, and every run starts cold. A dispatcher fixes both: a service on your own machine that keeps one Claude session per issue, across groom, build and fix. You can watch and steer those sessions from the Claude app.

Set `DISPATCH_URL` (a repo variable) and `DISPATCH_TOKEN` (a secret). Route then rings the URL instead of running the stage in Actions:

```http
POST <DISPATCH_URL>
Authorization: Bearer <DISPATCH_TOKEN>

{"repo": "<owner/repo>", "number": 42, "mode": "groom | build | fix | repair | cleanup"}
```

- **The runner must reach it.** Use a self-hosted runner on the same network, and keep the port closed to everyone else.
- **Re-check before acting.** The ring is only a hint. Look for the `ai` label before grooming, `ai:in-progress` before building, an open PR by the app before fixing or repairing, and a merged PR before cleaning up.
- **Act as the app.** Sessions must post with the app's token, never the machine owner's login. Otherwise their comments look like the owner's.
- **Set `AI_PIPELINE=unattended`** in the session, so the skills follow their CI mode rules.
- **A failed ring blocks the build.** Route has already claimed the issue, so the issue moves to `ai:blocked` and `go` retries it.

Merged PRs still drop their labels in Actions. The dispatcher only closes its session.

## Toolchain

Build and fix jobs start on a bare runner. If the repo has `.github/actions/ai-setup/action.yml`, they run it after checkout and before Claude starts. Make it a composite action that installs what the project's build and tests need, the same setup steps its CI uses.

## Android phone

To let QA use a real phone, run an adb server it's plugged into that the runner can reach, then set two repo variables:

```sh
gh variable set ADB_SERVER_SOCKET --body tcp:<host>:5037 --repo <owner/repo>
gh variable set ANDROID_SERIAL --body <serial> --repo <owner/repo>
```

Jobs share the phone through a lock on it, as the `implement-issue` skill describes, and the workflow frees the lock if a job dies holding it. Keep the runner's adb version close to the server's, since a mismatched client kills the server.
