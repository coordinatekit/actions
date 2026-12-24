#!/usr/bin/env bash
# Lints and tests every action, or the one named.
# Usage: test/run.sh [action]
set -euo pipefail

cd "$(dirname "$0")/.."

# Git sets these for hooks, and they would point the tests' git commands at the real repository.
# shellcheck disable=SC2046 # Each name is a separate argument.
unset $(git rev-parse --local-env-vars)

action=${1:-}
if [[ -n $action && ! -f $action/action.yml ]]; then
  echo "No action named '$action': $action/action.yml does not exist" >&2
  exit 1
fi

if ! command -v bats > /dev/null || ! command -v shellcheck > /dev/null; then
  echo "bats and shellcheck are required. Install them with one of:" >&2
  echo "  brew install bats-core shellcheck" >&2
  echo "  sudo apt-get install bats shellcheck" >&2
  exit 1
fi

if [[ -n $action ]]; then
  actions=("$action")
  tests=test/$action
else
  actions=()
  for manifest in */action.yml; do
    actions+=("${manifest%/action.yml}")
  done
  tests="test"
fi

scripts=(test/run.sh test/test_helper.bash)
for name in "${actions[@]}"; do
  for script in "$name"/*.sh "test/$name"/*.bats; do
    if [[ -f $script ]]; then
      scripts+=("$script")
    fi
  done
done

shellcheck "${scripts[@]}"
bats -r "$tests"
