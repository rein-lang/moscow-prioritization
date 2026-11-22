#!/bin/sh
# Write .moscow/scope.md from the user's answers.
# Usage: write-scope.sh <folder> <goal> <time box> <capacity> <unit> [must limit]
# Use "-" for an answer the user did not give. The unit defaults to points.
# The must limit is a percent of the capacity and defaults to 60.
set -eu
usage="usage: write-scope.sh <folder> <goal> <time box> <capacity> <unit> [must limit]"
[ $# -ge 5 ] || { echo "$usage" >&2; exit 1; }
dir="$1/.moscow"
goal="$2"
box="$3"
cap="$4"
unit="$5"
limit="${6:--}"

positive() {
  echo "$1" | grep -Eq '^[0-9]+([.][0-9]+)?$' &&
    [ "$(echo "$1" | awk '{ print ($1 > 0) }')" = 1 ]
}

[ "$goal" != "-" ] || { echo "no goal" >&2; exit 1; }
positive "$cap" || { echo "capacity is not a positive number: $cap" >&2; exit 1; }
[ "$limit" != "-" ] || limit=60
if ! positive "$limit" || [ "$(echo "$limit" | awk '{ print ($1 <= 100) }')" != 1 ]; then
  echo "must limit is not a percent from 1 to 100: $limit" >&2
  exit 1
fi
[ "$unit" != "-" ] || unit=points
[ "$box" != "-" ] || box="not given"

mkdir -p "$dir"
{
  echo "# Scope"
  echo
  echo "goal: $goal"
  echo "time_box: $box"
  echo "capacity: $cap"
  echo "unit: $unit"
  echo "must_limit: $limit"
} > "$dir/scope.md"
echo "$dir/scope.md"
