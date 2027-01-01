#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
cp source/*.tex "$out"
for pass in 1 2 3; do
  (cd "$out" && pdflatex -interaction=nonstopmode -halt-on-error paper.tex)
done
if grep -E 'Warning:|Overfull|Underfull' "$out/paper.log"; then
  echo 'Check the typesetting warnings.' >&2
  exit 1
fi
cp "$out/paper.pdf" paper.pdf
