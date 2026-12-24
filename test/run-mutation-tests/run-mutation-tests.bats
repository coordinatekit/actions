#!/usr/bin/env bats

# Assertions use [ ] and grep. On bash 3.2 a failing [[ ]] does not fail a test
# unless it is the last command.

setup() {
  load ../test_helper
  setup_runner_env
  script="$BATS_TEST_DIRNAME/../../run-mutation-tests/run-mutation-tests.sh"
  export GITHUB_WORKSPACE="$BATS_TEST_TMPDIR/workspace"
  export GRADLE_LOG="$BATS_TEST_TMPDIR/gradle-log"
  export TIMEOUT=20s
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
  export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com

  git init --quiet "$GITHUB_WORKSPACE"
  cd "$GITHUB_WORKSPACE" || return 1
  write_gradlew 'exit 0'
  git add gradlew
  git commit --quiet -m base
}

# Writes a gradlew that logs its directory and arguments, one per line, then runs the given command.
write_gradlew() {
  # shellcheck disable=SC2016 # The variables expand when gradlew runs.
  printf '%s\n' '#!/usr/bin/env bash' 'printf "%s\n" "$(pwd -P)" "$@" > "$GRADLE_LOG"' "$1" > gradlew
  chmod +x gradlew
}

commit_change() {
  git commit --quiet --allow-empty -m change
}

# Merges a branch into the current one, leaving HEAD shaped like a pull request's merge commit.
merge_change() {
  git checkout --quiet -b change
  commit_change
  git checkout --quiet -
  git merge --quiet --no-ff -m merge change
}

# Checks out the base with the given gradlew command in place of the committed one.
prepare_base() {
  commit_change
  BASE_SHA=$(git rev-parse HEAD^1) "$script" checkout-base
  (cd "$RUNNER_TEMP/mutation-base" && write_gradlew "$1")
}

@test "find-base writes the first parent" {
  merge_change

  "$script" find-base

  [ "$(get_output sha)" = "$(git rev-parse HEAD^1)" ]
}

@test "find-base fails when the checkout has no parent commit" {
  run "$script" find-base

  [ "$status" -eq 1 ]
  [ "$output" = "::error::The base commit HEAD^1 is missing. Check out with fetch-depth: 2." ]
  [ ! -s "$GITHUB_OUTPUT" ]
}

@test "find-base fails when HEAD is not a merge commit" {
  commit_change

  run "$script" find-base

  [ "$status" -eq 1 ]
  [ "$output" = "::error::HEAD is not a merge commit. Check out the pull request's merge commit, which actions/checkout does by default, with fetch-depth: 2." ]
  [ ! -s "$GITHUB_OUTPUT" ]
}

@test "run-change selects the classes changed since the base" {
  "$script" run-change

  diff - "$GRADLE_LOG" <<EOF
$(pwd -P)
mutationTestChanged
-PmutationTesting.changedSince=HEAD^1
EOF
}

@test "run-change fails when Gradle fails" {
  write_gradlew 'exit 3'

  run "$script" run-change

  [ "$status" -eq 3 ]
}

@test "run-change stops at the timeout" {
  write_gradlew 'exec sleep 20'

  TIMEOUT=1s run "$script" run-change

  [ "$status" -eq 124 ]
}

@test "checkout-base puts the base commit outside the workspace" {
  commit_change
  base=$(git rev-parse HEAD^1)

  BASE_SHA=$base "$script" checkout-base

  [ "$(git -C "$RUNNER_TEMP/mutation-base" rev-parse HEAD)" = "$base" ]
}

@test "checkout-base runs again after the runner empties RUNNER_TEMP" {
  commit_change
  base=$(git rev-parse HEAD^1)
  BASE_SHA=$base "$script" checkout-base
  rm -rf "$RUNNER_TEMP"
  mkdir "$RUNNER_TEMP"

  BASE_SHA=$base "$script" checkout-base

  [ "$(git -C "$RUNNER_TEMP/mutation-base" rev-parse HEAD)" = "$base" ]
}

@test "run-base runs in the base tree with the change's class list" {
  prepare_base 'exit 0'

  run "$script" run-base

  [ "$status" -eq 0 ]
  [ -z "$output" ]
  diff - "$GRADLE_LOG" <<EOF
$(cd "$RUNNER_TEMP/mutation-base" && pwd -P)
mutationTestChanged
-PmutationTesting.classesFile=$GITHUB_WORKSPACE/build/mutation-testing/changed-classes.txt
EOF
}

@test "run-base warns and fails when Gradle fails" {
  prepare_base 'exit 3'

  run "$script" run-base

  [ "$status" -eq 3 ]
  printf '%s\n' "$output" | grep -q '^::warning::Mutation tests on the base commit failed or timed out\.'
}

@test "run-base warns and fails at the timeout" {
  prepare_base 'exec sleep 20'

  TIMEOUT=1s run "$script" run-base

  [ "$status" -eq 124 ]
  printf '%s\n' "$output" | grep -q '^::warning::Mutation tests on the base commit failed or timed out\.'
}

@test "run-base keeps only the finished reports after a failed run" {
  # shellcheck disable=SC2016 # The variables expand when gradlew runs.
  prepare_base 'for module in app lib core; do mkdir -p "$module/build/reports/pitest"; done
printf "<mutations>\n</mutations>\n" > app/build/reports/pitest/mutations.xml
printf "<mutations>\n<mutation detected=" > lib/build/reports/pitest/mutations.xml
: > core/build/reports/pitest/mutations.xml
exec sleep 20'

  TIMEOUT=1s run "$script" run-base

  [ "$status" -eq 124 ]
  [ "$(cd "$RUNNER_TEMP/mutation-base" && find . -name mutations.xml)" = ./app/build/reports/pitest/mutations.xml ]
}

@test "run-all runs pitest in every module" {
  "$script" run-all

  diff - "$GRADLE_LOG" <<EOF
$(pwd -P)
pitest
EOF
}

@test "fails on an unknown command" {
  run "$script" nonsense

  [ "$status" -eq 2 ]
  [ "$output" = "::error::Unknown command 'nonsense'" ]
}
