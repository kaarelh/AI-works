"""Cross-check a complete serial log, its audit and the local source inventory."""
import argparse
from pathlib import Path
import re
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--source', type=Path, help='Pinned December 30 TeX file outside Git')
parser.add_argument('--compare', action='store_true', help='Also check the pinned manuscript comparison')
parser.add_argument('--previous-source', type=Path, help='Pinned published TeX file outside Git')
parser.add_argument('log', type=Path, nargs='?', default=HERE / 'serial-build.txt')
args = parser.parse_args()
text = args.log.read_text()


def require(ok, msg):
    if not ok:
        raise SystemExit(msg)


def run(script, *arguments):
    return subprocess.check_output([sys.executable, str(HERE / script), *arguments], text=True)


files = run('check_serial.py').splitlines()
compare = ['--compare'] if args.compare else []
if args.source:
    compare.extend(['--source', str(args.source)])
if args.previous_source:
    compare.extend(['--previous-source', str(args.previous_source)])
preflight = run('preflight.py', *compare)
record = (HERE / 'preflight.txt').read_text()
sources, paper = preflight.split('Manuscript inputs\n')
require(record.startswith(sources), 'Recorded preflight disagrees with local sources.')
require(paper in record.split('Manuscript inputs\n')[1],
        'Manuscript verification disagrees with the archive.')
require(re.findall(r'^Passed (\S+) in [\d.]+s$', text, re.M) == files,
        'Expected exactly one successful check of each module in dependency order.')
require(not re.search(r'warning:|error:|sorryAx|\badmit\b|\bsorry\b', text),
        'Inspect diagnostics.')
require(text.endswith('All modules and the axiom audit passed.\n'), 'Build incomplete.')
audit = text[text.rindex('Checking Dec23Audit.lean\n'):]
if args.log.resolve() == HERE / 'serial-build.txt':
    require(audit == (HERE / 'audit.txt').read_text(), 'Audit excerpt mismatch.')
code = (ROOT / 'Dec23Audit.lean').read_text()
names = re.findall(r'^#print axioms (\S+)$', code, re.M)
reports = re.findall(r"^'(\S+)' depends on axioms: \[([^\]]*)\]$", audit, re.M)
require(names == [name for name, _ in reports], 'Axiom report incomplete.')
allowed = {'propext', 'Classical.choice', 'Quot.sound'}
for name, axioms in reports:
    require(set(axioms.split(', ')) <= allowed, 'Unexpected axiom for ' + name)
entry = ['Paulsen.Dec23.' + field + '_theorem_' + suffix
         for field in ('real', 'complex')
         for suffix in ('1_1', '1_2', '1_3', '1_3_equal', '2_1', '3_1')]
entry.extend('Paulsen.Dec23.Printed.' + field + '_theorem_' + suffix
             for field in ('real', 'complex') for suffix in ('1_1', '1_2', '1_3_equal', '2_1'))
require(re.findall(r'^(Paulsen\.Dec23\.\S+) \{n d : ℕ\}', audit, re.M) == entry,
        'Expected all twenty elaborated statements.')
entry.extend(['Paulsen.Dec23.Printed.claim_2_3', 'Paulsen.Dec23.Printed.claim_2_4'])
require(re.findall(r'^#check (\S+)$', code, re.M) == entry,
        'Expected the twenty theorem signatures and both appendix claims.')
require(set(entry) <= set(names), 'Missing public axiom check.')

# Compare what Lean actually printed for both versions, ignoring line wrapping only.
def signatures(report):
    declarations = report.split("\n'Paulsen.Dec23.", 1)[0]
    matches = re.findall(
        r'^(Paulsen\.Dec23\.[\w.]+?)(?:\.\{[^}]*\})?\s+(\{.*?)(?=^Paulsen\.Dec23\.|\Z)',
        declarations, re.M | re.S)
    result = {name: ' '.join(body.split()) for name, body in matches}
    require(len(matches) == len(result), 'Duplicate type report.')
    return result


def compare_versions(types):
    for field in ('real', 'complex'):
        for suffix, old, new in (
            ('1_1', '37 * ε * ↑d', '39 * ε * ↑d'),
            ('1_2', 'gap a ⋯ + 5', 'gap a ⋯ + 7'),
            ('2_1', '2 * C + 3', '2 * C + 5'),
            ('1_3_equal', '(hd : 2 ≤ d)', '(hd : 0 < d)'),
        ):
            name = field + '_theorem_' + suffix
            earlier = types['Paulsen.Dec23.' + name]
            require(earlier.count(old) == 1, 'Unexpected reference type for ' + name)
            expected = earlier.replace(old, new)
            if suffix == '1_3_equal':
                expected = expected.replace('d.gcd n = 1 → min', 'd.gcd n = 1 → 2 ≤ d → min')
                expected += ' ∧ (d = 1 → ε ^ 2 / 6 ≤ Paulsen.Dec23.F U)'
            require(types['Paulsen.Dec23.Printed.' + name] == expected,
                    'Unexpected change in hypotheses or conclusion of ' + name)


types = signatures(audit)
require(list(types) == entry, 'Type extraction incomplete.')
compare_versions(types)
require(types == signatures((HERE / 'audit.txt').read_text()),
        'Elaborated statement differs from the reviewed record.')
deps = re.findall(r'^(\S+) uses \d+ local declarations\. All (\d+) required dependencies found\.$',
                  audit, re.M)
require([name for name, _ in deps] == entry and all(int(count) > 0 for _, count in deps),
        'Missing proof dependencies.')
total = re.search(r'^Checked (\d+) declarations, including (\d+) theorems, in (\d+) project modules\.$',
                  audit, re.M)
require(total and int(total[3]) == len(files) - 1, 'Module audit incomplete.')
print(f'{len(files)} of {len(files)} Lean files passed in order, including Dec23Audit.lean.')
print(total[0])
print(f'{len(reports)} named axiom reports, {len(entry)} signatures, '
      f'{sum(int(count) for _,count in deps)} required dependencies across all entry points.')
print('The real and complex statements and both appendix claims match the types recorded by Lean.')
print('No warnings, errors or placeholder proofs reported.')
