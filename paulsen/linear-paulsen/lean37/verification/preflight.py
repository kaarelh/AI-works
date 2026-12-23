"""Check the frozen inputs, source inventory and direct imports. Optionally verify package revisions."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
BASE = '4b03ad8f1e30b4734fc8ed2d409de3aeb0b52d8f'
PAPER = ROOT.parent / 'paper-projection'
BLOBS = {'tex':'260917bc63bf0773aa75845ad44f770f6803fcdf',
         'pdf':'1f3e8836bc758f225fd0910c5643084733ea1145'}


def sources():
    files = []
    for folder, dirs, names in os.walk(ROOT):
        dirs[:] = [name for name in dirs if name != '.lake']
        files.extend(Path(folder) / name for name in names if name.endswith('.lean'))
    files.sort()
    inventory = {'.'.join(p.relative_to(ROOT).with_suffix('').parts) for p in files}
    listed = set((ROOT / 'verification/modules.txt').read_text().splitlines())
    if inventory != listed:
        raise SystemExit(f'Lean inventory mismatch {inventory ^ listed}')
    imports = set()
    count = 0
    digest = hashlib.sha256()
    for file in files:
        name = file.relative_to(ROOT).as_posix()
        data = file.read_text()
        digest.update((name + '\0' + data + '\0').encode())
        count += len(re.findall(r'^(?:@\[simp\] )?theorem\s+', data, re.M))
        pattern = r'\b(sorry|sorryAx|admit|native_decide|unsafe|implemented_by|extern|set_option)\b|^\s*(?:private |public )?(axiom|constant|opaque)\s'
        if name != 'Dec23Audit.lean':
            pattern += r'|\b(run_cmd|run_tac|partial|elab|macro|initialize)\b'
        hit = re.search(pattern, data, re.M)
        if hit:
            raise SystemExit(f'Inspect {name}, found {hit.group()!r}')
        for imp in re.findall(r'^(?:public )?import (\S+)\s*$',data,re.M):
            if imp in inventory:
                continue
            if not (imp.startswith('Mathlib.') or (name == 'Dec23Audit.lean' and imp.startswith('Lean.'))):
                raise SystemExit(f'Unexpected import in {name}: {imp}')
            imports.add(imp)
    print(f'{len(files)} Lean source files, {count} explicit theorems. Source scan passed.')
    print('SHA256 over ordered Lean paths and text', digest.hexdigest())
    print('External direct imports')
    print(*sorted(imports), sep='\n')


def check_paper():
    print('Manuscript commit', BASE)
    for ext, blob in BLOBS.items():
        name = 'linear-paulsen-projection.' + ext
        data = (PAPER / name).read_bytes()
        value = hashlib.sha1(f'blob {len(data)}\0'.encode() + data).hexdigest()
        if value != blob:
            raise SystemExit(f'Check manuscript revision for {name}: {value}')
        print(name, value)


def packages(cache):
    manifest = json.loads((ROOT / 'lake-manifest.json').read_text())
    for dep in manifest['packages']:
        path = cache / '.lake/packages' / dep['name']
        commit = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=path, text=True).strip()
        if commit != dep['rev']:
            raise SystemExit(f"Unexpected {dep['name']} revision {commit}")
        changes = subprocess.check_output(
            ['git', '--no-optional-locks', 'diff', '--name-only', 'HEAD', '--'], cwd=path, text=True)
        if changes:
            raise SystemExit(f"Tracked changes in {dep['name']}: {changes}")
        print('Pinned', dep['name'], commit, 'with clean tracked files')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cache-root', type=Path)
    args = parser.parse_args()
    check_paper()
    sources()
    if args.cache_root:
        packages(args.cache_root.resolve())
