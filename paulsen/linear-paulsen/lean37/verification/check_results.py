"""Cross-check a complete serial log, its audit and the local source inventory."""
import argparse
from pathlib import Path
import re
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('log', type=Path, nargs='?', default=HERE / 'serial-build.txt')
args = parser.parse_args()
text = args.log.read_text()


def require(ok, msg):
    if not ok:
        raise SystemExit(msg)


def run(script):
    return subprocess.check_output([sys.executable, str(HERE / script)], text=True)


files = run('check_serial.py').splitlines()
preflight = run('preflight.py')
require((HERE / 'preflight.txt').read_text().startswith(preflight),
        'Recorded preflight disagrees with local files.')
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
require(re.findall(r'^(Paulsen\.Dec23\.\S+) \{n d : ℕ\}', audit, re.M) == entry,
        'Expected all twelve elaborated statements.')
require(set(entry) <= set(names), 'Missing public axiom check.')
deps = re.findall(r'^(\S+) uses \d+ local declarations\. All (\d+) required dependencies found\.$',
                  audit, re.M)
require([name for name, count in deps if int(count) > 0] == entry,
        'Missing proof dependencies.')
total = re.search(r'^Checked (\d+) declarations, including (\d+) theorems, in (\d+) project modules\.$',
                  audit, re.M)
require(total and int(total[3]) == len(files) - 1, 'Module audit incomplete.')
print(f'{len(files)} of {len(files)} Lean files passed in order, including Dec23Audit.lean.')
print(total[0])
print(f'{len(reports)} named axiom reports, {len(entry)} signatures, '
      f'{sum(int(count) for _,count in deps)} required dependencies across all entry points.')
print('No warnings, errors or placeholder proofs reported.')
