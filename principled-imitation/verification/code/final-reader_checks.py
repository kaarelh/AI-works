"""Checks behind verification/final-reader.md (the final reading by the reader for whom the note is written).

Usage, from the project folder:  python3 verification/code/final-reader_checks.py
It writes nothing into the project.  It copies research/sections and research/orchestration into a
temporary directory, assembles the note there (the project's note.md is not touched) and prints:

  1. words per section, for the note of the first reading (commit ded0414b, read with `git show`)
     and for the note as it would be assembled now;
  2. words per paragraph of Section 0, of the batch-rule passages and of test 6;
  3. how often some statements are repeated;
  4. which limits of the batch rules (Ab5, Ab6) are stated in each of the places that present them;
  5. what a working life of answers pays for under R1, R6(b), Ab5 and Ab6 (formulas of the note);
  6. small numbers of Section 0 and Section 10 that the report says were recomputed;
  7. for every sentence that the report quotes for replacement: how often it occurs in the named
     section source (it must occur exactly once) and whether it occurs in the assembled note.

Runs in a few seconds and needs no package outside the standard library.
"""
import math
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
REPORT = ROOT / "verification" / "final-reader.md"
OLD_COMMIT = "ded0414b"          # the note that the first cold reading read (719 lines)


def assemble_copy():
    tmp = pathlib.Path(tempfile.mkdtemp(prefix="final-reader-"))
    (tmp / "research").mkdir()
    shutil.copytree(ROOT / "research" / "sections", tmp / "research" / "sections")
    shutil.copytree(ROOT / "research" / "orchestration", tmp / "research" / "orchestration")
    out = subprocess.run([sys.executable, "research/orchestration/assemble.py"], cwd=tmp,
                         capture_output=True, text=True, check=True)
    return tmp, (tmp / "note.md").read_text(), out.stdout.strip()


def words(s):
    return len(s.split())


def sections(text):
    out, cur = [], ["(title and status)", []]
    for line in text.split("\n"):
        m = re.match(r"^(##|###) (.*)", line)
        if m:
            out.append((cur[0], words(" ".join(cur[1]))))
            cur = [m.group(1) + " " + m.group(2), []]
        else:
            cur[1].append(line)
    out.append((cur[0], words(" ".join(cur[1]))))
    return out


def block(lines, start, end):
    i = next(k for k, l in enumerate(lines) if l.startswith(start))
    j = next(k for k in range(i + 1, len(lines)) if lines[k].startswith(end))
    return lines[i:j]


def main():
    tmp, note, msg = assemble_copy()
    lines = note.split("\n")
    print("assembled in a temporary copy:", msg)
    print()

    # ---- 1. words per section -------------------------------------------------------------
    old = subprocess.run(["git", "show", f"{OLD_COMMIT}:principled-imitation/note.md"],
                         cwd=ROOT.parent, capture_output=True, text=True).stdout
    print("1. WORDS PER SECTION (headings not counted)")
    new_s = sections(note)
    old_s = dict()
    for h, n in sections(old):
        key = re.sub(r"^(#+ [0-9.]+).*", r"\1", h)
        old_s[key] = n
    tot_new = 0
    for h, n in new_s:
        key = re.sub(r"^(#+ [0-9.]+).*", r"\1", h)
        o = old_s.get(key)
        tot_new += n
        print(f"   {n:6d}   {('was %5d' % o) if o is not None else '   (new)  '}   {h}")
    tot_old = sum(n for _, n in sections(old))
    refs = dict(new_s).get("## References", 0)
    print(f"   {tot_new:6d}   was {tot_old:5d}   total; ratio {tot_new / tot_old:.2f}; "
          f"without the list of references {tot_new - refs} (ratio {(tot_new - refs) / tot_old:.2f})")
    print()

    # ---- 2. words per paragraph -----------------------------------------------------------
    print("2. WORDS PER PARAGRAPH")
    sec0 = block(lines, "## 0. ", "## 1. ")
    print("   Section 0:")
    for l in sec0[1:]:
        if l.strip():
            print(f"   {words(l):6d}   {l.strip()[:72]}")
    a7 = [l for l in sec0 if l.startswith("7. **") or l.startswith("   * *On ") or l.startswith("   So nothing")]
    print(f"   answer 7 in all: {sum(words(l) for l in a7)} words; Section 0 in all: {words(' '.join(sec0[1:]))} words")
    s74 = block(lines, "### 7.4 ", "### 7.5 ")
    k = next(i for i, l in enumerate(s74) if l.startswith("**Between the rock and the bet"))
    print(f"   Section 7.4: {words(' '.join(s74[1:]))} words, of which from 'Between the rock and the bet' on: "
          f"{words(' '.join(s74[k:]))}")
    for l in s74[k:]:
        if l.strip():
            print(f"   {words(l):6d}   {l.strip()[:72]}")
    s10 = block(lines, "## 10. ", "## 11. ")
    print("   Section 10:")
    for l in s10[1:]:
        if l.strip() and not l.startswith("|"):
            print(f"   {words(l):6d}   {l.strip()[:72]}")
    s95 = block(lines, "### 9.5 ", "## 10. ")
    print("   Section 9.5:")
    for l in s95[1:]:
        if l.strip():
            print(f"   {words(l):6d}   {l.strip()[:72]}")
    print()

    # ---- 3. repeated statements -----------------------------------------------------------
    body = note.split("## References")[0]
    sents = re.split(r"(?<=[.!?])\s+", body)
    def count(pat):
        return sum(1 for s in sents if re.search(pat, s))
    print("3. REPEATED STATEMENTS (sentences of the note, the list of references excluded)")
    print("   say that a bound is empty or out of reach for a person:",
          count(r"person.*(empty|out of reach|no bound)|(empty|out of reach).*person"))
    print("   name the steeper prior:", count(r"steeper prior|steeper than"))
    print("   contain 'rock':", count(r"\brocks?\b"), "  contain 'whitelist':", count(r"whitelists?"))
    print("   name Ab5, Ab6 or the batch rules:", count(r"Ab5|Ab6|batch rule"))
    print()

    # ---- 4. limits of the batch rules, place by place -------------------------------------
    def para(start):
        return next(l for l in lines if l.lstrip().startswith(start))
    s74_batch = " ".join(s74[k:])
    # of "In short" only the sentences on the batch rule: from "For a deterministic human in a class of
    # functions" (or, in an older wording, "For a deterministic human with a known bound") to the end
    short = para("**In short.**")
    cut = max(short.find("For a deterministic human in a class of functions"),
              short.find("For a deterministic human with a known bound"))
    short_batch = short[cut:] if cut >= 0 else short
    places = {
        "0, In short (the sentences on the batch rule)": short_batch,
        "0, answer 7 (third way and closing)": para("* *On a batch known in advance") + " " + para("So nothing in this note acts"),
        "7.4, from 'Between the rock and the bet'": s74_batch,
        "7.5": " ".join(block(lines, "### 7.5 ", "## 8. ")),
        "9.5, 'Silent failures'": para("* *Silent failures.*"),
        "10, test 6": para("**6. Rock.**"),
    }
    limits = [
        ("a rate over the batch", r"rate over a batch|fraction of the batch|fraction ε of the batch|small fraction of the batch"),
        ("the wrong ones are not marked", r"without a mark|not marked|nothing marks|unmarked"),
        ("deterministic human / a function", r"deterministic|must be a function|class consist of functions"),
        ("what holds for a human who varies", r"who varies|not deterministic.*(Ab5|Ab6|batch)|sampler.*(Ab5|Ab6)"),
        ("a known bound on K", r"known bound|known b\b|for a known|must be known"),
        ("if b < K the errors are silent", r"errors are silent"),
        ("the batch fixed in advance", r"fixed in advance|known in advance|known as a batch|fixed before|must be known before"),
        ("not for inputs as they arrive", r"as they arrive|one at a time"),
        ("a small batch can be refused / batch must be large", r"small batch|must be large|ε·m < 1|at least \(b ln 2"),
        ("off the rehearsed law it may refuse everything", r"may refuse everything|may all be refused|possibly all of them"),
        ("runs computable in advance, no side effects", r"side effects|have no effect|computable in advance"),
        ("out of reach for a person", r"person"),
    ]
    print("4. LIMITS OF THE BATCH RULES, PLACE BY PLACE (does a phrase for the limit occur in the passage?)")
    names = list(places)
    for i, nm in enumerate(names):
        print(f"   ({i + 1}) {nm}  [{words(places[nm])} words]")
    print("   " + " " * 52 + "  ".join(f"({i + 1})" for i in range(len(names))))
    for lab, pat in limits:
        row = []
        for nm in names:
            row.append("yes" if re.search(pat, places[nm]) else " - ")
        print(f"   {lab:52s}" + "  ".join(row))
    print("   (7.5 is listed because it is the subsection on a human who is not deterministic.)")
    print()

    # ---- 5. what a working life pays for --------------------------------------------------
    print("5. WHAT n = 10^5 ANSWERS PAY FOR (a working life at an hour per answer; formulas of the note)")
    n, L, eps, eps1, dc = 1e5, 10, 0.1, 0.1, 0.05
    ln2 = math.log(2)
    print(f"   L = {L}, rate eps = {eps}, refused mass or failure eps' = {eps1}, confidence parameter delta = {dc}")
    K_R1 = n * eps1 / (L * ln2)
    print(f"   R1, failure {eps1} per run:            K = n*eps'/(L ln 2)                       = {K_R1:8.1f} bits")
    K_R3 = n * 0.1 * 0.1 / ln2
    print(f"   R3, theta = delta = 0.1 (Section 9.1):  K = n*theta*delta/ln 2                    = {K_R3:8.1f} bits")
    K_R6 = (n * eps1 / (2 * L) - math.log(1 / dc)) / ln2
    print(f"   R6(b), failure {eps1}:                  K = (n*eps'/(2L) - ln(1/delta))/ln 2      = {K_R6:8.1f} bits")
    b1 = (n * eps * eps1 / (4 * L) - math.log(1 / dc)) / ln2
    print(f"   Ab6, first claim of (b):              b = (n*eps*eps'/(4L) - ln(1/delta))/ln 2   = {b1:8.1f} bits")
    b1a = (n * eps1 / (2 * L * math.ceil(1 / eps - 1e-12)) - math.log(1 / dc)) / ln2
    print(f"   Ab6, with the count of its proof's remark: b = (n*eps'/(2L*ceil(1/eps)) - ln(1/delta))/ln 2 = {b1a:6.1f} bits")
    b2 = (n * eps / (2 * 14.8 * L) - math.log(1 / dc)) / ln2
    print(f"   Ab6, second claim of (b) (nothing refused): b = (n*eps/(29.6 L) - ln(1/delta))/ln 2 = {b2:8.1f} bits,"
          f" batch of at least {(b2 * ln2 + math.log(1 / dc)) / eps:.0f} tasks")
    b5 = (n * eps * eps1 - math.log(1 / dc)) / (2 * ln2)
    print(f"   Ab5 (single inputs, L = 1), first claim: b = (n*eps*eps' - ln(1/delta))/(2 ln 2)    = {b5:8.1f} bits")
    print(f"   ratio of the price of Ab6 (first claim) to that of R1 at b = K, for large K: 4/eps = {4 / eps:.0f}")
    for b in (1000, 1e9):
        nn = 4 * L * (b * ln2 + math.log(1 / dc)) / (eps * eps1)
        n2 = 29.6 * L * (b * ln2 + math.log(1 / dc)) / eps
        mm = (b * ln2 + math.log(1 / dc)) / eps
        print(f"   b = {b:.0e} bits: first claim needs n = {nn:.2e} rounds ({nn / 1e5:.1f} working lives); "
              f"nothing refused needs n = {n2:.2e} and a batch of {mm:.2e} tasks")
    print()

    # ---- 6. small numbers -----------------------------------------------------------------
    print("6. SMALL NUMBERS")
    print(f"   coverage in bits, n = 1e5, L = 10: log2(delta*n/L) at delta = 0.1 = {math.log2(0.1 * 1e5 / 10):.2f}; "
          f"log2(n/L) = {math.log2(1e5 / 10):.2f}")
    print(f"   N2: L/(4 delta) - 3L/2 >= L exactly when delta <= {1 / 10}")
    print(f"   2 * 14.8 = {2 * 14.8:.1f} <= 30;  e^2 = {math.e ** 2:.4f};  2 e^2 = {2 * math.e ** 2:.4f}")
    print(f"   test 5: (K ln 2 + ln 20)/(0.1*0.1) = {(30 * ln2 + math.log(20)) / 0.01:.0f} for K = 30, "
          f"{(1000 * ln2 + math.log(20)) / 0.01:.0f} for K = 1000")
    print(f"   certificate: ln(20)/300 = {math.log(20) / 300:.5f} per call; divided by theta = 0.1: {math.log(20) / 300 / 0.1:.3f}")
    print(f"   imitator built from tests: L*(log2(1/pi)+2)/n = 10*22/2200 = {10 * 22 / 2200:.2f}")
    print(f"   budget table of Section 9.1, K = n*0.01/ln 2: n = 1e5: {1e5 * 0.01 / ln2:.0f} bits; n = 50: {50 * 0.01 / ln2:.2f}; "
          f"n = 1e4: {1e4 * 0.01 / ln2:.0f}; n = 2e9: {2e9 * 0.01 / ln2:.2e}")
    g, L, K = 0.25, 10, 100.0
    print(f"   I1: 2^K (1 - g/(2L))^n < 1 needs n > K ln 2/(-ln(1 - g/(2L))) = {K * ln2 / -math.log(1 - g / (2 * L)):.1f}, "
          f"which exceeds (2L/g - 1) K ln 2 = {(2 * L / g - 1) * K * ln2:.1f} (example g = 0.25, L = 10, K = 100)")
    print()

    # ---- 7. the quoted sentences ----------------------------------------------------------
    print("7. SENTENCES QUOTED FOR REPLACEMENT IN verification/final-reader.md")
    if not REPORT.exists():
        print("   (the report does not exist yet)")
        return
    rep = REPORT.read_text().split("\n")
    bad = 0
    total = 0
    for i, l in enumerate(rep):
        m = re.match(r"^\*Sentence\* \[`([a-z0-9-]+\.md)`\]", l)
        if not m:
            continue
        src = (ROOT / "research" / "sections" / m.group(1)).read_text()
        j = i + 1
        while j < len(rep) and not rep[j].startswith("> "):
            j += 1
        quote = rep[j][2:].strip()
        total += 1
        c_src = src.count(quote)
        c_note = note.count(quote)
        flag = "ok " if (c_src == 1 and c_note >= 1) else "BAD"
        if flag == "BAD":
            bad += 1
        print(f"   {flag} {m.group(1):22s} in source {c_src}, in note {c_note}:  {quote[:70]}")
    print(f"   {total} quoted sentences, {bad} not found exactly once in the named source or not in the note")
    shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()
