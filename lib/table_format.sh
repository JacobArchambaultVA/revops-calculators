#!/usr/bin/env bash
# Table formatting as an awk program fragment. Source this file; do not run it.
# Expects these awk variables: with_since model count_label cost_label, and a column width `w` set by the caller.
read -r -d '' TABLE_FORMAT_AWK <<'AWK' || true
function dashes(n,   s) { s = sprintf("%*s", n, ""); gsub(/ /, "-", s); return s }
function money(x) { return sprintf("$%.2f", x) }
function row(a, b, c, d, e, f, g, h) {
  if (with_since) printf "%-45s  %10s  %*s  %12s", a, b, w, c, d
  else printf "%-45s  %*s  %12s", a, w, c, d
  if (model) printf "  %12s  %12s  %12s  %12s", e, f, g, h
  printf "\n"
}
function sep() {
  row("----", "-----", dashes(length(count_label)), dashes(length(cost_label)), dashes(12), dashes(12), dashes(12), dashes(12))
}
AWK
