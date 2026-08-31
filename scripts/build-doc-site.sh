#!/bin/sh
set -eu

repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
output_dir="$repo_dir/.build/site"

command -v pandoc >/dev/null 2>&1 || {
  echo "pandoc is required to build the documentation site." >&2
  exit 1
}

mkdir -p "$output_dir/visuals"

pandoc "$repo_dir/docs/product-brief.md" \
  --standalone \
  --template="$repo_dir/site/template.html" \
  --output="$output_dir/index.html"

cp "$repo_dir/site/styles.css" "$output_dir/styles.css"
cp "$repo_dir/docs/visuals/"*.png "$output_dir/visuals/"

echo "$output_dir"
