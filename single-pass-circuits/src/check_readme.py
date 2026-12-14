"""List the decimal numbers of the README and of PART4.md that do not occur in the output of report_tables.py.

A typo check: it does not test that a number is cited for the right quantity.  Numbers that are sums, ranges
or rounded differences computed in the text are expected to be listed; each is accounted for in ALLOWED with
the place it comes from.

    python src/check_readme.py
"""
import io, os, re, sys, contextlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import report_tables

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
FILES = ("README.md", "PART4.md")      # the report, and the sections of its Part 4
NUM = re.compile(r"(?<![\w.])[+\-−]?\d+\.\d+(?![\w]|\.\d)")

# numbers the text derives from table entries (differences, rounded ranges) or quotes from logs
ALLOWED = {
    "0.5": "the chance level named in 'that, not 0.5, is the floor' (Task and scoring)",
    "3.7": "rounded range of the real shifts 3.67, 3.68, 3.77, 3.89 in the table by cell (one-gate edits)",
}


def norm(tok):
    tok = tok.replace("−", "-").lstrip("+")
    neg = tok.startswith("-")
    v = tok.lstrip("-")
    return ("-" if neg else "") + v


def variants(tok):
    """The same value written with fewer trailing digits or without its sign (tables print +0.52 for 0.52)."""
    t = norm(tok)
    out = {t, t.lstrip("-")}
    return out


def main():
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        for t in report_tables.TABLES:
            t()
    tables = buf.getvalue()
    have = set()
    for m in NUM.finditer(tables):
        t = norm(m.group())
        have.add(t); have.add(t.lstrip("-"))
        # a table entry 0.952 supports 0.95 in the text only if rounding gives it
        v = t.lstrip("-")
        if len(v.split(".")[1]) > 2:
            have.add(f"{float(v):.2f}")
    bad = 0
    for name in FILES:
        text = open(os.path.join(ROOT, name)).read()
        missing = {}
        n = 0
        for ln, line in enumerate(text.split("\n"), 1):
            for m in NUM.finditer(line):
                n += 1
                tok = m.group()
                if not (variants(tok) & have) and norm(tok) not in ALLOWED:
                    missing.setdefault(norm(tok), []).append(ln)
        print(f"{n} decimal numbers in {name}; {len(missing)} distinct values not found in the table output")
        for k, v in sorted(missing.items(), key=lambda kv: kv[1][0]):
            print(f"  {k:>8s}  line(s) {v}")
        bad += len(missing)
    print(f"{len(ALLOWED)} values are accepted without a table entry:")
    for k, v in ALLOWED.items():
        print(f"  {k:>8s}  {v}")
    return bad


if __name__ == "__main__":
    sys.exit(1 if main() else 0)
