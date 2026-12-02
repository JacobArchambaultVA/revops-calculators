#!/usr/bin/env bash
# Counts commits that modified any .inspector-ignore file in each ped-services* repo
# under ~/source/repos (all branches, merges included) and estimates a cost floor for that effort.
# Defaults to 15 minutes per change at a $125k annual salary (2080 work hours/year).
# Each change involves 3 actors (committer, dev lead review, CM lead review), so cost is tripled.
# Run `git fetch --all` in each repo first so remote branches are included.
#
# Usage: inspector_ignore_cost_calculator.sh [minutes_per_change] [annual_salary]

set -euo pipefail

lib_dir="$(dirname "${BASH_SOURCE[0]}")/lib"
source "$lib_dir/guards.sh"
source "$lib_dir/print_cost_table.sh"
source "$lib_dir/repo_metrics.sh"

base_dir="$HOME/source/repos"
minutes_per_change="${1:-15}"
annual_salary="${2:-125000}"
actors_per_change=3

require_numbers minutes_per_change annual_salary
require_dir "$base_dir"

cd "$base_dir"

# metric_inspector_ignore_count <repo_dir> - commits that touched an .inspector-ignore file.
metric_inspector_ignore_count() {
  # --full-history keeps merge commits that touched the file; the default simplification drops them.
  git --no-pager -C "$1" log --all --full-history --format=%H -- ':(glob)**/.inspector-ignore' | wc -l
}

emit_repo_counts metric_inspector_ignore_count |
  print_cost_table "change count" "cost floor" "$minutes_per_change" "$annual_salary" "$actors_per_change" 0 "change count" "cost floor" "$minutes_per_change" "$annual_salary" "$actors_per_change" 0
