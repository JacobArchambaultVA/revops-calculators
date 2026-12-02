#!/usr/bin/env bash
# Cost math as an awk program fragment. Source this file; do not run it.
# Expects these awk variables: salary mins mult wait fix announce loaded p_mid.
# Call init_cost_rates() once (e.g. from BEGIN) before using the other functions.
read -r -d '' COST_MATH_AWK <<'AWK' || true
function init_cost_rates() {
  hourly = salary / 2080
  rate = hourly * mins / 60 * mult
}
function floor_cost(n) { return n * rate }
function incident_cost(n, p) {
  return n * (mult * mins + mult * p * wait + fix) / 60 * hourly * loaded
}
function avoidable(n,   a) {
  a = n * (mult * p_mid * wait + fix - mult * announce) / 60 * hourly * loaded
  return a > 0 ? a : 0
}
AWK
