#!/usr/bin/env python3
"""Check the paper inventory, links, and optionally isolated LaTeX builds."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parent


def text_of_pdf(path):
    raw = subprocess.check_output(['pdftotext', str(path), '-'], text=True)
    return re.sub(r'\s+', ' ', raw).strip()


def rebuild(paper):
    leaf = ROOT / paper['path']
    with tempfile.TemporaryDirectory(prefix='neural-paper-build-') as temp:
        out = Path(temp)
        shutil.copytree(leaf / 'source', out / 'source')
        shutil.copyfile(leaf / 'build.sh', out / 'build.sh')
        # Several package scripts write fresh build logs here. Recreate the
        # directory without copying any prior review or build evidence.
        (out / 'verification').mkdir()
        # The tanh publication also regenerates its rational certificate.
        # Supply the source program only, never its cached output.
        for script in (leaf / 'verification').glob('*.py'):
            shutil.copyfile(script, out / 'verification' / script.name)
        proc = subprocess.run(['bash', 'build.sh'], cwd=out, capture_output=True, text=True, errors='replace')
        result = {'paper': paper['slug'], 'build_passed': proc.returncode == 0}
        if proc.returncode:
            result['error'] = proc.stdout[-2500:] + proc.stderr[-1000:]
            return result
        pdf_name = paper.get('pdf_file', 'paper.pdf')
        result['pdf_text_matches'] = text_of_pdf(leaf / pdf_name) == text_of_pdf(out / pdf_name)
        # Read final TeX logs, not captured first-pass console transcripts.
        logs = [p for p in out.rglob('*.log')
                if not re.fullmatch(r'(?:pass|build|pdflatex)[-_]?\d+\.log', p.name)]
        log = '\n'.join(p.read_text(errors='replace') for p in logs)
        result['unresolved_references'] = bool(re.search(r'There were undefined references|Reference .* undefined|Citation .* undefined', log))
        result['latex_warnings'] = re.findall(r'^LaTeX Warning:.*', log, re.M)
        return result


def markdown_links(text):
    """Find inline link destinations outside fenced/indented code and code spans."""
    prose = []
    fence = None
    for line in text.splitlines():
        marker = re.match(r'^ {0,3}(`{3,}|~{3,})', line)
        if marker:
            token = marker.group(1)
            if fence is None:
                fence = token
            elif token[0] == fence[0] and len(token) >= len(fence):
                fence = None
            continue
        if fence is not None or line.startswith(('    ', '\t')):
            continue
        prose.append(re.sub(r'(`+).*?\1', '', line))
    return re.findall(r'\]\(([^)]+)\)', '\n'.join(prose))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--rebuild', action='store_true', help='Run each paper build script in a temporary directory.')
    parser.add_argument('--jobs', type=int, default=4)
    args = parser.parse_args()
    catalog = json.loads((ROOT / 'catalog.json').read_text())
    failures = []
    for paper in catalog:
        leaf = ROOT / paper['path']
        pdf = leaf / paper.get('pdf_file', 'paper.pdf')
        if not pdf.is_file() or hashlib.sha256(pdf.read_bytes()).hexdigest() != paper['pdf_sha256']:
            failures.append(f"PDF checksum mismatch: {paper['slug']}")
        for rel in ('README.md', 'build.sh', paper['source_entry']):
            if not (leaf / rel).is_file():
                failures.append(f'Missing file: {leaf / rel}')
    for readme in ROOT.rglob('*.md'):
        # Downloaded Lean dependencies are not part of the published collection.
        if '.lake' in readme.relative_to(ROOT).parts:
            continue
        for link in markdown_links(readme.read_text()):
            parsed = urlsplit(link.strip('<>'))
            if parsed.scheme or not parsed.path:
                continue
            target = (readme.parent / unquote(parsed.path)).resolve()
            if not target.exists():
                failures.append(f'Broken local link in {readme.relative_to(ROOT)}: {link}')
    builds = []
    if args.rebuild:
        with ThreadPoolExecutor(max_workers=args.jobs) as executor:
            for result in executor.map(rebuild, catalog):
                builds.append(result)
                print(json.dumps(result), flush=True)
                if not result['build_passed'] or not result.get('pdf_text_matches') or result.get('unresolved_references'):
                    failures.append(f"Build failure: {result['paper']}")
    report = {'papers': len(catalog), 'failures': failures, 'builds': builds}
    print(json.dumps(report, indent=2))
    raise SystemExit(bool(failures))


if __name__ == '__main__':
    main()
