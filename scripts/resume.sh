#!/bin/sh
# Print how far an earlier run got: "none", "items" or "items and scope".
# Usage: resume.sh <folder>
set -eu
dir="${1:?usage: resume.sh <folder>}/.moscow"
if [ ! -s "$dir/items.tsv" ]; then
  echo "none"
elif [ ! -s "$dir/scope.md" ]; then
  echo "items"
else
  echo "items and scope"
fi
