"""Check the single-rate manuscripts in a checkout of AI-works."""
import argparse
from difflib import unified_diff
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys

BASE = Path(__file__).resolve().parents[1]
NNBAYES = BASE.parents[1] / 'neural-network-generalization'
sys.path.insert(0, str(NNBAYES))
from verify_collection import markdown_links, rebuild


def check_output(cwd, command, record):
    env = dict(os.environ, OPENBLAS_NUM_THREADS='1', OMP_NUM_THREADS='1',
               PYTHONDONTWRITEBYTECODE='1')
    env.pop("PYTHONOPTIMIZE", None)
    program = 'bash' if command.endswith('.sh') else sys.executable
    output = subprocess.check_output([program,command], cwd=cwd, env=env, text=True)
    expected = (cwd / record).read_text()
    if output != expected:
        diff = unified_diff(expected.splitlines(),output.splitlines(),lineterm='')
        raise ValueError(f"{cwd.name}/{record} changed\n" + '\n'.join(diff))


def check(args):
    info = json.loads((BASE/'verification/builds.json').read_text())
    folders = {p.parent.name for p in BASE.glob('*/paper.pdf')}
    if len(info) != len(folders) or folders != {r['slug'] for r in info}:
        raise ValueError('Paper inventory has changed.')
    docs = [BASE/'README.md', BASE/'verification/README.md', BASE.parent/'README.md']
    guide = docs[0].read_text()
    for r in info:
        name = r['slug']
        location = BASE/name
        print('Checking',name,flush=True)
        docs.append(location/'README.md')
        if '('+name+'/' not in guide:
            raise ValueError(f'Missing from guide: {name}')
        if hashlib.sha256((location/'paper.pdf').read_bytes()).hexdigest() != r['sha256']:
            raise ValueError(f'PDF digest changed for {name}')
        if args.examples:
            if name == 'unit-linear':
                check_output(location,'verification/verify.sh','verification/bounds.txt')
            else:
                for script in sorted((location/'verification').glob('*.py')):
                    out = script.with_suffix('.txt').name
                    if name == 'learned-vote' and script.name == 'certify.py':
                        out = 'certified.txt'
                    check_output(location,'verification/'+script.name,'verification/'+out)
        if args.rebuild:
            result = rebuild(dict(slug=name,path=str(location)))
            if (not result.get('build_passed') or not result.get('pdf_text_matches')
                    or result.get('latex_warnings') or result.get('unresolved_references')):
                raise ValueError(result)
    links = 0
    for doc in docs:
        for url in markdown_links(doc.read_text()):
            if url.startswith(('http:','https:','#')):
                continue
            if not (doc.parent/url.split('#')[0]).exists():
                raise ValueError(f'Broken link from {doc}: {url}')
            links += 1
    print(f"Checked {len(info)} PDFs, {len(docs)} documents and {links} local links.")


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--examples',action='store_true',help="compare the finite examples to recorded output")
    p.add_argument('--rebuild',action='store_true',help="build in isolation and compare extracted PDF text")
    check(p.parse_args())
