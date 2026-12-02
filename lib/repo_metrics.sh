#!/usr/bin/env bash
# Shared repo loop for the git-based cost calculators. Source this file; do not run it.

# emit_repo_counts <metric_function> [since_label] - from the directory containing the clones, calls
# <metric_function> <repo_dir> for each ped-services* git repo (it must print one integer) and prints
# "repo<TAB>count" rows, or "repo<TAB>since_label<TAB>count" rows when a since_label is given.
emit_repo_counts() {
  local metric=$1 since_label=${2:-} repo count
  for repo in ped-services*/; do
    repo="${repo%/}"
    git -C "$repo" rev-parse --is-inside-work-tree >/dev/null 2>&1 || continue
    count=$("$metric" "$repo")
    if [[ -n "$since_label" ]]; then
      printf '%s\t%s\t%d\n' "$repo" "$since_label" "$count"
    else
      printf '%s\t%d\n' "$repo" "$count"
    fi
  done
}
