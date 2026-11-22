#!/bin/sh
# Self-test for the scripts: a plan that fits passes, broken plans fail
# with the right result, and render writes the plan.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tab=$(printf '\t')

expect() { # expect <code> <result> <folder>
  set +e
  "$here/check-moscow.sh" "$3" > "$tmp/out.log"
  code=$?
  set -e
  last=$(tail -n 1 "$tmp/out.log")
  if [ "$code" != "$1" ] || [ "$last" != "$2" ]; then
    echo "check-moscow.sh $3: got $code \"$last\", want $1 \"$2\""
    cat "$tmp/out.log"
    exit 1
  fi
}

row() { # row <folder> <id> <category> <effort> <item> <link> <reason>
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$2" "$3" "$4" "$5" "$6" "$7" \
    >> "$1/.moscow/items.tsv"
}

test "$("$here/resume.sh" "$tmp/plan")" = "none"
"$here/new-items.sh" "$tmp/plan" > /dev/null
row "$tmp/plan" a - - "Sign in" - -
row "$tmp/plan" b - - "Dark mode" - -
test "$("$here/resume.sh" "$tmp/plan")" = "items"

if "$here/write-scope.sh" "$tmp/plan" - - 10 points 2> /dev/null; then
  echo "write-scope.sh took a missing goal"; exit 1
fi
if "$here/write-scope.sh" "$tmp/plan" "Ship v1" - zero points 2> /dev/null; then
  echo "write-scope.sh took a bad capacity"; exit 1
fi
"$here/write-scope.sh" "$tmp/plan" "Ship v1" "Sprint 4" 10 - > /dev/null
grep -q "^must_limit: 60$" "$tmp/plan/.moscow/scope.md"
grep -q "^unit: points$" "$tmp/plan/.moscow/scope.md"
test "$("$here/resume.sh" "$tmp/plan")" = "items and scope"

expect 1 "bad table" "$tmp/plan"
grep -q "category \"-\"" "$tmp/out.log"

cp "$tmp/plan/.moscow/scope.md" "$tmp/scope.md"
"$here/new-items.sh" "$tmp/plan" > /dev/null
row "$tmp/plan" a must 5 "Sign in" "https://example.com/1" "No access without it."
row "$tmp/plan" b should 3 "Export | CSV" - "Users can copy by hand."
row "$tmp/plan" c could 2 "Dark mode" - "Nice to have."
row "$tmp/plan" d wont 8 "Plugins" - "Out of this release."
expect 0 "fits" "$tmp/plan"

"$here/render.sh" "$tmp/plan" > /dev/null
md="$tmp/plan/moscow.md"
grep -q "^- Goal: Ship v1$" "$md"
grep -q "^| Must have | 1 | 5 | 50% |$" "$md"
grep -q "\[Sign in\](https://example.com/1)" "$md"
grep -q 'Export \\| CSV' "$md"
grep -q "^## Won't have this time$" "$md"

mkdir -p "$tmp/musts/.moscow"
cp "$tmp/scope.md" "$tmp/musts/.moscow/scope.md"
"$here/new-items.sh" "$tmp/musts" > /dev/null
row "$tmp/musts" a must 7 "Sign in" - "Core."
row "$tmp/musts" b could 1 "Dark mode" - "Nice."
expect 2 "too many musts" "$tmp/musts"

mkdir -p "$tmp/over/.moscow"
cp "$tmp/scope.md" "$tmp/over/.moscow/scope.md"
"$here/new-items.sh" "$tmp/over" > /dev/null
row "$tmp/over" a must 5 "Sign in" - "Core."
row "$tmp/over" b should 6 "Export" - "Wanted."
expect 3 "over capacity" "$tmp/over"

"$here/new-items.sh" "$tmp/over" > /dev/null
row "$tmp/over" a must 5 "Sign in" - "Core."
row "$tmp/over" a could x "Dark mode" - "-"
printf 'c%sshort row\n' "$tab" >> "$tmp/over/.moscow/items.tsv"
expect 1 "bad table" "$tmp/over"
grep -q "id used twice" "$tmp/out.log"
grep -q "effort \"x\"" "$tmp/out.log"
grep -q "no reason" "$tmp/out.log"
grep -q "has 2 fields" "$tmp/out.log"

echo "scripts ok"
