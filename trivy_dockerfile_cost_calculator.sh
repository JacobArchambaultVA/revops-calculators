#!/usr/bin/env bash
# Estimates the cost of Dockerfile rework forced by the Trivy scan added to the ped-services-common CI template.
# For each ped-services* repo under ~/source/repos, counts non-merge commits (all branches) touching a Dockerfile*
# from the day Trivy was introduced up to, but not including, that repo's first .NET 9/10 base-image change
# (an added FROM line pointing at a dotnet 9 or 10 image; the .NET 10 work began in early August).
# By default only commits that look like Trivy remediation are counted: they add a line starting with `&&`
# (consecutive RUN layers collapsed into one). Pass "all" as the 3rd argument to count every Dockerfile commit.
# Defaults to 30 minutes per change at a $125k annual salary (2080 work hours/year).
# Each change involves 3 actors (committer, dev lead review, CM lead review), so cost is tripled.
# Run `git fetch --all` in each repo first so remote branches are included.
# Cherry-picked copies of a change on several branches are counted separately.
#
# Usage: trivy_dockerfile_cost_calculator.sh [minutes_per_change] [annual_salary] [all]
# Env:   TRIVY_START_DATE (default 2026-03-09, first trivy commit in ped-services-common/.github/workflows)

set -euo pipefail

lib_dir="$(dirname "${BASH_SOURCE[0]}")/lib"
source "$lib_dir/guards.sh"
source "$lib_dir/print_cost_table.sh"
source "$lib_dir/repo_metrics.sh"

base_dir="$HOME/source/repos"
minutes_per_change="${1:-60}"
annual_salary="${2:-125000}"
mode="${3:-marker}"
start_date="${TRIVY_START_DATE:-2026-03-09}"
actors_per_change=3

require_numbers minutes_per_change annual_salary
require_dir "$base_dir"

start_epoch=$(date -d "$start_date" +%s)

cd "$base_dir"

# metric_trivy_dockerfile_count <repo_dir> - Dockerfile commits in the Trivy window (see header).
metric_trivy_dockerfile_count() {
  # -U0 keeps the diff to changed lines only; the awk emits one count per repo.
  git --no-pager -C "$1" log --all --no-merges --since="$start_date" --format='@@%H %at' -p -U0 \
      -- ':(glob)**/Dockerfile*' |
    awk -v start="$start_epoch" -v mode="$mode" '
      function flush() {
        if (!have) return
        n++; ts[n] = cts; marker[n] = cmarker
        if (cmig && (cutoff == 0 || cts < cutoff)) cutoff = cts
      }
      /^@@[0-9a-f]{40} / { flush(); have = 1; cts = $2 + 0; cmarker = 0; cmig = 0; next }
      /^\+\+\+/ { next }
      /^\+[ \t]*&&/ { cmarker = 1 }
      /^\+FROM / && /(dotnet|aspnet|sdk|runtime)/ && /[:\/-](9|10)([.\- ]|$)/ { cmig = 1 }
      END {
        flush()
        for (i = 1; i <= n; i++)
          if (ts[i] >= start && (cutoff == 0 || ts[i] < cutoff) && (mode == "all" || marker[i])) c++
        print c + 0
      }'
}

emit_repo_counts metric_trivy_dockerfile_count "$start_date" |
  print_cost_table "change count" "cost floor" "$minutes_per_change" "$annual_salary" "$actors_per_change" 1 "change count" "cost floor" "$minutes_per_change" "$annual_salary" "$actors_per_change" 1
