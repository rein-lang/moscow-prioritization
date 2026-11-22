#!/bin/sh
# Check .moscow/items.tsv against .moscow/scope.md.
# The last line is one of: fits, bad table, too many musts, over capacity.
# Exit code: 0 fits, 1 bad table, 2 too many musts, 3 over capacity.
#
# Rules:
# - Each row has a unique id, a category (must, should, could or wont),
#   a positive effort, the item text and a reason.
# - Must effort is at most must_limit percent of the capacity.
# - Must + should + could effort is at most the capacity. What does not fit
#   is wont: not in this time box.
#
# Usage: check-moscow.sh <folder>
set -eu
dir="${1:?usage: check-moscow.sh <folder>}/.moscow"
for f in items.tsv scope.md; do
  if [ ! -s "$dir/$f" ]; then
    echo "$f: missing"
    echo "bad table"
    exit 1
  fi
done

field() { sed -n "s/^$1: *//p" "$dir/scope.md" | head -n 1; }
cap=$(field capacity)
limit=$(field must_limit)
unit=$(field unit)
[ -n "$limit" ] || limit=60

awk -F '\t' -v cap="$cap" -v limit="$limit" -v unit="$unit" '
function positive(s) { return s ~ /^[0-9]+([.][0-9]+)?$/ && s + 0 > 0 }
function fail(msg) { print "row " NR " (" id "): " msg; bad = 1 }
NR == 1 {
  if ($0 != "id\tcategory\teffort\titem\tlink\treason") {
    print "row 1: the header is not id, category, effort, item, link, reason"
    bad = 1
  }
  next
}
/^[[:space:]]*$/ { next }
{
  rows++
  id = $1
  if (NF != 6) { fail("has " NF " fields, not 6"); next }
  if (id == "" || id == "-") fail("no id")
  if (id in seen) fail("id used twice")
  seen[id] = 1
  c = $2
  if (c != "must" && c != "should" && c != "could" && c != "wont")
    fail("category \"" c "\" is not must, should, could or wont")
  if (!positive($3)) fail("effort \"" $3 "\" is not a positive number")
  if ($4 == "" || $4 == "-") fail("no item text")
  if ($6 == "" || $6 == "-") fail("no reason")
  sum[c] += $3
}
END {
  if (!positive(cap)) { print "scope.md: capacity is not a positive number"; bad = 1 }
  if (rows < 2) { print "items.tsv: fewer than 2 items"; bad = 1 }
  if (bad) { print "bad table"; exit 1 }
  planned = sum["must"] + sum["should"] + sum["could"]
  printf "capacity: %g %s\n", cap, unit
  n = split("must should could wont", cats, " ")
  for (i = 1; i <= n; i++) {
    k = cats[i]
    printf "%s: %g %s (%.0f%% of capacity)\n", k, sum[k], unit, 100 * sum[k] / cap
  }
  printf "planned (must + should + could): %g %s (%.0f%% of capacity)\n",
    planned, unit, 100 * planned / cap
  if (100 * sum["must"] > limit * cap) {
    printf "must effort is over the limit of %g%% of capacity\n", limit
    print "too many musts"
    exit 2
  }
  if (planned > cap) {
    print "must + should + could effort is over the capacity"
    print "over capacity"
    exit 3
  }
  print "fits"
}' "$dir/items.tsv"
