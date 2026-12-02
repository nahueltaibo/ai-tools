#!/usr/bin/env bash
# Creates or updates the issue-pipeline labels on each repo given as owner/name.
set -euo pipefail

if [ $# -eq 0 ]; then
  echo "usage: $0 <owner/repo> [<owner/repo> ...]" >&2
  exit 2
fi

labels=(
  "ai|7057ff|Hand this issue to the AI pipeline"
  "ai:needs-info|fbca04|AI asked questions, waiting on your reply"
  "ai:awaiting-approval|0e8a16|AI posted a plan, reply go to build"
  "ai:in-progress|1d76db|AI is building it"
  "ai:in-review|5319e7|AI opened a PR, waiting on your review"
  "ai:blocked|d93f0b|AI is stuck and needs you"
)

for repo in "$@"; do
  for entry in "${labels[@]}"; do
    IFS='|' read -r name color description <<<"$entry"
    gh label create "$name" --repo "$repo" --color "$color" --description "$description" --force
  done
  echo "labels ready on $repo"
done
