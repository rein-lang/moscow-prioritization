#!/bin/sh
# Start a new items table: write the header row of .moscow/items.tsv.
# Usage: new-items.sh <folder>
set -eu
dir="${1:?usage: new-items.sh <folder>}/.moscow"
mkdir -p "$dir"
printf 'id\tcategory\teffort\titem\tlink\treason\n' > "$dir/items.tsv"
echo "$dir/items.tsv"
