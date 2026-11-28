"""Citations of the assembled note against its list of references (final reading of the lead's sections).

Usage: python3 verification/code/final-section0_references.py <assembled note.md> <references.md>

1. Parses the list "## References" of the assembled note: first author's surname, all surnames, year.
2. Every entry: counts its citations in the body (the text before "## References"), as
   "Surname ... (year" or "Surname ... year" with the other authors or "et al." in between,
   and through the tags that the note uses for some entries ("Paper 1", "the researcher's notes", ...).
3. Every four-digit year 1900-2026 in the body that is not explained by a matched citation, a date
   or a number with a unit is printed with its context, for reading by hand.
4. Compares the entries of the short list with the headings of the fuller references.md.
"""
import re
import sys
from pathlib import Path

note = Path(sys.argv[1]).read_text()
refs_full = Path(sys.argv[2]).read_text()
body, reflist = note.split("\n## References\n", 1)

entries = []
for line in reflist.splitlines():
    if not line.startswith("* "):
        continue
    m = re.match(r"\* (.+?) \((\d{4}[ab]?)\)", line)
    if not m:
        print("UNPARSED ENTRY:", line[:80])
        continue
    authors, year = m.group(1), m.group(2)
    surnames = re.findall(r"(?:^|, | and )([^,]+?), (?:[A-ZÀ-ÞŠÚ][a-z]?\.)", authors)
    if not surnames:
        surnames = [authors.split(" (")[0].split(",")[0]]
    entries.append(dict(line=line, authors=authors, year=year, surnames=surnames))

TAGS = {  # entries the note cites by a tag rather than by name and year
    ("Hänni", "2026"): [r"the researcher's notes", r"his notes"],
    ("Hänni", "2026a"): [r"Paper 1"],
    ("Hänni", "2026b"): [r"Paper 2"],
    ("Claude", "2026"): [r"ultranatural/note\.md"],
    ("Landauer", "2026x"): [],
}

matched_spans = []
print("== entries and their citations in the body ==")
uncited = []
for e in entries:
    first = e["surnames"][0]
    yr = e["year"]
    key = (first, yr)
    n = 0
    if key in TAGS:
        for t in TAGS[key]:
            n += len(re.findall(t, body))
    else:
        # first surname, then up to 80 characters without a full stop or another year, then the year
        pat = re.escape(first) + r"(?:[^.()\d]|\(|et al\.|\d{4}, ){0,80}?\(?" + yr[:4] + r"(?![0-9])"
        for m in re.finditer(pat, body):
            # for entries that share first author and year, require the second surname nearby
            n += 1
            matched_spans.append(m.span())
    e["n"] = n
    if n == 0:
        uncited.append(e)
    print(f"{n:4d}  {first} {yr}  ({', '.join(e['surnames'])})")

# entries that share (first surname, year): check that the second surname disambiguates
print("\n== entries that share first author and year ==")
seen = {}
for e in entries:
    seen.setdefault((e["surnames"][0], e["year"]), []).append(e)
for k, es in seen.items():
    if len(es) > 1:
        for e in es:
            second = e["surnames"][1] if len(e["surnames"]) > 1 else "(none)"
            c = len(re.findall(re.escape(e["surnames"][0]) + r",? " + re.escape(second), body))
            print(f"  {k}: second author {second}: {c} citations naming both")

print("\n== entries with no citation in the body ==")
for e in uncited:
    print("  ", e["line"][:140])

print("\n== years in the body not inside a matched citation (read by hand) ==")
years = list(re.finditer(r"(?<![\d.·,])(19\d\d|20[0-2]\d)(?![\d,·])", body))
covered = lambda p: any(a <= p < b for a, b in matched_spans)
for m in years:
    p = m.start()
    if covered(p):
        continue
    ctx = body[max(0, p - 60):p + 12].replace("\n", " ")
    after = body[m.end():m.end() + 8]
    if re.match(r"\s*(hours|answers|questions|inputs|rounds|functions|runs|bits)", after):
        continue
    if re.search(r"(January|February|March|April|May|June|July|August|September|October|November|December)\s*$",
                 body[max(0, p - 12):p]):
        continue
    print("  ...", ctx)

print("\n== the short list against references.md ==")
full_heads = refs_full
for e in entries:
    first = e["surnames"][0]
    if first not in full_heads or e["year"][:4] not in full_heads:
        print("  not found in references.md:", first, e["year"])
full_items = [(a.split()[0], y) for a, y in re.findall(r"^\*\*([^,*]+?),[^\n]*?\((\d{4}[ab]?)\)", refs_full, re.M)]
short_keys = {(e["surnames"][0].split()[0], e["year"]) for e in entries}
for s, y in sorted(set(full_items)):
    if (s, y) not in short_keys and not any(k[0].startswith(s) and k[1] == y for k in short_keys):
        print("  in references.md but not in the short list:", s, y)
print(f"\n{len(entries)} entries, {len(uncited)} without a citation in the body")
