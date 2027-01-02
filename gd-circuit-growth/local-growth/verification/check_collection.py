"""Check the local-growth manuscripts in a checkout of AI-works."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from difflib import unified_diff
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from urllib.parse import unquote, urlsplit

BASE = Path(__file__).resolve().parents[1]
NNBAYES = BASE.parents[1] / "neural-network-generalization"
sys.path.insert(0, str(NNBAYES))
from verify_collection import markdown_links, rebuild


def check_output(cwd):
    env = dict(os.environ, OPENBLAS_NUM_THREADS="1", OMP_NUM_THREADS="1",
               PYTHONDONTWRITEBYTECODE="1")
    env.pop("PYTHONOPTIMIZE", None)
    script = {"monotonicity": "certify", "return-barrier": "certificate"}.get(cwd.name, "check")
    command = "verification/" + script + ".py"
    record = "verification/" + script + ".txt"
    invocation = (["bash", "verification/check.sh"] if cwd.name == "noise-feature"
                  else [sys.executable, command])
    got = subprocess.check_output(invocation, cwd=cwd, text=True, env=env)
    expected = (cwd / record).read_text()
    if got != expected:
        diff = unified_diff(expected.splitlines(), got.splitlines(), lineterm="")
        raise ValueError(f"{cwd.name}/{record} changed\n" + "\n".join(diff))


def check_paper(r, args):
    name = r["slug"]
    location = BASE / name
    pdf = location / "paper.pdf"
    print("Checking", name, flush=True)
    if hashlib.sha256(pdf.read_bytes()).hexdigest() != r["sha256"]:
        raise ValueError(f"PDF digest changed for {name}")
    for fn in ["README.md", "build.sh", "source/paper.tex"]:
        if not (location / fn).is_file():
            raise ValueError(f"{name}/{fn} is missing")
    for src in (location / "source").glob("*.tex"):
        for href in re.findall(r"\\href\{([^}]+)\}", src.read_text()):
            url = urlsplit(href)
            if not url.scheme and not (location / unquote(url.path)).exists():
                raise ValueError(f"Broken PDF link from {src}: {href}")
    if args.examples:
        check_output(location)
    if args.rebuild:
        result = rebuild(dict(slug=name, path=str(location)))
        if (not result.get("build_passed") or not result.get("pdf_text_matches")
                or result.get("latex_warnings") or result.get("unresolved_references")):
            raise ValueError(result)
    print("Passed", name, flush=True)


def check(args):
    info = json.loads((BASE / "verification/builds.json").read_text())
    folders = {p.parent.name for p in BASE.glob("*/paper.pdf")}
    if len(info) != len(folders) or folders != {r["slug"] for r in info}:
        raise ValueError("Paper inventory has changed.")
    docs = [*BASE.rglob("*.md"), BASE.parent / "README.md",
            BASE.parent / "wide-fanin/README.md"]
    guide = (BASE / "README.md").read_text()
    for name in sorted(folders):
        if "(" + name + "/" not in guide:
            raise ValueError(f"Missing from guide: {name}")
    links = 0
    for doc in docs:
        for url in markdown_links(doc.read_text()):
            parsed = urlsplit(url.strip("<>"))
            if parsed.scheme or not parsed.path:
                continue
            if not (doc.parent / unquote(parsed.path)).exists():
                raise ValueError(f"Broken link from {doc}: {url}")
            links += 1
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        list(pool.map(lambda r: check_paper(r, args), info))
    print(f"Checked {len(info)} PDFs, {len(docs)} documents and {links} local links.")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--examples", action="store_true", help="reproduce the finite calculations")
    p.add_argument("--rebuild", action="store_true", help="build in isolation and compare PDF text")
    p.add_argument("--jobs", type=int, default=3, help="number of parallel workers")
    check(p.parse_args())
