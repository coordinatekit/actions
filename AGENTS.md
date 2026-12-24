# coordinatekit/actions

Composite GitHub Actions for CoordinateKit repositories.

## Layout

```
<action>/action.yml            # the composite action
<action>/<action>.sh           # its code, executable
<action>/README.md             # usage and inputs
test/run.sh                    # lints and tests
test/test_helper.bash          # setup shared by the tests
test/<action>/<action>.bats    # unit tests
.github/workflows/test-<action>.yml
.github/workflows/test.yml     # calls each test workflow
```

## Naming

Each action is a top-level directory whose name starts with a verb, such as `run-mutation-tests`. The code is in a script beside `action.yml`, not inline in a `run:` block, so shellcheck and the tests can reach it.

## Tests

Install the tools with `brew install bats-core shellcheck` or `sudo apt-get install bats shellcheck`, then run:

```sh
test/run.sh                       # every action
test/run.sh run-mutation-tests    # one action
```

## Adding an action

1. Create `<action>/` with `action.yml`, the script, and `README.md`, and add tests under `test/<action>/`.
2. Add `!/<action>/` to `.gitignore`, which ignores every top-level entry that it does not list.
3. Add `.github/workflows/test-<action>.yml` with a `workflow_call` trigger.
4. In `.github/workflows/test.yml`, add a job that calls it, and list that job in the `needs` of `all-tests`.
5. Add the action to the index in `README.md`.
