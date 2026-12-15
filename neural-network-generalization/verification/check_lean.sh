#!/usr/bin/env bash
# Run from a checkout with the pinned Lean and mathlib dependencies.
# The independent November components have a separate verification record.
set -euo pipefail
here="$(cd -- "$(dirname -- "$0")" && pwd)"
cd "$here/../lean"
unset LEAN_PATH
case "${1:-all}" in
  shared|conditional|prefix|all) ;;
  *) printf 'Usage: %s [shared|conditional|prefix|all]\n' "$0" >&2; exit 2 ;;
esac
if [[ "${1:-all}" =~ ^(shared|all)$ ]]; then
  # Include auxiliary modules that have no path from the main import.
  mapfile -t roots < <(python3 - <<'PY'
from pathlib import Path
import re
files = sorted(Path("NeuralGeneralization").rglob("*.lean"))
modules = {".".join(p.with_suffix("").parts) for p in files}
imports = set()
for p in [Path("NeuralGeneralization.lean"), *files]:
    imports.update(re.findall(r"^import (NeuralGeneralization\.[A-Za-z0-9_.]+)$",
                              p.read_text(), re.M))
print("NeuralGeneralization")
for m in sorted(modules - imports):
    print(m)
PY
)
  lake build "${roots[@]}"
  python3 "$here/audit_modules.py" shared
  for proof in Audit.lean Check*.lean; do
    printf 'Checking %s\n' "$proof"
    lake env lean "$proof"
  done
fi
if [[ "${1:-all}" =~ ^(conditional|all)$ ]]; then
  bash ../works-in-progress/conditional-nonpolynomial-learning/lean/build.sh "$PWD"
  python3 "$here/audit_modules.py" conditional
fi
if [[ "${1:-all}" =~ ^(prefix|all)$ ]]; then
  bash ../works-in-progress/boolean-depth-barriers/lean/build-analytic.sh "$PWD"
  python3 "$here/audit_modules.py" prefix
fi
