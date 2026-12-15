#!/usr/bin/env python3
"""Index theorem environments in the catalogued manuscripts.

Run without arguments to check the saved TSV. --write regenerates it.
This is an index and change detector. No text match certifies a Lean proof.
"""
import argparse
import csv
import hashlib
import io
import json
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEST = Path(__file__).with_name("paper-statements.tsv")
INCLUDE = re.compile(r"\\(?:input|include)\s*\{([^}]+)\}|\\end\{document\}")
ENV = re.compile(r"\\begin\{(theorem|inputlemma|lemma|proposition|claim|corollary)\*?\}"
                 r"(.*?)\\end\{\1\*?\}", re.S)
# The collection uses literal local TeX inputs. Keep positions in the
# expanded text mapped to the original files, including nested inputs.
def expand(entry, folder, stack, files):
    if entry in stack or not entry.is_relative_to(folder):
        raise ValueError(f"Invalid input at {entry}")
    files.add(entry)
    for lineno, line in enumerate(entry.read_text().splitlines(), 1):
        line = re.sub(r"(?<!\\)%.*", "", line)
        start = 0
        for match in INCLUDE.finditer(line):
            yield entry, lineno, line[start:match.start()]
            name = match[1]
            if name is None:
                return
            include = Path(name)
            if not include.suffix:
                include = include.with_suffix(".tex")
            target = next((base / include).resolve()
                          for base in (entry.parent, folder / "source", folder)
                          if (base / include).is_file())
            yield from expand(target, folder, stack + (entry,), files)
            start = match.end()
        yield entry, lineno, line[start:]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    options = parser.parse_args()
    catalog = json.loads((ROOT / "catalog.json").read_text())
    report = io.StringIO()
    rows = csv.writer(report, delimiter="\t", lineterminator="\n")
    rows.writerow(("paper", "ordinal", "kind", "source", "line", "label",
                   "heading", "normalized_tex_sha256"))
    files, counts, empty = set(), Counter(), []
    for paper in catalog:
        folder = ROOT / paper["path"]
        entry = folder / paper["source_entry"]
        lines = list(expand(entry, folder, (), files))
        text = "\n".join(line for _, _, line in lines)
        found = list(ENV.finditer(text))
        markers = re.findall(r"\\(?:begin|end)\{(?:theorem|inputlemma|lemma|proposition|claim|corollary)\*?\}", text)
        if len(found) * 2 != len(markers):
            raise ValueError(f"Check nested or unpaired environments in {entry}")
        if not found:
            empty.append(paper["slug"])
        for ordinal, m in enumerate(found, 1):
            src, num, _ = lines[text.count("\n", 0, m.start())]
            body = " ".join(m[2].split())
            label = re.search(r"\\label\{([^}]+)\}", body)
            title = re.match(r"\[((?:[^\[\]]|\[[^\[\]]*\])*)\]", body)
            digest = hashlib.sha256(" ".join(m[0].split()).encode()).hexdigest()
            counts[m[1]] += 1
            rows.writerow((paper["slug"], ordinal, m[1], src.relative_to(ROOT), num,
                           label[1] if label else "", title[1] if title else "", digest))
    if options.write:
        DEST.write_text(report.getvalue())
    elif report.getvalue() != DEST.read_text():
        raise SystemExit("The manuscript inventory changed. Review and regenerate with --write.")
    print(f"{len(catalog)} papers, {len(files)} files, {sum(counts.values())} statements")
    print(dict(counts))
    print("Papers without an indexed environment:", ", ".join(empty) or "none")


if __name__ == "__main__":
    main()
