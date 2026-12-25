# coordinatekit/actions

Composite GitHub Actions and reusable workflows for CoordinateKit repositories.

## Actions

| Action                                               | What it does                                                                                           |
| ---------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| [`run-mutation-tests`](run-mutation-tests/README.md) | Runs the mutation-testing Gradle contract on a pull request and on its base commit, then reports both. |

## Reusable workflows

| Workflow                                                                      | What it does                                                                    |
| ----------------------------------------------------------------------------- | ------------------------------------------------------------------------------- |
| [`lint-pr-title.yml`](.github/workflows/README.md#lint-pr-titleyml)           | Lints a pull request title with the repository's own `commitlint` hook.         |
| [`run-release-please.yml`](.github/workflows/README.md#run-release-pleaseyml) | Keeps a release pull request open, and publishes the release when it is merged. |
| [`sync-labels.yml`](.github/workflows/README.md#sync-labelsyml)               | Makes a repository's labels match its `.github/labels.yml`.                     |
