#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
build_dir="$(mktemp -d)"
trap 'rm -rf "$build_dir"' EXIT
for pass in 1 2 3; do
    pdflatex -halt-on-error -interaction=nonstopmode -output-directory="$build_dir" source/paper.tex
done
cp "$build_dir/paper.pdf" paper.pdf
