#!/usr/bin/env bash
# Cost table printer for the revops cost calculators. Source this file; do not run it.

# print_cost_table <count_label> <cost_label> <minutes> <annual_salary> <multiplier> <with_since>
# Reads tab-separated rows from stdin: repo, [since,] count (since only when with_since=1).
# Cost per row is count * salary / 2080 hours * minutes / 60 * multiplier. Appends a TOTAL row.
#
# With COST_MODEL=1 the table also shows a fuller estimate per incident (multiplier = actors affected):
#   person-minutes = actors * minutes                     touch/interrupt time (the floor above)
#                  + actors * P(blocked) * WAIT_MINUTES   waiting on the fix, CI, or an answer
#                  + FIX_MINUTES                          diagnosis and rework by whoever fixes it
#   cost = person-minutes / 60 * (salary / 2080) * LOADED_MULTIPLIER
# P(blocked) is BLOCKED_LOW / BLOCKED_EXPECTED / BLOCKED_HIGH, giving low / expected / high columns.
# The avoidable column is the expected wait + fix cost minus the cost of an advance heads-up
# (ANNOUNCE_MINUTES per actor); it is the part attributable to the lack of communication.
# Env defaults: WAIT_MINUTES=30 FIX_MINUTES=30 ANNOUNCE_MINUTES=5 LOADED_MULTIPLIER=1.3
#               BLOCKED_LOW=0.25 BLOCKED_EXPECTED=0.5 BLOCKED_HIGH=0.75
# These defaults are placeholders: calibrate them from CI run times, PR timestamps, and a short survey.
#
# The work is split in two stages joined by a pipe, so each can be used on its own:
#   compute_cost_rows  - math only: input rows -> numeric TSV (label, since, count, floor, low, expected, high,
#                        avoidable) ending in a TOTAL row.
#   render_cost_table  - formatting only: that TSV -> the aligned table.
_print_cost_table_lib_dir="$(dirname "${BASH_SOURCE[0]}")"
source "$_print_cost_table_lib_dir/cost_math.sh"
source "$_print_cost_table_lib_dir/table_format.sh"

# compute_cost_rows <minutes> <annual_salary> <multiplier>
compute_cost_rows() {
  awk -F '\t' -v OFS='\t' -v mins="$1" -v salary="$2" -v mult="$3" \
    -v wait="${WAIT_MINUTES:-30}" -v fix="${FIX_MINUTES:-30}" \
    -v announce="${ANNOUNCE_MINUTES:-5}" -v loaded="${LOADED_MULTIPLIER:-1.3}" \
    -v p_lo="${BLOCKED_LOW:-0.25}" -v p_mid="${BLOCKED_EXPECTED:-0.5}" -v p_hi="${BLOCKED_HIGH:-0.75}" "
  $COST_MATH_AWK
  "'
  function emit(label, since, n) {
    printf "%s\t%s\t%d\t%.17g\t%.17g\t%.17g\t%.17g\t%.17g\n", label, since, n, floor_cost(n),
      incident_cost(n, p_lo), incident_cost(n, p_mid), incident_cost(n, p_hi), avoidable(n)
  }
  BEGIN { init_cost_rates() }
  {
    emit($1, $2, $NF)
    total += $NF
  }
  END { emit("TOTAL", "", total) }'
}

# render_cost_table <count_label> <cost_label> <with_since> - reads compute_cost_rows output.
render_cost_table() {
  awk -F '\t' -v count_label="$1" -v cost_label="$2" -v with_since="$3" -v model="${COST_MODEL:-0}" "
  $TABLE_FORMAT_AWK
  "'
  BEGIN {
    w = length(count_label) > 10 ? length(count_label) : 10
    row("repo", "since", count_label, cost_label, "low", "expected", "high", "avoidable")
    sep()
  }
  {
    if ($1 == "TOTAL") sep()
    row($1, $2, sprintf("%d", $3), money($4), money($5), money($6), money($7), money($8))
  }'
}

print_cost_table() {
  compute_cost_rows "$3" "$4" "$5" | render_cost_table "$1" "$2" "$6"
}
