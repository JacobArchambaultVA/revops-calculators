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
print_cost_table() {
  awk -F '\t' -v count_label="$1" -v cost_label="$2" -v mins="$3" -v salary="$4" \
    -v mult="$5" -v with_since="$6" \
    -v model="${COST_MODEL:-0}" -v wait="${WAIT_MINUTES:-30}" -v fix="${FIX_MINUTES:-30}" \
    -v announce="${ANNOUNCE_MINUTES:-5}" -v loaded="${LOADED_MULTIPLIER:-1.3}" \
    -v p_lo="${BLOCKED_LOW:-0.25}" -v p_mid="${BLOCKED_EXPECTED:-0.5}" -v p_hi="${BLOCKED_HIGH:-0.75}" '
  function dashes(n,   s) { s = sprintf("%*s", n, ""); gsub(/ /, "-", s); return s }
  function row(a, b, c, d, e, f, g, h) {
    if (with_since) printf "%-45s  %10s  %*s  %12s", a, b, w, c, d
    else printf "%-45s  %*s  %12s", a, w, c, d
    if (model) printf "  %12s  %12s  %12s  %12s", e, f, g, h
    printf "\n"
  }
  function incident_cost(n, p) {
    return n * (mult * mins + mult * p * wait + fix) / 60 * hourly * loaded
  }
  function avoidable(n,   a) {
    a = n * (mult * p_mid * wait + fix - mult * announce) / 60 * hourly * loaded
    return a > 0 ? a : 0
  }
  function money(x) { return sprintf("$%.2f", x) }
  function sep() {
    row("----", "-----", dashes(length(count_label)), dashes(length(cost_label)), dashes(12), dashes(12), dashes(12), dashes(12))
  }
  function data(label, since, n) {
    row(label, since, sprintf("%d", n), money(n * rate), money(incident_cost(n, p_lo)),
        money(incident_cost(n, p_mid)), money(incident_cost(n, p_hi)), money(avoidable(n)))
  }
  BEGIN {
    hourly = salary / 2080
    rate = hourly * mins / 60 * mult
    w = length(count_label) > 10 ? length(count_label) : 10
    row("repo", "since", count_label, cost_label, "low", "expected", "high", "avoidable")
    sep()
  }
  {
    data($1, $2, $NF)
    total += $NF
  }
  END {
    sep()
    data("TOTAL", "", total)
  }'
}
