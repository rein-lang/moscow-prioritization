#!/bin/sh
# Write <folder>/moscow.md from .moscow/scope.md and .moscow/items.tsv.
# Run check-moscow.sh first: this script trusts the table.
# Usage: render.sh <folder>
set -eu
folder="${1:?usage: render.sh <folder>}"
dir="$folder/.moscow"

field() { sed -n "s/^$1: *//p" "$dir/scope.md" | head -n 1; }
goal=$(field goal)
box=$(field time_box)
cap=$(field capacity)
unit=$(field unit)
limit=$(field must_limit)
[ -n "$limit" ] || limit=60

awk -F '\t' -v goal="$goal" -v box="$box" -v cap="$cap" -v unit="$unit" \
  -v limit="$limit" '
function cell(s) { gsub(/\|/, "\\|", s); return s }
NR == 1 || /^[[:space:]]*$/ { next }
{
  c = $2
  n[c]++
  sum[c] += $3
  item = cell($4)
  if ($5 != "-" && $5 != "") item = "[" item "](" $5 ")"
  rows[c] = rows[c] "| " cell($1) " | " item " | " $3 " | " cell($6) " |\n"
}
END {
  split("must should could wont", key, " ")
  name[1] = "Must have"
  name[2] = "Should have"
  name[3] = "Could have"
  name[4] = "Won\047t have this time"
  print "# MoSCoW plan"
  print ""
  print "- Goal: " goal
  print "- Time box: " box
  printf "- Capacity: %g %s\n", cap, unit
  printf "- Must limit: %g%% of capacity\n", limit
  print ""
  print "## Budget"
  print ""
  print "| Category | Items | Effort | Share of capacity |"
  print "| --- | ---: | ---: | ---: |"
  for (i = 1; i <= 4; i++) {
    k = key[i]
    printf "| %s | %d | %g | %.0f%% |\n", name[i], n[k], sum[k], 100 * sum[k] / cap
  }
  for (i = 1; i <= 4; i++) {
    k = key[i]
    print ""
    print "## " name[i]
    print ""
    if (!n[k]) { print "None."; continue }
    print "| Id | Item | Effort | Reason |"
    print "| --- | --- | ---: | --- |"
    printf "%s", rows[k]
  }
  print ""
  print "Won\047t have this time means not in this time box. It does not mean never."
}' "$dir/items.tsv" > "$folder/moscow.md"
echo "$folder/moscow.md"
