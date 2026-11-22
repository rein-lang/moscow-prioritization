# moscow-prioritization

A [Rein](https://rein-lang.com) program that prioritizes any list of items with [MoSCoW](https://en.wikipedia.org/wiki/MoSCoW_method). The items can be features, requirements, bugs, tasks, or anything else that competes for one time box.

The agent collects the items from where they are. The user gives the goal, the time box and the capacity. A subagent puts each item in one category with a reason and an effort. A script checks that the plan fits the capacity. The user approves the plan, and the program writes `moscow.md`.

| Category | Test |
| --- | --- |
| **Must have** | Without it, the goal of the time box fails, or the result is illegal or unsafe. No workaround exists. |
| **Should have** | Important, but a workaround exists, or it can wait one time box. |
| **Could have** | A small gain. The first to drop when time runs out. |
| **Won't have this time** | Agreed out of this time box. It is not "never". |

## Install

```sh
rein install -g "github:rein-lang/moscow-prioritization#<commit sha>"
```

The scripts need only a POSIX shell, `awk`, `sed` and `grep`.

## Use

```sh
rein step moscow-prioritization \
  --input items=<where the items are> \
  --input folder=<folder that gets moscow.md>
```

`items` can be a file (`backlog.md`, `requirements.csv`), a link (an issue tracker query, a document), or a list in plain words. `folder` is where the program writes the plan.

## Graph

```mermaid
flowchart TD
    M["main"] -- "no earlier run" --> C["collect_items"]
    M -- "items, no scope" --> S["set_scope"]
    M -- "items and scope" --> K["classify"]
    C -- "two or more items" --> S
    C -- "none or one item" --> X["ask, or stop"]
    S -- "goal and capacity given" --> K
    K -- "fits" --> R["classify/review"]
    K -- "too many musts, or over capacity" --> B["classify/rebalance"]
    B -- "fits after the user's picks" --> R
    R -- "approve" --> V["classify/review/save"]
    R -- "change" --> F["write feedback, start again"]
    F -.-> M
    R -- "start over" --> D["delete work files, start again"]
    D -.-> M
    V -- "linked items, user wants labels" --> L["label items in the tracker"]
    V -- "no labels" --> E["done"]
```

| File | Job |
| --- | --- |
| `main.rein` | Entry. Resumes from the work files in `.moscow/` when an earlier run wrote them. |
| `collect_items.rein` | Reads the items from their source into `.moscow/items.tsv`, one row per item. |
| `set_scope.rein` | Asks the user for the goal, the time box, the capacity, the effort unit and the Must limit. |
| `classify.rein` | A subagent puts each item in a category, with an effort and a reason. `scripts/check-moscow.sh` checks the plan. |
| `classify/rebalance.rein` | The plan breaks a limit. The user picks the items that move down. |
| `classify/review.rein` | `scripts/render.sh` writes `moscow.md`. The user approves it, asks for changes, or starts over. |
| `classify/review/save.rein` | Keeps the plan. Adds the categories as labels in the tracker when the user wants that. |
| `scripts/test.sh` | Self-test for the scripts. |

## Rules the script checks

`scripts/check-moscow.sh` decides if the plan fits. The prompt does not.

- Each row has a unique id, one category, a positive effort, the item text and a reason.
- Must effort is at most the Must limit of the capacity. The default limit is 60 percent, the usual DSDM guideline. The user can set another limit.
- Must + Should + Could effort is at most the capacity. What does not fit is Won't have this time.

The last line it prints is `fits`, `bad table`, `too many musts` or `over capacity`. The agent answers with that line, and the program picks the next step from it.

## Output

The program writes these files to `<folder>/`:

- `moscow.md`: the goal, the time box, a budget table, and the four lists with the effort and the reason of each item.
- `moscow.tsv`: the same items as a table, so a later run can start from it.

Work files go to `<folder>/.moscow/`. The program deletes that folder at the end. To prioritize again, move `moscow.tsv` to `.moscow/items.tsv` and start the program. It asks for the new scope and checks each item again.

## Patterns this program shows

- **Rules in code.** Typed answers (unions, booleans) pick each branch. See the `switch` on `check.result` in `classify.rein`.
- **A script as a gate.** `check-moscow.sh` owns the capacity rules. The agent runs it and answers with its last line.
- **Resume from work files.** `scripts/resume.sh` tells `main` how far an earlier run got.
- **Retry without a cycle.** Rein has no loops. On "change", the agent writes the feedback and starts the program again. `main` finds the work files and goes to `classify`.
- **The user decides.** The agent never drops a Must by itself. In `rebalance`, the user picks what moves down.

## Develop

Run `git config core.hooksPath .githooks` once. Each push then runs `rein check .` and `scripts/test.sh`. Both must pass, and `rein check .` must report 0 errors and 0 warnings.

## License

MIT
