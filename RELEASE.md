---
title: Releasing
---

A release of this repository is cut by merging the release pull request that [release-please](https://github.com/googleapis/release-please) keeps open against `main`. The `Release` workflow in `.github/workflows/self-run-release-please.yml` runs on every push to `main` and calls the shared [`run-release-please.yml`](.github/workflows/README.md#run-release-pleaseyml) workflow. It opens a pull request with a title like `chore: release 1.2.0`, holding the next version and its changelog entry, and updates that pull request as further changes merge.

## Cutting a release

1. Open the release pull request.
2. Check the version and the new `CHANGELOG.md` entry.
3. Merge the pull request.

The pull request can stay open until there is something worth releasing. A Dependabot update is a `build` commit, so it is enough on its own to open one.

## Release contents

Merging the pull request for version `1.2.0` starts a `Release` run that creates:

- the `v1.2.0` tag,
- the GitHub Release for that tag, and
- the floating tags `v1` and `v1.2`, which move to the released commit, or are created if they do not exist.

## Version numbers

The next version comes from the commits on `main` since the last release. The largest change among them decides it.

| Commit                                                           | Bump  | Next version after `1.2.3` |
| ---------------------------------------------------------------- | ----- | -------------------------- |
| Any type marked with `!` or carrying a `BREAKING CHANGE:` footer | Major | `2.0.0`                    |
| `feat`                                                           | Minor | `1.3.0`                    |
| `fix`, `perf`, `build`, or `revert`                              | Patch | `1.2.4`                    |

Other types, such as `chore`, `ci`, and `docs`, neither open a release pull request nor appear in the changelog unless they mark a breaking change. The first release is `1.0.0`.

To choose the version yourself, add a `Release-As` footer to the message of a commit merged to `main`:

```
chore: prepare the next major version

Release-As: 2.0.0
```

## Recovery

The `floating-tags` job runs after the release exists. If it fails, open the workflow run and choose "Re-run failed jobs". "Re-run all jobs" does not move the tags: the `release` job finds the release already made and reports that it created none, so `floating-tags` is skipped.
