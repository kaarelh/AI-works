"""Consistency checks of the note as assembled from research/sections/ (final round).

Usage (from the project folder):
    python3 verification/code/final-consistency_checks.py [path/to/note.md]

Without an argument the script copies research/sections and research/orchestration into a
temporary directory, runs assemble.py there and checks the note that it writes; the project's
note.md is not touched.  The output is meant to be read: most checks print lists that a reader
has to go through (verification/final-consistency.md says what was found in them).

Checks:
  1. every "Section x.y" of the text exists (pointers into other files are listed separately);
  2. every label is stated exactly once, with a status in its head, and every citation
     LABEL(part) names a part that the statement has;
  3. every pointer "Theorem/Proposition/... N.M" into proofs/ resolves to a statement head of the
     file meant; the head is printed for reading;
  4. conventions of research/orchestration/apply-notes.md, Section 3 (letters, terms, labels);
  5. numbers that the text derives from other numbers are recomputed;
  6. first use against definition for the defined terms;
  7. (contradictions: by reading only.)
"""
import math
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

PROJ = pathlib.Path(__file__).resolve().parents[2]


def assembled_note():
    if len(sys.argv) > 1:
        return pathlib.Path(sys.argv[1]).read_text()
    tmp = pathlib.Path(tempfile.mkdtemp())
    (tmp / "research").mkdir()
    shutil.copytree(PROJ / "research" / "sections", tmp / "research" / "sections")
    shutil.copytree(PROJ / "research" / "orchestration", tmp / "research" / "orchestration",
                    ignore=shutil.ignore_patterns("__pycache__"))
    subprocess.run([sys.executable, "research/orchestration/assemble.py"], cwd=tmp, check=True,
                   stdout=subprocess.DEVNULL)
    text = (tmp / "note.md").read_text()
    shutil.rmtree(tmp)
    return text


NOTE = assembled_note()
LINES = NOTE.split("\n")
same = NOTE == (PROJ / "note.md").read_text()
print(f"assembled note: {len(LINES)} lines, {len(NOTE)} characters; identical to the project's note.md: {same}")

# ---------------------------------------------------------------- structure -------------------
heads = []  # (line index, level, number, title)
for i, l in enumerate(LINES):
    m = re.match(r"^(#{2,3}) (\d+(?:\.\d+)?)\.? (.*)", l)
    if m:
        heads.append((i, len(m.group(1)), m.group(2), m.group(3)))
SECTIONS = {h[2]: h for h in heads}
TOP = {h[2] for h in heads if h[1] == 2}


def section_of(i):
    """Innermost numbered (sub)section containing line i."""
    cur = "title"
    for (j, lev, num, _) in heads:
        if j <= i:
            cur = num
    return cur


def top_of(i):
    s = section_of(i)
    return s.split(".")[0]


ref_start = next(i for i, l in enumerate(LINES) if l.startswith("## References"))

print("\n=== 1. Citations of sections ===")
other_doc = re.compile(r"(proofs/|notes\.md|ultranatural|`[^`]+`, Section|Section \d+(\.\d+)? there|"
                       r"Section \d+(\.\d+)? of `|his Section|Zhang 2006, Section|its Section)")
sec_pat = re.compile(r"Sections? (\d+(?:\.\d+)?)((?:(?:, | and | to | or )\d+(?:\.\d+)?)*)")
bad, outside = [], []
count = 0
for i, l in enumerate(LINES[:ref_start]):
    for m in sec_pat.finditer(l):
        nums = [m.group(1)] + re.findall(r"\d+(?:\.\d+)?", m.group(2))
        ctx = l[max(0, m.start() - 70): m.end() + 40]
        tail = l[m.end(): m.end() + 12]
        pre = l[max(0, m.start() - 45): m.start()]
        if other_doc.search(pre + m.group(0) + tail) or tail.startswith(" there") or "`" in pre[-3:]:
            outside.append((i + 1, m.group(0), ctx))
            continue
        for n in nums:
            count += 1
            if n not in SECTIONS:
                bad.append((i + 1, n, ctx))
print(f"{count} citations of sections of the note; {len(bad)} name a section that does not exist")
for b in bad:
    print("  MISSING", b)
print(f"{len(outside)} citations of sections of other files (checked by hand):")
for o in outside:
    print(f"  line {o[0]}: {o[1]!r} ... {o[2]!r}")

# ---------------------------------------------------------------- labels ----------------------
print("\n=== 2. Labels ===")
LABELS = (["R1", "R2", "R3", "R3a", "R4", "R5", "R6", "R7", "L4", "V1"]
          + ["N1", "N2", "N2a", "N2b", "N2c", "N2d", "N3", "N4", "N5", "N6", "N7", "N8"]
          + [f"S{i}" for i in range(1, 6)] + [f"Ab{i}" for i in range(1, 7)]
          + [f"Pr{i}" for i in range(1, 8)] + ["H1", "H2", "I1", "E1", "E2"])
head_pat = re.compile(r"\*\*(?:(Theorem|Lemma|Proposition|Corollary) )?(" + "|".join(sorted(LABELS, key=len, reverse=True))
                      + r")(\(([a-z])\))?\b([^*]*)\*\*")
stated = {}
for i, l in enumerate(LINES[:ref_start]):
    for m in head_pat.finditer(l):
        if m.start() != 0:
            continue
        lab = m.group(2)
        stated.setdefault(lab, []).append((i, m.group(0), l[: 400]))
for lab in LABELS:
    s = stated.get(lab, [])
    n = len(s)
    if lab == "Pr2":
        ok = n == 3
    else:
        ok = n == 1
    status = ""
    if s:
        first = s[0][2][:300]
        for word in ("proved here", "standard", "open"):
            if word in first:
                status += word + "; "
    print(f"  {lab:4s} stated {n}x {'ok' if ok else 'CHECK'}  line {[x[0] + 1 for x in s]}  status in head: {status or 'NONE'}")


def block_of(lab):
    """Text of the statement block: from its head to the next statement head or heading."""
    out = []
    for (i, _, _) in stated.get(lab, []):
        j = i + 1
        txt = [LINES[i]]
        while j < len(LINES) and not head_pat.match(LINES[j]) and not LINES[j].startswith("#") \
                and not LINES[j].startswith("*Proof.") and not LINES[j].startswith("*Idea.") \
                and not LINES[j].startswith("*What it does not say"):
            txt.append(LINES[j])
            j += 1
        out.append("\n".join(txt))
    return "\n".join(out)


parts = {}
for lab in LABELS:
    b = block_of(lab)
    ps = set(re.findall(r"(?:^|\n|\. |: |; )\(([a-e]|i{1,3}|iv|v)\)", b))
    if lab == "Pr2":
        ps = {"a", "b", "c"}
    parts[lab] = ps
cite_pat = re.compile(r"\b(" + "|".join(sorted(LABELS, key=len, reverse=True)) + r")\(([a-e]|i{1,3}|iv|v)\)")
bad_parts = []
ncites = 0
for i, l in enumerate(LINES[:ref_start]):
    for m in cite_pat.finditer(l):
        ncites += 1
        if m.group(2) not in parts[m.group(1)]:
            bad_parts.append((i + 1, m.group(0), l[max(0, m.start() - 60): m.end() + 30]))
print(f"parts found: { {k: sorted(v) for k, v in parts.items() if v} }")
print(f"{ncites} citations LABEL(part); {len(bad_parts)} name a part that was not found in the statement:")
for b in bad_parts:
    print("  ", b)
# labels cited that are not in the list (typos such as R8, Ab7, N9)
cited = set(re.findall(r"\b((?:R|N|S|Ab|Pr|H|I|E|L|V)\d+[a-d]?)\b", "\n".join(LINES[:ref_start])))
unknown = sorted(c for c in cited if c not in LABELS and not re.match(r"^(A|C)\d$", c))
print("label-like tokens that are not labels:", unknown)
for u in unknown:
    for i, l in enumerate(LINES[:ref_start]):
        for m in re.finditer(r"\b" + u + r"\b", l):
            print(f"   {u} line {i + 1}: {l[max(0, m.start() - 50): m.end() + 30]!r}")
# citations of a label before its statement (forward references are allowed; listed for reading)
first_stmt = {lab: s[0][0] for lab, s in stated.items()}
fwd = {}
for i, l in enumerate(LINES[:ref_start]):
    if section_of(i) in ("title", "0"):
        continue
    for lab in LABELS:
        if lab in first_stmt and i < first_stmt[lab] and re.search(r"\b" + lab + r"\b", l):
            seg = l[max(0, l.find(lab) - 40): l.find(lab) + 40]
            has_ptr = bool(re.search(r"Section \d", l[max(0, l.find(lab) - 60): l.find(lab) + 60]))
            fwd.setdefault(lab, []).append((i + 1, has_ptr, seg))
print("forward citations of labels (outside Section 0), with whether a Section pointer is within 60 characters:")
for lab, v in fwd.items():
    nop = [x for x in v if not x[1]]
    print(f"  {lab}: {len(v)} forward, {len(nop)} without a nearby Section pointer: {[x[0] for x in nop]}")

# ---------------------------------------------------------------- pointers into proofs/ -------
print("\n=== 3. Pointers into proofs/ ===")
PROOFS = {p.stem: p.read_text() for p in (PROJ / "proofs").glob("*.md")}
STMT = {}
for f, t in PROOFS.items():
    d = {}
    for m in re.finditer(r"(?m)^\*\*(Theorem|Proposition|Lemma|Corollary|Remark|Example|Definition)s? "
                         r"(\d+\.\d+[a-z]?′?)([^\n]{0,200})", t):
        d.setdefault((m.group(1), m.group(2)), m.group(0)[:230])
    for m in re.finditer(r"(?m)^#+ (\d+(?:\.\d+)?)\.? ([^\n]*)", t):
        d.setdefault(("Section", m.group(1)), m.group(0)[:150])
    STMT[f] = d
default_file = {}
for (i, lev, num, title) in heads:
    pass


def default_for(sec):
    top = sec.split(".")[0]
    if sec in ("3.7",) or top in ("9", "10"):
        return "assumptions"
    if top in ("2", "3"):
        return "rehearsal-core"
    if top == "4":
        return "lower-bounds"
    if top == "5":
        return "one-mind"
    if top in ("6", "7"):
        return "shift-abstain"
    if sec in ("8", "8.1", "8.2", "8.3", "8.6", "8.7"):
        return "property-batch"
    if sec in ("8.4", "8.5"):
        return "property-online"
    return None


kinds = "Theorem|Proposition|Lemma|Corollary|Remark|Example"
ptr_pat = re.compile(r"\b(" + kinds + r")s? (\d+\.\d+[a-z]?′?)((?:\([a-z0-9]+\))?(?:(?:, | and )(?:(?:" + kinds
                     + r") )?\d+\.\d+[a-z]?′?(?:\([a-z0-9]+\))?)*)")
external_hint = re.compile(r"(^of Paper|\b(19|20)\d\d\b[^.;]{0,25}$|Paper [12][^.;]{0,30}$|\bits $|\bhis $|\btheir $|"
                           r"of arXiv|Zhang[^.;]{0,20}$|Lemma A\.|Lemma D\.|Proposition G\.)")
resolved, unresolved, external = [], [], []
for i, l in enumerate(LINES[:ref_start]):
    sec = section_of(i)
    last_file = None
    for m in ptr_pat.finditer(l):
        pre = l[max(0, m.start() - 70): m.start()]
        post = l[m.end(): m.end() + 30]
        files = list(re.finditer(r"proofs/([a-z-]+)\.md", l[: m.start()]))
        # explicit file in the same parenthesis or just before
        f = None
        if files and m.start() - files[-1].end() < 40:
            f = files[-1].group(1)
        elif post.startswith(" there") or post.startswith(" of `proofs/"):
            if post.startswith(" of `proofs/"):
                f = re.match(r" of `proofs/([a-z-]+)\.md", post).group(1)
            else:
                f = files[-1].group(1) if files else None
                if f is None:
                    # "there" refers to a file named earlier in the paragraph or the subsection
                    for k in range(i, max(0, i - 40), -1):
                        ff = re.findall(r"proofs/([a-z-]+)\.md", LINES[k])
                        if ff:
                            f = ff[-1]
                            break
        if f is None and (external_hint.search(pre) or re.match(r"(\([a-z]\))? of (Paper|Foster|arXiv)", post)):
            external.append((i + 1, m.group(0), pre[-45:] + "|" + m.group(0)))
            continue
        if f is None:
            f = default_for(sec)
        items = [(m.group(1), m.group(2))]
        kind = m.group(1)
        for mm in re.finditer(r"(?:(" + kinds + r")s? )?(\d+\.\d+[a-z]?′?)", m.group(3)):
            if mm.group(1):
                kind = mm.group(1)
            items.append((kind, mm.group(2)))
        for (k, n) in items:
            key = (k, n)
            if f in STMT and key in STMT[f]:
                resolved.append((i + 1, sec, f, k, n, STMT[f][key]))
            else:
                unresolved.append((i + 1, sec, f, k, n, l[max(0, m.start() - 60): m.end() + 20]))
print(f"{len(resolved)} pointers resolved; {len(unresolved)} not resolved; {len(external)} taken as pointers into other works")
for u in unresolved:
    print("  UNRESOLVED", u)
print("pointers taken as external (read by hand):")
for e in external:
    print("   ", e)
print("resolved pointers with the head of the statement (read by hand):")
for r in resolved:
    print(f"  line {r[0]} [{r[1]}] {r[2]}: {r[3]} {r[4]} -> {r[5][:170]!r}")

# ---------------------------------------------------------------- conventions -----------------
print("\n=== 4. Conventions of apply-notes.md, Section 3 ===")
body = "\n".join(LINES[:ref_start])


def grep(pat, flags=0, text=body):
    out = []
    for i, l in enumerate(text.split("\n")):
        for m in re.finditer(pat, l, flags):
            out.append((i + 1, section_of(i), l[max(0, m.start() - 50): m.end() + 40]))
    return out


checks = {
    "Theorem A / Theorem B": r"Theorem [AB]\b",
    "rho for the V1 rates": r"ρ̂|ρ_P|\bs_P\b",
    "h_j as Hellinger": r"\bh_j\b",
    "delta as separation near I1": r"δ-(separated|isolated)",
    "eta / beta in 8.4-8.5": r"[ηβ]",
    "K(nu)": r"K\(ν\)",
    "Q as a region in R7 / N1": r"\bQ\b",
    "Qu": r"\bQu\b",
    "sigma or a in Ab4": r"σ",
    "Gamma": r"Γ",
    "the run that counts": r"run that counts",
    "ladder": r"\bladder\b",
    "needle": r"needle",
    "kernel": r"kernel",
    "Not said / What S1 does not say": r"Not said|What (?!it )\w+ does not say",
    "Sketch / Proof idea": r"\*Sketch|\*Proof idea|\*Proof sketch|\*Idea of",
    "10^9": r"10⁹",
    "Rule NH / Protocol AB": r"Rule NH|Protocol AB",
    "not independently checked / not read in the source": r"not independently checked|not read in the source",
}
for name, pat in checks.items():
    hits = grep(pat)
    if name == "eta / beta in 8.4-8.5":
        hits = [h for h in hits if h[1] in ("8.4", "8.5")]
    if name == "Q as a region in R7 / N1":
        hits = [h for h in hits if h[1] in ("3.3", "4.1")]
    if name == "sigma or a in Ab4":
        hits = [h for h in hits if h[1] == "7.4"]
    print(f"-- {name}: {len(hits)}")
    for h in hits:
        print("    ", h)
# "of the order of 10^9 bits" everywhere
nine = grep(r"10⁹")
not_form = [h for h in nine if "of the order of 10⁹" not in h[2] and "10⁹ bits" in h[2]]
print(f"-- 10⁹ bits not in the form 'of the order of 10⁹ bits': {not_form}")
# What it does not say / Idea / Proof labels
for lab in [r"\*What it does not say\.\*", r"\*Idea\.\*", r"\*Proof\.\*", r"Proof:"]:
    print(f"-- {lab}: {len(grep(lab))}")
odd = grep(r"\*(What [^*]{0,40}not[^*]{0,20}|Idea[^*]{0,10}|Proof[^*]{0,10})\*")
odd = [o for o in odd if not re.search(r"\*(What it does not say\.|Idea\.|Proof\.)\*", o[2])]
print("-- italic labels of another form:", odd)
# Paper 1 / Paper 2 first use per top-level section
print("-- first use of Paper 1 / Paper 2 in each top-level section, and whether '(see References)' follows:")
for p in ("Paper 1", "Paper 2"):
    seen = set()
    for i, l in enumerate(LINES[:ref_start]):
        if p in l:
            t = top_of(i)
            if t in seen:
                continue
            seen.add(t)
            k = l.find(p)
            print(f"    {p}, Section {t}, line {i + 1}: see References within 40 chars: "
                  f"{'see References' in l[k: k + 40]}  {l[max(0, k - 30): k + 45]!r}")
# audit
print("-- first use of 'audit' in each top-level section:")
seen = set()
for i, l in enumerate(LINES[:ref_start]):
    m = re.search(r"\baudit", l)
    if m and top_of(i) not in seen:
        seen.add(top_of(i))
        print(f"    Section {top_of(i)}, line {i + 1}: {l[max(0, m.start() - 80): m.end() + 30]!r}")
# defined terms first use per section (the convention's list)
print("-- first use of the terms of the convention in each top-level section (with an italic definition in that section?):")
for term in ["memoriser", "patch", "without patches", "isolated", "driver", "trap", "rock", "whitelist"]:
    seen = {}
    for i, l in enumerate(LINES[:ref_start]):
        for m in re.finditer(r"\b" + term, l):
            t = top_of(i)
            if t not in seen:
                seen[t] = (i + 1, l[max(0, m.start() - 60): m.end() + 60])
    for t, (ln, ctx) in seen.items():
        sec_lines = [j for j in range(len(LINES)) if top_of(j) == t]
        defined = any(re.search(r"\*" + term + r"[a-z-]*\*|" + term + r"[a-z]*, that is|" + term + r"[a-z]*, in the researcher|"
                                + term + r"[a-z]*: ", LINES[j]) for j in sec_lines)
        print(f"    {term!r} Section {t}, first at line {ln}; a defining phrase in the section: {defined}; {ctx!r}")

# ---------------------------------------------------------------- numbers ---------------------
print("\n=== 5. Numbers recomputed ===")
ln2 = math.log(2)
calc = [
    ("3.1: K=1e4, L=10, 0.1 unfaithful calls: answers", 10 * 1e4 * ln2 / 0.1, "6.9e5"),
    ("3.1: in working years of 2000 h", 10 * 1e4 * ln2 / 0.1 / 2000, "about 350"),
    ("3.3: log2(delta n / L) at n=1e5, L=10, delta=0.1", math.log2(0.1 * 1e5 / 10), "9 bits (floor)"),
    ("3.3: log2(n/L)", math.log2(1e5 / 10), "13"),
    ("3.4 / 9.1: K=1e9, theta=delta=0.1 answers", 1e9 * ln2 / 0.01, "6.9e10"),
    ("9.1: in years of 2000 h", 1e9 * ln2 / 0.01 / 2000, "3.5e7"),
    ("3.5: 300 rounds, delta=0.05: ln(20)/300", math.log(20) / 300, "0.01 (times L)"),
    ("4.3: ratio L K ln2/delta to 0.1 K L/delta", ln2 / 0.1, "about 7"),
    ("4.5: 512 ln2/2", 512 * ln2 / 2, "177"),
    ("4.5: 8192 ln2", 8192 * ln2, "about 5700"),
    ("4.6: K ln2 at K=1e9", 1e9 * ln2, "7e8"),
    ("4.6: 0.9 K/(8 log2(L/(2delta))) at L=1000, delta=0.01", 0.9e9 / (8 * math.log2(1000 / 0.02)), "7e6"),
    ("0 / 9.1: K paid by 1e5 answers at theta=delta=0.1", 1e5 * 0.01 / ln2, "1443 (1.4e3)"),
    ("9.1: 50 answers", 50 * 0.01 / ln2, "0.72"),
    ("9.1: 1e4 answers", 1e4 * 0.01 / ln2, "144"),
    ("9.1: 2e9 answers", 2e9 * 0.01 / ln2, "2.9e7"),
    ("9.1: 20 batches", 20 * 0.01 / ln2, "0.29"),
    ("9.1 additive: (1-2k/L-2delta) at k/L=delta=0.1", 1 - 0.2 - 0.2, "0.6"),
    ("9.1 additive: K with 0.6K <= 50", 50 / 0.6, "83"),
    ("9.1 additive: L K ln2/((k+1) delta) / K at L=10, k=1", 10 * ln2 / (2 * 0.1), "about 35"),
    ("9.1 additive: long runs, k/L=0.1", ln2 / (0.1 * 0.1), "close to 69"),
    ("8.3: 2 K ln2 at K=1e9", 2e9 * ln2, "1.4e9"),
    ("10 test 5: (K ln2+ln20)/(0.01) at K=30", (30 * ln2 + math.log(20)) / 0.01, "2.4e3"),
    ("10 test 5: at K=1e3", (1e3 * ln2 + math.log(20)) / 0.01, "7.0e4"),
    ("10: L(log2(1/pi)+2)/n at pi=2^-20, L=10, n=2200", 10 * 22 / 2200, "0.1"),
    ("11: L K ln2 at K=3.78, L=3,15,63", [round(L * 3.78 * ln2, 1) for L in (3, 15, 63)], "7.9, 39.3, 165.0"),
    ("11: (2L^2/(L+1)) K ln2", [round(2 * L * L / (L + 1) * 3.78 * ln2, 1) for L in (3, 15, 63)], "11.8, 73.7, 325"),
    ("11: L (i0-1) with i0-1=2", [2 * L for L in (3, 15, 63)], "6, 30, 126"),
    ("11: K ln2/(theta n) at theta=0.05, n=6400", 3.78 * ln2 / (0.05 * 6400), "0.82%"),
    ("11: ln(20)/1000", math.log(20) / 1000, "0.003"),
    ("5.2: L/8 > ln 2 from L =", math.ceil(8 * ln2), "6"),
    ("5.2: H^2(point mass, fair coin)", 1 - math.sqrt(0.5), "0.29"),
    ("0 answer 4: L/(4d)-3L/2 >= L iff d <=", 1 / 10, "1/10"),
    ("0 answer 7 / Ab6: 14.8 * 2", 14.8 * 2, "at most 30"),
    ("Ab6: 2 gamma_Pi/eps = 4L(...)/(eps n)", 2 * 2, "4"),
    ("R2(b): eps^2/(2(1+eps)) form: n >= (1+eps) L K ln2/eps^2", "symbolic", ""),
]
for name, val, said in calc:
    print(f"  {name}: {val if isinstance(val, (list, str)) else f'{val:.4g}'}   (note: {said})")

# collect the forms in which the main constants are written, for reading side by side
print("\n-- the forms of the main constants, wherever they occur:")
forms = {
    "R1/committee L·K ln 2/n": r"L·K ln 2/n",
    "R2 TV": r"√\(2·L·K ln 2/n\)|√\(L·K ln 2/\(2n\)\)",
    "R3 K ln 2/(θ": r"K ln 2/\(θ",
    "R6(b)": r"2L·?\(K ln 2 \+ ln\(1/δ\)\)/n",
    "R6(c)": r"28·K ln 2|56·K ln 2",
    "R4": r"2L²",
    "N2": r"L/\(4δ\)",
    "N2b": r"8δ·log₂|16δ·log₂|\(1 − 10δ\)",
    "N6": r"512|8192|740",
    "N8": r"g/\(2δ\)|2g·K ln 2",
    "S5": r"\(1 − q\)·K ln 2/q|K ln 2/q",
    "Ab1": r"L·K/\(n·log₂\(1/η\)\)|L·K ln 2/\(n·η\)",
    "Ab5": r"7\.4|2b ln 2",
    "Ab6": r"14\.8|30·L|4L·\(b ln 2|γ_Π",
    "Pr5": r"1\.39",
    "Pr5(ii)/Pr6(b)": r"log₂\(1/π\(B\)\) \+ [23]",
    "N7": r"3·2\^K/16|3N/16|2\^\(K−1\) − 1|2\^b − 1",
    "I1": r"2L/γ|γ/\(2L\)",
}
for name, pat in forms.items():
    hits = grep(pat)
    print(f"  {name}: {len(hits)} occurrences in sections {sorted(set(h[1] for h in hits))}")
    for h in hits:
        print(f"      line {h[0]} [{h[1]}]: {h[2]!r}")

# ---------------------------------------------------------------- first use -------------------
print("\n=== 6. First use against definition (reading from the top) ===")
terms = {
    "unfaithful": r"\*unfaithful\*", "scaffold": r"\*scaffold\*", "human system": r"\*human system\*",
    "imitator": r"\*imitator\*", "closed": r"\*closed\*", "open system": r"\*open\* system|\*open system\*",
    "horizon": r"\*horizon\*", "deterministic": r"\*deterministic\*", "committee": r"\*committee\*",
    "episode": r"\*episode\*", "critical": r"\*critical\*", "audit": r"\*audit\*", "driver": r"\*driver\*",
    "trap": r"\*trap\*", "memoriser": r"\*memorisers?\*", "patch": r"\*patch(es)?\*", "isolated": r"\*isolated\*|-\*isolated\*",
    "rock": r"\*rock\*", "whitelist": r"\*whitelist\*", "sep(": r"sep\(x; A\) is the least|sep\(x; A\)\) is the least|the number sep\(x; A\)",
    "K_D": r"K_D is the length|of K_D bits", "K_ν": r"Let K_ν :=", "Λ(B)": r"Λ\(B\) :=", "β(A)": r"β\(A\) is the expected",
    "H²": r"H²\(p, q\) :=", "sound": r"\*sound\*", "silent error": r"\*silent error\*", "abstain": r"\*abstain\*",
    "visit measure": r"\*visit measure\*", "book": r"\*book\*", "Rule NH": r"\*\*Rule NH\.\*\*", "Protocol AB": r"\*Protocol AB\*",
    "matching": r"\*matching\*", "amplification": r"\*amplification\*", "table": r"\*table\*", "deployed system": r"\*deployed system\*",
    "test": r"\*test\*", "Protocol R": r"\*\*Protocol R\*\*", "plausible": r"\*top set\*", "frozen": r"\*freeze\*",
    "consistent": r"\*consistent\*", "unfaithful episodes": r"\*unfaithful episodes\*", "page": r"\*page\*",
}
body_lines = LINES[:ref_start]
for t, dpat in terms.items():
    d = next((i for i, l in enumerate(body_lines) if re.search(dpat, l)), None)
    u = next((i for i, l in enumerate(body_lines) if t in l and i > 5), None)
    u_out0 = next((i for i, l in enumerate(body_lines) if t in l and section_of(i) not in ("title", "0")), None)
    flag = "" if d is None or u_out0 is None or u_out0 >= d else "  USED BEFORE DEFINED (outside Section 0)"
    print(f"  {t!r}: defined at line {None if d is None else d + 1} [{None if d is None else section_of(d)}], "
          f"first use at line {None if u is None else u + 1}, first use after Section 0 at line "
          f"{None if u_out0 is None else u_out0 + 1} [{None if u_out0 is None else section_of(u_out0)}]{flag}")
print("\ndone")
