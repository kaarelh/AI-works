#!/usr/bin/env python3
"""Check transitive axioms of every theorem in a specified local module set.

Run after building the sources. Never use an arbitrary existing LEAN_PATH.
For the two standalone projects the object directory is their build output.
They have common module names, so audit one project per process.
"""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SHARED = ROOT / "lean"
PACKAGES = {
    "shared": (SHARED / "NeuralGeneralization", None),
    "conditional": (ROOT / "works-in-progress/conditional-nonpolynomial-learning/lean",
                    ".build/release"),
    "prefix": (ROOT / "works-in-progress/boolean-depth-barriers/lean", ".build"),
}
CHECK = r"""
import Lean.Util.CollectAxioms
import Lean.Elab.Command
open Lean Elab Command in
run_cmd do
  let env ← getEnv
  let allowed := #[``propext, ``Classical.choice, ``Quot.sound]
  let selected := ("__NAMES__".splitOn " ").foldl
    (fun set name => set.insert name) (∅ : Std.HashSet String)
  let mut modules : Nat := 0
  let mut proofs : Nat := 0
  for mod in env.header.modules, data in env.header.moduleData do
    if selected.contains mod.module.toString then
      modules := modules + 1
      for info in data.constants do
        if info.isAxiom then
          throwError "Local axiom: {info.name}"
        if info.isTheorem then
          let axs ← Lean.collectAxioms info.name
          unless (axs.filter fun a => !allowed.contains a).isEmpty do
            throwError "Unexpected axioms for {info.name}: {axs}"
          proofs := proofs + 1
  unless modules == selected.size && proofs > 0 do
    throwError "Expected {selected.size} modules, got {modules} modules and {proofs} proofs"
  logInfo m!"Audited {proofs} theorem declarations across {modules} local modules."
"""


def audit(names, objects=None):
    if not names or len(names) != len(set(names)):
        raise ValueError("No modules or duplicate module names")
    env = dict(os.environ)
    env.pop("LEAN_PATH", None)
    paths = subprocess.check_output(["lake", "env", "printenv", "LEAN_PATH"],
                                    text=True, cwd=SHARED, env=env).strip()
    if objects:
        paths = str(objects.resolve()) + os.pathsep + paths
    with tempfile.TemporaryDirectory() as temp:
        source = Path(temp) / "AuditModules.lean"
        source.write_text("".join(f"import {m}\n" for m in names) +
                          CHECK.replace("__NAMES__", " ".join(names)))
        # Run the pinned Lean compiler, with just the declared build paths.
        subprocess.run(["lean", str(source)], cwd=SHARED, check=True,
                       env={**env, "LEAN_PATH": paths})


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", choices=PACKAGES)
    parser.add_argument("--objects", type=Path, help="Standalone project object directory")
    args = parser.parse_args()
    folder, default_dir = PACKAGES[args.project]
    files = sorted(p for p in folder.rglob("*.lean")
                   if not any(t.startswith(".") for t in p.relative_to(folder).parts))
    if args.project == "shared":
        if args.objects:
            parser.error("The shared project uses Lake's ordinary object directory")
        audit(["NeuralGeneralization"] +
              [".".join(p.relative_to(SHARED).with_suffix("").parts) for p in files])
    else:
        audit([p.stem for p in files], args.objects or folder / default_dir)
