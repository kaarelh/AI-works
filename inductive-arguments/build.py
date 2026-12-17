"""Typeset the self-contained sources and bind the papers and short notes."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from subprocess import run
import sys

ROOT = Path(__file__).resolve().parent
BOOKS = {"focus": "main", "release": "all", "notes": None}


def typeset(source):
    target = source.parents[1] / "build"
    target.mkdir(exist_ok=True)
    for _ in range(2):
        proc = run(["pdflatex", "-no-shell-escape", "-interaction=nonstopmode",
                    "-halt-on-error", "-output-directory", str(target), source.name],
                   cwd=source.parent, capture_output=True)
        if proc.returncode:
            raise RuntimeError(f"{source.name} failed\n" +
                               proc.stdout.decode(errors="replace")[-1800:])
    log = (target / source.with_suffix(".log").name).read_text(errors="replace")
    warnings = [s for s in log.splitlines() if "Overfull" in s or "Warning:" in s]
    return source.name + ("  " + " ".join(warnings) if warnings else "  OK")


if __name__ == "__main__":
    books = sys.argv[1:] or list(BOOKS)
    if any(name not in BOOKS for name in books):
        sys.exit("python build.py [focus] [release] [notes]")
    for name in books:
        volume = ROOT / name
        with ThreadPoolExecutor(max_workers=3) as pool:
            sources = sorted(p for p in (volume / "source").glob("*.tex") if p.name != "setup.tex")
            for status in pool.map(typeset, sources):
                print(status, flush=True)
        args = [BOOKS[name]] if BOOKS[name] else []
        run([sys.executable, str(volume / "bind.py"), *args, str(ROOT / "build")], check=True)
