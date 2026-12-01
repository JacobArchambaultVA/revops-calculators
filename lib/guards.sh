#!/usr/bin/env bash
# Input guards for the revops cost calculators. Source this file; do not run it.

# require_numbers <variable_name>... - exits unless each named variable holds a non-negative number.
require_numbers() {
  local name
  for name in "$@"; do
    if [[ ! "${!name}" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
      echo "Error: $name '${!name}' is not a valid number" >&2
      exit 1
    fi
  done
}

require_dir() {
  if [[ ! -d "$1" ]]; then
    echo "Error: base directory not found: $1" >&2
    exit 1
  fi
}
