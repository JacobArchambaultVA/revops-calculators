# revops

Bash scripts that estimate the cost of recurring engineering overhead across the `ped-services*` repos cloned under `~/source/repos`.

## Requirements

- Bash shell (Git Bash, WSL, or Linux/macOS shell)
- `git`, `awk`, `sed`, `grep`
- `gh`, authenticated against the repos' host (the owner/repo comes from each clone's `origin` remote)

Run `git fetch` in each repo first so history is current. Run the scripts from anywhere; they look for clones in `~/source/repos`.

## Layout

- `lib/guards.sh` - argument validation (`require_numbers`, `require_dir`).
- `lib/print_cost_table.sh` - the shared cost table (`print_cost_table`).
- `lib/cancellation_common.sh` - repo discovery, the per-repo start date, and one function per cancellation metric (`metric_pr_count`, `metric_push_count`, `metric_rerun_count`), plus parallel helpers and API retry handling.

All costs use `count * annual_salary / 2080 work hours * minutes / 60`. Defaults: 15 minutes and $125k.

## Scripts

### `inspector_ignore_cost_calculator.sh`

Counts commits (all branches, merges included) that modified `.inspector-ignore` in each repo, with a cost floor based on minutes per change and annual salary. Each change is costed for 3 actors (committer, dev lead review, CM lead review), so the cost is tripled. Run `git fetch --all` first so remote branches are included.

```bash
bash inspector_ignore_cost_calculator.sh [minutes_per_change] [annual_salary]
bash inspector_ignore_cost_calculator.sh 30 120000
```

### Pipeline cancellation cost

Three scripts estimate the cost of manually re-running required checks that were cancelled by duplicate pipeline triggers (`cancel-in-progress`). They differ only in what they count, and print the same table (repo, since, count, cost, with a total row).

Each repo's start date is detected from git history as the earliest of: the first commit merged to the default branch that added `cancel-in-progress` to any workflow except the non-required ones (`delete_failed_workflow_runs.yml`, `markdown-linter.yml`, `python-lint.yml`), and the merge date of a common template whose own `concurrency` block cancels runs, for any repo that calls it (currently `codeql-template.yml` and `deploy-dev-template.yml`; the repo's own adoption date is ignored because open PRs inherit the template by syncing the default branch). Repos with neither show `-` and 0.

| Script | Counts | Role |
|---|---|---|
| `pipeline_cancellation_cost_calculator.sh` | PRs created since the start date | cost floor |
| `pipeline_cancellation_rerun_cost_calculator.sh` | commits with a workflow run re-run after a cancelled attempt | measured re-runs |
| `pipeline_cancellation_push_cost_calculator.sh` | distinct (head branch, head sha) pairs with `pull_request` runs, i.e. pushes to open PRs | cost ceiling |

```bash
bash pipeline_cancellation_cost_calculator.sh [minutes_per_pr] [annual_salary]
bash pipeline_cancellation_push_cost_calculator.sh [minutes_per_push] [annual_salary]
bash pipeline_cancellation_rerun_cost_calculator.sh [minutes_per_commit] [annual_salary]
```

Notes:

- The Actions runs API returns at most 1000 results per filtered query, so runs are fetched in weekly windows that are split further when needed.
- A run's `pull_requests` field is empty once its branch is deleted, so pushes are keyed on branch and sha instead.
- The re-run script looks up every earlier attempt of each re-run run (one call each) and is the slowest, about 20 minutes for all repos. A full run uses about 3,300 of the 5,000 requests per hour, so run it at most once an hour. Rate-limit errors stop the run immediately with a one-line message.
- `PARALLEL_REPOS` (default 3) sets how many repos the push and re-run scripts process at once.
- If any repo fails, no table is printed.
