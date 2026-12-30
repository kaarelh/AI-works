"""Check the frozen inputs, source inventory and direct imports. Optionally verify package revisions."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
CURRENT = 'be4c6676e1d39320e2bb1e6a5aa0a616579e44f0'
PREVIOUS = '4273e3d8a445eb2b5a5a18474659f69944cb7bd7'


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
        for imp in re.findall(r'^(?:public )?(?:meta )?import (?:all )?(\S+)\s*$',data,re.M):
            if imp in inventory:
                continue
            if not (imp.startswith('Mathlib.') or (name == 'Dec23Audit.lean' and imp.startswith('Lean.'))):
                raise SystemExit(f'Unexpected import in {name}: {imp}')
            imports.add(imp)
    print(f'{len(files)} Lean source files, {count} explicit theorems. Source scan passed.')
    print('SHA256 over ordered Lean paths and text', digest.hexdigest())
    print('External direct imports')
    print(*sorted(imports), sep='\n')


def read_source(expected, file, kind):
    if file:
        data = file.read_bytes()
    else:
        try:
            data = subprocess.check_output(['git', 'cat-file', 'blob', expected],
                                           cwd=ROOT, stderr=subprocess.PIPE)
        except (subprocess.CalledProcessError, FileNotFoundError):
            flag = '--source' if expected == CURRENT else '--previous-source'
            raise SystemExit(f'Missing {expected}. Supply the pinned TeX file with {flag}.')
    actual = hashlib.sha1(f'blob {len(data)}\0'.encode() + data).hexdigest()
    if actual != expected:
        raise SystemExit(f'Wrong {kind} TeX blob {actual}, expected {expected}')
    print(kind, 'TeX blob', actual)
    return data.decode('utf-8')


def statements(text, count):
    matches = re.findall(r'\\begin\{(theorem|claim)\}(.*?)\\end\{\1\}', text, re.S)
    blocks = {}
    for kind, body in matches:
        label = re.search(r'\\label\{([^}]+)\}', body)[1]
        if label in blocks:
            raise SystemExit(f'Duplicate label {label}')
        blocks[label] = (kind, body)
    kinds = [entry[0] for entry in blocks.values()]
    if kinds.count('theorem') != 5 or kinds.count('claim') != count:
        raise SystemExit('Incorrect theorem or claim count')
    print('Found 5 theorems and', count, 'claims')
    return blocks


def papers(source=None, previous=None, compare=False):
    current = read_source(CURRENT, source, 'Target')
    after = statements(current, 11)
    if not (compare or previous):
        return
    reference = read_source(PREVIOUS, previous, 'Comparison')
    before = statements(reference, 11)

    def split_appendix(text):
        main, marker, rest = text.partition(r'\appendix')
        body, start, bibliography = rest.partition(r'\begin{thebibliography}')
        if not marker or not start:
            raise SystemExit('Cannot isolate the appendix')
        return main, body, bibliography

    main, body, bibliography = split_appendix(current)
    ref_main, ref_body, ref_bibliography = split_appendix(reference)

    def normalize(text):
        text = re.sub(r'\\date\{[^{}]*\}', '', text)
        text = re.sub(r'https://github.com/kaarelh/AI-works/tree/[^{}]+/paulsen/linear-paulsen/lean39',
                      '', text)
        return (text.replace('calculations with significant help from AI.', 'calculations with help from AI.')
                .replace('shows that all five theorems hold over', 'shows that all theorems hold over'))

    if normalize(ref_main) != normalize(main) or bibliography != ref_bibliography or body == ref_body:
        raise SystemExit('Unexpected differences outside Appendix A.')
    print('Main text and bibliography match apart from the date, two wording edits and the Lean link.')
    for label, block in after.items():
        change = 'new' if label not in before else (
            'unchanged' if before[label] == block else 'edited')
        print(label, change)
    for label in sorted(before.keys() - after.keys()):
        print(label, 'no longer a separate environment')
    if before != after:
        raise SystemExit('The theorem or claim statements differ.')
    print('All theorem and claim environments match. See CORRESPONDENCE.md for the proof map.')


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
    parser.add_argument('--source', type=Path, help='Pinned December 30 TeX file outside Git')
    parser.add_argument('--compare', action='store_true', help='Compare the published source')
    parser.add_argument('--previous-source', type=Path, help='Pinned published TeX file outside Git')
    args = parser.parse_args()
    sources()
    if args.cache_root:
        packages(args.cache_root.resolve())
    print('Manuscript inputs')
    papers(args.source, args.previous_source, args.compare)
