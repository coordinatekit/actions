#!/usr/bin/env bash
# Runs the shell steps of the run-mutation-tests action.
# Usage: run-mutation-tests.sh find-base | run-change | checkout-base | run-base | run-all
# Reads TIMEOUT, BASE_SHA, RUNNER_TEMP, GITHUB_WORKSPACE, and GITHUB_OUTPUT, as each command needs.
set -euo pipefail

# Writes the base commit to the sha output. A shallow checkout fails here with a clearer message than JGit's.
# HEAD^1 is the base only on the pull request's merge commit, so HEAD must have a second parent.
find_base() {
  local sha
  if ! sha=$(git rev-parse --verify --quiet 'HEAD^1^{commit}'); then
    echo "::error::The base commit HEAD^1 is missing. Check out with fetch-depth: 2."
    exit 1
  fi
  if ! git rev-parse --verify --quiet 'HEAD^2^{commit}' > /dev/null; then
    echo "::error::HEAD is not a merge commit. Check out the pull request's merge commit, which actions/checkout does by default, with fetch-depth: 2."
    exit 1
  fi
  echo "sha=$sha" >> "$GITHUB_OUTPUT"
}

run_change() {
  timeout "$TIMEOUT" ./gradlew mutationTestChanged -PmutationTesting.changedSince=HEAD^1
}

# The tree sits outside the workspace so that its mutations.xml files stay out of the report action's default glob, which would count them as the pull request's and which the action rejects when a file also matches reference-reports.
# A self-hosted runner empties RUNNER_TEMP but keeps .git, so the last job's worktree stays registered until it is pruned.
checkout_base() {
  git worktree prune
  git worktree add --detach "$RUNNER_TEMP/mutation-base" "$BASE_SHA"
}

# PITest writes a report as it goes and closes it only at the end, and the report step fails on malformed XML.
remove_unfinished_reports() {
  local report
  while IFS= read -r -d '' report; do
    if [[ $(tail -c 64 "$report") != *'</mutations>' ]]; then
      rm "$report"
    fi
  done < <(find . -type f -path '*/build/reports/pitest/mutations.xml' -print0)
}

# The plugin's classesFile ignores a class the base lacks, so only the modules that exist there run, and a base with none of them runs nothing and still succeeds.
run_base() {
  local status=0
  cd "$RUNNER_TEMP/mutation-base"
  timeout "$TIMEOUT" ./gradlew mutationTestChanged \
    "-PmutationTesting.classesFile=$GITHUB_WORKSPACE/build/mutation-testing/changed-classes.txt" || status=$?
  if [[ $status -ne 0 ]]; then
    echo "::warning::Mutation tests on the base commit failed or timed out. The comparison uses only the reports the base finished, and nothing was cached, so the next push tries again."
    remove_unfinished_reports
  fi
  return "$status"
}

run_all() {
  timeout "$TIMEOUT" ./gradlew pitest
}

case ${1:-} in
  find-base) find_base ;;
  run-change) run_change ;;
  checkout-base) checkout_base ;;
  run-base) run_base ;;
  run-all) run_all ;;
  *)
    echo "::error::Unknown command '${1:-}'"
    exit 2
    ;;
esac
