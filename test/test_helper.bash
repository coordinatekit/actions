# Shared setup for the action tests. Load it from setup() with: load ../test_helper

# Points the runner's variables at fresh paths for one test.
setup_runner_env() {
  export RUNNER_TEMP="$BATS_TEST_TMPDIR/runner-temp"
  export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/github-output"
  mkdir "$RUNNER_TEMP"
  : > "$GITHUB_OUTPUT"
}

# Prints the value of one step output, written as name=value or name<<delimiter.
# Fails when GITHUB_OUTPUT has no complete output of that name.
get_output() {
  NAME=$1 awk '
    delimiter != "" {
      if ($0 != delimiter) { if (wanted) print; next }
      delimiter = ""
      if (wanted) { found = 1; exit }
      next
    }
    {
      equals = index($0, "=")
      heredoc = index($0, "<<")
      if (heredoc && (!equals || heredoc < equals)) {
        wanted = substr($0, 1, heredoc - 1) == ENVIRON["NAME"]
        delimiter = substr($0, heredoc + 2)
      } else if (equals && substr($0, 1, equals - 1) == ENVIRON["NAME"]) {
        print substr($0, equals + 1)
        found = 1
        exit
      }
    }
    END { exit !found }
  ' "$GITHUB_OUTPUT"
}
