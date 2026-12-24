# Run mutation tests

The `run-mutation-tests` composite action runs the mutation-testing Gradle contract on a pull request and on that pull
request's base commit, then passes both sets of reports to
[`coordinatekit/mutation-report`](https://github.com/coordinatekit/mutation-report), which posts the comparison as a
pull request comment.

## What it does

On a `pull_request` event, the action runs these steps in order:

1. Checks that the base commit `HEAD^1` exists and that `HEAD` is a merge commit, and fails with a message about
   `fetch-depth: 2` or the merge commit when either check does not hold.
2. Runs `mutationTestChanged` on the change with `-PmutationTesting.changedSince=HEAD^1`. A failure here fails the job
   before the base runs.
3. Restores the base's reports from the Actions cache. The key is `mutation-base-<base SHA>-<hash of the class list>`,
   and the entry holds the class list along with the reports, so an entry is never empty.
4. On a cache miss, checks out the base commit as a worktree under `$RUNNER_TEMP`, outside the workspace, so the base's
   reports stay out of the report action's default glob. Stale worktree registrations are pruned first, so a self-hosted
   runner can check out the base again.
5. On a cache miss, runs `mutationTestChanged` in that worktree with `-PmutationTesting.classesFile` pointing at the
   change's class list. The step uses `continue-on-error`, so a failing base never fails the job. When the run fails or
   times out, the step logs a warning and removes any report PITest did not finish, the comparison uses the rest, and
   nothing is cached, so the next push tries again. Files in a module the base did not finish show as `new` in the
   comment, even when the code is not new.
6. Saves the base's reports to the cache when the base run succeeded.

When the change selects no class, the plugin writes no class list. The restore, checkout, and base steps are skipped,
and the report step runs with no reference reports.

On any other event, such as `workflow_dispatch`, the action runs `./gradlew pitest` on every module and reports the
results with no comparison.

The report step runs last in both cases.

## Inputs

| Input          | Default               | Purpose                                                                                                                                   |
| -------------- | --------------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| `github-token` | `${{ github.token }}` | Token the report step uses to comment on the pull request.                                                                                |
| `timeout`      | `20m`                 | Limit given to the `timeout` command for each Gradle run, so the change and the base each get this long, as does the run on every module. |

## Gradle contract

The action relies on the contract the `org.coordinatekit.foundation.mutation-testing` plugin ships. The plugin must be
**`v0.6.0` or later**, the first version with `mutationTesting.classesFile`.

| Part       | Value                                                                                                            |
| ---------- | ---------------------------------------------------------------------------------------------------------------- |
| Tasks      | `mutationTestChanged` on a pull request, and `pitest` on any other event                                         |
| Properties | `mutationTesting.changedSince`, `mutationTesting.classesFile`, `mutationTesting.targetClasses`                   |
| Class list | `build/mutation-testing/changed-classes.txt` in the root project. It is absent when the change selects no class. |

The action passes `changedSince` for the change and `classesFile` for the base. `targetClasses` is for narrowing a local
run and is not used here. Each module's reports go to `build/reports/pitest/mutations.xml`.

The Gradle build and its `gradlew` must be at the repository root. Each module must keep `XML` in PITest's
`outputFormats`. The plugin sets it only as a default, which a build's own `pitest` block overrides.

## What the calling job provides

- A checkout of the pull request's merge commit, which `actions/checkout` does by default, with `fetch-depth: 2`, so
  `HEAD^1` is the base. A shallower checkout, or one of a commit that is not a merge, fails the first step.
- A JDK and Gradle, set up before the action runs.
- The `contents: read` permission, so `actions/checkout` can read the repository.
- The `pull-requests: write` permission, so the report step can comment.

```yaml
mutation:
  runs-on: ubuntu-latest
  timeout-minutes: 50
  permissions:
    contents: read
    pull-requests: write
  steps:
    - uses: actions/checkout@v7
      with:
        fetch-depth: 2
    - uses: actions/setup-java@v6.3.0
      with:
        java-version: "21"
        distribution: "temurin"
    - uses: gradle/actions/setup-gradle@v6
    - uses: coordinatekit/actions/run-mutation-tests@v1
```

The job needs a `timeout-minutes` above the sum of two `timeout` values, since the change and the base run one after the
other.

## Pull requests from forks

A fork's token is read-only, so the report step cannot comment. The step sets `continue-on-error` when the pull request
comes from a fork, and the results appear only in the job summary on the workflow run page.
