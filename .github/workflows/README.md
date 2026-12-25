# Reusable workflows

The workflows in this directory whose names do not start with `self-` are reusable workflows that other repositories
call. A caller refers to one by its path and a version tag, such as
`coordinatekit/actions/.github/workflows/sync-labels.yml@v1`. The `self-` files run this repository's own automation.

A called workflow can't raise the permissions its caller grants, so each caller grants the permissions shown in its
example.

## `lint-pr-title.yml`

The `lint-pr-title.yml` workflow lints the pull request title as a commit message, using the `commitlint` hook of the
calling repository through [prek](https://github.com/j178/prek). Each repository keeps its own rules. A pull request
opened by Dependabot is skipped. A newer run for the same pull request cancels the one in progress.

The calling repository needs:

- a hook with the id `commitlint` in `.pre-commit-config.yaml`, such as the one in
  [this repository's configuration](../../.pre-commit-config.yaml),
- the commitlint configuration that the hook reads,
- the `pull_request` types `opened`, `edited`, `reopened`, and `synchronize`,
- the `contents: read` permission, and
- no `concurrency` block in the caller with the group `lint-pr-title-<pull request number>`. The called workflow already
  uses that group, and a run would conflict with itself.

```yaml
name: Lint PR Title

on:
  pull_request:
    types: [opened, edited, reopened, synchronize]

permissions:
  contents: read

jobs:
  lint:
    uses: coordinatekit/actions/.github/workflows/lint-pr-title.yml@v1
```

## `run-release-please.yml`

The `run-release-please.yml` workflow runs [release-please](https://github.com/googleapis/release-please) on the calling
repository. It keeps a release pull request open with the next version and its changelog entry. When that pull request is
merged, the workflow creates the version tag and the GitHub Release, then moves the floating tags. A release of `1.2.0`
moves `v1` and `v1.2`, or creates them if they do not exist.

The calling repository needs:

- a `.github/release-please-config.json` in the
  [release-please configuration format](https://github.com/googleapis/release-please/blob/main/docs/manifest-releaser.md),
  such as [this repository's configuration](../release-please-config.json), with a single package at the path `.`,
- a `.github/release-please-manifest.json` that holds the released version, such as `{ ".": "1.0.0" }`, or `{}` before
  the first release,
- access to the `RELEASE_APP_CLIENT_ID` and `RELEASE_APP_PRIVATE_KEY` secrets of the release app, which must be installed
  on the repository,
- the `contents: read` permission, since the release app's token makes every write, and
- no `concurrency` block in the caller with the group `run-release-please`. The called workflow already uses that group,
  and a run would conflict with itself.

```yaml
name: Release

on:
  push:
    branches: [main]

permissions:
  contents: read

jobs:
  release:
    uses: coordinatekit/actions/.github/workflows/run-release-please.yml@v1
    secrets: inherit
```

A repository that already uses release-please moves its two files into `.github/` in the same commit that adds the call.

## `sync-labels.yml`

The `sync-labels.yml` workflow makes the calling repository's labels match its `.github/labels.yml`. It creates and
updates the labels in the file and deletes the labels that the file does not list. On a `pull_request` event it is a dry
run, which logs the changes without making them.

The calling repository needs:

- a `.github/labels.yml` in the
  [`ghaction-github-labeler`](https://github.com/crazy-max/ghaction-github-labeler) format, and
- the `contents: read` and `issues: write` permissions.

```yaml
name: Sync Labels

on:
  push:
    branches: [main]
    paths:
      - ".github/labels.yml"
      - ".github/workflows/sync-labels.yml"
  pull_request:
    paths:
      - ".github/labels.yml"
      - ".github/workflows/sync-labels.yml"

permissions:
  contents: read
  issues: write

jobs:
  sync:
    uses: coordinatekit/actions/.github/workflows/sync-labels.yml@v1
```
