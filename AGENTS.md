# coordinatekit/actions

Composite GitHub Actions and reusable workflows for CoordinateKit repositories.

## Layout

```
<action>/action.yml                           # the composite action
<action>/<action>.sh                          # its code, executable
<action>/README.md                            # usage and inputs
test/run.sh                                   # lints and tests
test/test_helper.bash                         # setup shared by the tests
test/<action>/<action>.bats                   # unit tests
.github/workflows/<name>.yml                  # a shared reusable workflow
.github/workflows/README.md                   # usage of the shared workflows
.github/workflows/self-<name>.yml             # this repository's own workflows
.github/workflows/self-test-<action>.yml      # tests one action
.github/workflows/self-test.yml               # calls each test workflow
```

## Naming

Each action is a top-level directory whose name starts with a verb, such as `run-mutation-tests`. The code is in a script beside `action.yml`, not inline in a `run:` block, so shellcheck and the tests can reach it.

GitHub accepts reusable workflows only directly in `.github/workflows/`, so shared and local workflows sit side by side. A local workflow's filename starts with `self-`. A file without the prefix is shared, and its path is public API: renaming or removing it breaks the repositories that call it.

## Tests

Install the tools with `brew install bats-core shellcheck` or `sudo apt-get install bats shellcheck`, then run:

```sh
test/run.sh                       # every action
test/run.sh run-mutation-tests    # one action
```

## Adding an action

1. Create `<action>/` with `action.yml`, the script, and `README.md`, and add tests under `test/<action>/`.
2. Add `!/<action>/` to `.gitignore`, which ignores every top-level entry that it does not list.
3. Add `.github/workflows/self-test-<action>.yml` with a `workflow_call` trigger.
4. In `.github/workflows/self-test.yml`, add a job that calls it, and list that job in the `needs` of `all-tests`.
5. Add the action to the index in `README.md`.

## Adding a shared workflow

1. Create `.github/workflows/<name>.yml` with a `workflow_call` trigger.
2. Add `.github/workflows/self-<name>.yml`, which calls it with `uses: ./.github/workflows/<name>.yml`, so this repository runs it too.
3. Document it in `.github/workflows/README.md`.
4. Add it to the index in `README.md`.
