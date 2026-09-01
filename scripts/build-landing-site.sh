#!/bin/sh
set -eu

repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
source_dir="$repo_dir/site/landing"
output_dir="$repo_dir/.build/landing"

rm -rf "$output_dir"
mkdir -p "$output_dir"

cp "$source_dir/index.html" "$output_dir/index.html"
cp "$source_dir/styles.css" "$output_dir/styles.css"
cp "$source_dir/favicon.svg" "$output_dir/favicon.svg"

echo "$output_dir"
