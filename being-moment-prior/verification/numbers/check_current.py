"""Referee 2, last pass: the author's working copy as it stands at hand-back.

After my snapshot of 10:28 UTC (tables.out.workingcopy) the author changed tables.py again (10:39) and
regenerated results/tables.out and tables.json (10:39:59), and edited note.md (10:38).  This script
  1. shows that the new tables.out differs from the snapshot only in the last column of Table D
     (the limit of the ratio), and checks the 16 limits against my own values (mine_v2.json, 'sup');
  2. checks the numbers that the revised note quotes from the four-mode tables (Answers in brief 4-6,
     Section 6.4, Section 7 Table F) against my own values, with rounding done from the exact value.
It reads only; it runs in well under a second.
"""
import difflib
import hashlib
import json
import math
import re

from elias import LEN

HERE = "/home/user/AI-works/being-moment-prior/verification/numbers/"
RES = "/home/user/AI-works/being-moment-prior/results/"
NOTE = "/home/user/AI-works/being-moment-prior/note.md"

bad = 0


def check(label, ok, detail=""):
    global bad
    if not ok:
        bad += 1
    print(f"  {'ok ' if ok else 'BAD'} {label}" + (f"   {detail}" if detail else ""))


for p in (RES + "tables.out", RES + "tables.json", NOTE):
    print(f"sha256 {hashlib.sha256(open(p, 'rb').read()).hexdigest()[:16]}  {p}")

# ---------------------------------------------------------------- 1. tables.out against the snapshot
new = open(RES + "tables.out").read().splitlines()
old = open(HERE + "tables.out.workingcopy").read().splitlines()
changed = [l for l in difflib.unified_diff(old, new, lineterm="", n=0) if l[:1] in "+-" and l[:3] not in ("+++", "---")]
plus = [l[1:] for l in changed if l[0] == "+"]
minus = [l[1:] for l in changed if l[0] == "-"]
print(f"\n1. results/tables.out against my snapshot of 10:28: {len(minus)} lines removed, {len(plus)} added")
strip = lambda l: re.sub(r"\s*\((limit .*? bits|[\d.]+ bits at most)\)\s*$", "", l)
check("the changed lines are the 16 closed rows of Table D, equal up to the last column, plus one caption line",
      len(minus) == 16 and len(plus) == 17 and [strip(l) for l in minus] == [strip(l) for l in plus if "closed" in l])

mine = json.load(open(HERE + "mine_v2.json"))
nlim = 0
for l in plus:
    m = re.match(r"\s*closed (\w+) pen=(\d+)( \(3 modes\))?.*\(limit ([\d.]+), ([\d.]+) bits\)", l)
    if not m:
        continue
    c, pen, three, lim, bits = m.group(1), m.group(2), bool(m.group(3)), m.group(4), m.group(5)
    row = mine["D"][f"{c}|pen{pen}" + ("|3modes" if three else "")]
    ok = f"{row['sup']:.3f}" == lim and f"{row['bits_sup']:.2f}" == bits
    nlim += 2
    check(f"Table D limit, {c} pen={pen}{' (3 modes)' if three else ''}: author {lim}, {bits} bits", ok,
          f"mine {row['sup']:.6f}, {row['bits_sup']:.4f} bits")
print(f"  ({nlim} numbers compared)")

jn = json.load(open(RES + "tables.json"))
jo = json.load(open(HERE + "tables.json.workingcopy"))


def flat(d, pre=""):
    out = {}
    for k, v in d.items():
        if isinstance(v, dict):
            out.update(flat(v, pre + str(k) + "/"))
        else:
            out[pre + str(k)] = v
    return out


fn, fo = flat(jn), flat(jo)
added = sorted(set(fn) - set(fo))
gone = sorted(set(fo) - set(fn))
diff = [k for k in fn if k in fo and fn[k] != fo[k]]
check("tables.json: no value of the snapshot changed; the only new keys are the 16 Table D limits",
      not gone and not diff and len(added) == 16 and all(k.startswith("D/") and k.endswith("/limit") for k in added),
      f"added {len(added)}, removed {len(gone)}, changed {len(diff)}")
for k in added:
    c_pen = k.split("/")[1]
    if abs(fn[k] - mine["D"][c_pen]["sup"]) > 1e-9 * fn[k]:
        check(f"tables.json {k}", False, f"author {fn[k]!r} mine {mine['D'][c_pen]['sup']!r}")

# ---------------------------------------------------------------- 2. the revised note
note = open(NOTE).read()
print("\n2. numbers that the revised note (working copy) quotes from the four-mode tables")
E = mine["E"]


def rnd(x, d):
    return f"{x:.{d}f}"


def quoted(label, text, values_and_digits):
    """`text` must occur in the note; each (exact value, digits, quoted string) must round correctly."""
    present = text in note
    ok = present and all(rnd(v, d) == q for v, d, q in values_and_digits)
    check(label, ok, ("" if present else "TEXT NOT FOUND; ") + ", ".join(f"{q} <- {v:.6f}" for v, d, q in values_and_digits))


for variant in ("cut6000", "full"):
    o, dl = E["omega"][variant], E["delta"][variant]
    quoted(f"brief 4, pen=1, P(N < 2n) [{variant}]", "probability 0.67 to 0.69 that N < 2n, against 0.50",
           [(o["N < 2n"]["closed_pen1"], 2, "0.67"), (dl["N < 2n"]["closed_pen1"], 2, "0.69"), (o["N < 2n"]["ssa"], 2, "0.50")])
    quoted(f"brief 4, pen=10 [{variant}]", "it is 0.03 to 0.06, against 0.002 to 0.017 with no such modes",
           [(o["N < 2n"]["closed_pen10"], 2, "0.03"), (dl["N < 2n"]["closed_pen10"], 2, "0.06"),
            (o["N < 2n"]["open"], 3, "0.002"), (dl["N < 2n"]["open"], 3, "0.017")])
o, dl = E["omega"]["full"], E["delta"]["full"]
print(f"     brief 4, 'If twenty, there is no shift': P(N < 2n) pen=20 {o['N < 2n']['closed_pen20']:.5f} against open "
      f"{o['N < 2n']['open']:.5f} (omega); {dl['N < 2n']['closed_pen20']:.5f} against {dl['N < 2n']['open']:.5f} (delta)")
print(f"     brief 4, 'more doom-laden than SSA's near the rank': pen=1  N<2n {o['N < 2n']['closed_pen1']:.3f}/{dl['N < 2n']['closed_pen1']:.3f} "
      f"vs SSA 0.500;  N<10n {o['N < 10n']['closed_pen1']:.3f}/{dl['N < 10n']['closed_pen1']:.3f} vs SSA {o['N < 10n']['ssa']:.3f};  "
      f"N<1e3 n {o['N < 1e3 n']['closed_pen1']:.3f}/{dl['N < 1e3 n']['closed_pen1']:.3f} vs SSA {o['N < 1e3 n']['ssa']:.3f}")

l96 = {c: LEN[c](96) for c in ("gamma", "delta", "omega")}
l97 = {c: LEN[c](97) for c in ("gamma", "delta", "omega")}
check("brief 4 / Section 6.4: 'the codes write d in 11 to 13 bits' for d = 96",
      "the codes write d in 11 to 13 bits" in note and sorted(l96.values()) == [11, 13, 13] and l97 == l96,
      f"len(96) = {l96}; len(97) = {l97}; log2(1e29) = {math.log2(1e29):.2f}")
check("Section 6.4: 'write 96 in 11 to 13 bits'", "write 96 in 11 to 13 bits" in note)

F = mine["F"]
rows = {"1/36": ("0.0278", "0.0278", "0.5140", "0.5139", "0.547", "0.178", "0.028"),
        "1/10": ("0.1000", "0.1000", "0.5501", "0.5500", "0.593", "0.383", "0.101"),
        "1/2": ("0.5000", "0.5000", "0.7501", "0.7500", "0.791", "0.743", "0.501")}
for eps, cells in rows.items():
    line = "| " + eps + " | " + " | ".join(cells) + " |"
    quoted(f"Section 7 table, eps = {eps}: end pointers 1, 10, 20 bits dearer", line,
           [(F[eps]["pen1"], 3, cells[4]), (F[eps]["pen10"], 3, cells[5]), (F[eps]["pen20"], 3, cells[6])])
print("     brief 6, 'close to SSA's when such pointers cost one bit more ... and eps when they cost twenty':")
for eps, lim in (("1/36", 37 / 72), ("1/10", 0.55), ("1/2", 0.75)):
    e = eval(eps)
    print(f"       eps = {eps}: pen=1 {F[eps]['pen1']:.4f} (three modes {F[eps]['pen1_3modes']:.4f}) vs SSA limit {lim:.4f};  "
          f"pen=20 {F[eps]['pen20']:.4f} vs eps {e:.4f}")

# Section 6.4, 'with 11 bits ... a factor of about 2, and its excess over 1 halves with each further bit'
print("     Section 6.4, pen = 11, 12, 13: limit of the Doomsday ratio, three modes and four modes")
from fractions import Fraction as Fr
from elias import cl2, fl2, w
n = 117 * 10**9
for c in ("omega", "delta"):
    for four in (False, True):
        vals = []
        for pen in (11, 12, 13):
            o_ = Fr(1, 2**pen)
            extra = Fr(1, 2 ** cl2(2 * n)) + w(c, n + 1) + (w(c, 2) * Fr(1, 2 ** fl2(n)) if four else 0)
            vals.append(float(1 + o_ * extra / w(c, n)))
        print(f"       {c}, {'four' if four else 'three'} modes: " + ", ".join(f"{v:.4f}" for v in vals))


# ---------------------------------------------------------------- 3. Section 8 of the revised note (four modes)
print("\n3. Section 8 of the revised note: Tables D and E in four-mode form, every cell against my exact value")
from decimal import Decimal, ROUND_HALF_UP


def rhu(x, cell):
    """x rounded half-up to as many decimals as `cell` shows."""
    dec = len(cell.split(".")[1]) if "." in cell else 0
    return str(Decimal(repr(float(x))).quantize(Decimal(1).scaleb(-dec), rounding=ROUND_HALF_UP))


sec8 = note[note.index("\n## 8."):note.index("\n## 9.")]
lines = sec8.splitlines()
nD = nE = 0
wrong = []
labsD = ("10n", "1e3 n", "1e6 n", "n^2", "1e40", "1e80")
for l in lines:
    m = re.match(r"\| closed, (omega|delta), pen = (\d+) \|(.*)\|\s*$", l)
    if not m:
        continue
    c, pen = m.group(1), m.group(2)
    cells = [x.strip() for x in m.group(3).split("|")]
    row = mine["D"][f"{c}|pen{pen}"]
    exact = [row[k] for k in labsD] + [row["sup"], row["bits_sup"]]
    assert len(cells) == len(exact), l
    for name, cell, x in zip(labsD + ("limit", "bits"), cells, exact):
        nD += 1
        if rhu(x, cell) != cell:
            wrong.append(f"Table D, {c} pen={pen}, {name}: note {cell}, exact {x:.6f} -> {rhu(x, cell)}")
maprow = {"N = n (the last being)": "N = n (the last)", "N < n + 1000": "N < n + 1000", "N < 2n": "N < 2n",
          "N < 10n": "N < 10n", "N < 1000n": "N < 1e3 n", "N < 10^6·n": "N < 1e6 n", "N < n²": "N < n^2"}
cols = ("ssa", "open", "closed_pen1", "closed_pen5", "closed_pen10", "closed_pen20")
prior = None
for l in lines:
    m = re.match(r"\| (omega|delta) prior \|", l)
    if m:
        prior = m.group(1)
        assert [x.strip() for x in l.strip("|").split("|")][1:] == ["SSA", "open", "closed, pen = 1", "pen = 5", "pen = 10", "pen = 20"], l
        continue
    cells = [x.strip() for x in l.strip().strip("|").split("|")]
    if prior and cells and cells[0] in maprow:
        for k, cell in zip(cols, cells[1:]):
            nE += 1
            xs = [E[prior][v][maprow[cells[0]]][k] for v in ("cut6000", "full")]
            if cell not in [rhu(x, cell) for x in xs]:
                wrong.append(f"Table E, {prior} prior, {cells[0]}, {k}: note {cell}, exact {xs[1]:.6f} "
                             f"(author's truncated sum {xs[0]:.6f}) -> {rhu(xs[1], cell)}")
print(f"  Table D: {nD} cells of the note checked; Table E: {nE} cells checked; wrong: {len(wrong)}")
for x in wrong:
    bad += 1
    print("  BAD " + x)

print("  prose of Section 8 (values from my computation, all N):")
o, dl = E["omega"]["full"], E["delta"]["full"]
last = "N = n (the last)"
print(f"    '22 to 23% on being the very last being': {100 * o[last]['closed_pen1']:.2f}%, {100 * dl[last]['closed_pen1']:.2f}%")
print(f"    '41 to 42% on at most 1000 more': {100 * o['N < n + 1000']['closed_pen1']:.2f}%, {100 * dl['N < n + 1000']['closed_pen1']:.2f}%")
print(f"    '67 to 69% on N < 2n': {100 * o['N < 2n']['closed_pen1']:.2f}%, {100 * dl['N < 2n']['closed_pen1']:.2f}%")
print(f"    '5% (omega) and 2% (delta) on N >= n^2': {100 * (1 - o['N < n^2']['closed_pen1']):.2f}%, {100 * (1 - dl['N < n^2']['closed_pen1']):.2f}%;"
      f"  SSA: {1 - o['N < n^2']['ssa']:.1e}, {1 - dl['N < n^2']['ssa']:.1e}")
for nm, i, claim in (("forward", 0, "3 to 5%"), ("uniform", 1, "29 to 30%"), ("backward", 2, "42 to 45%"), ("doublings", 3, "22 to 24%")):
    print(f"    mode shares at pen = 1, {nm} ('{claim}'): {100 * o['mode_shares_pen1'][i]:.2f}% (omega), {100 * dl['mode_shares_pen1'][i]:.2f}% (delta)")
print(f"    'With five extra bits the probability of N < 2n is 0.38 to 0.50': {o['N < 2n']['closed_pen5']:.4f}, {dl['N < 2n']['closed_pen5']:.4f}")
print(f"    'With ten it is 0.03 to 0.06, a small shift': {o['N < 2n']['closed_pen10']:.4f} against {o['N < 2n']['open']:.4f} with no such modes (omega), "
      f"{dl['N < 2n']['closed_pen10']:.4f} against {dl['N < 2n']['open']:.4f} (delta)")
print(f"    'At N2 = 10^40 it is about 10^3 where SSA has 4*10^28': omega pen=1 {mine['D']['omega|pen1']['1e40']:.1f}, delta pen=1 {mine['D']['delta|pen1']['1e40']:.1f}")
print("    'That saving, less the extra price of the mode, is the whole shift' (11 bits omega, 9 bits delta, pen = 1):")
for c, save in (("omega", 11), ("delta", 9)):
    print(f"       {c}: saving - pen = {save - 1} bits; limit of the ratio {mine['D'][c + '|pen1']['sup']:.1f} = {mine['D'][c + '|pen1']['bits_sup']:.2f} bits "
          f"(three modes: {mine['D'][c + '|pen1|3modes']['sup']:.1f} = {mine['D'][c + '|pen1|3modes']['bits_sup']:.2f} bits)")
print("    bits by mode at N2 = n*2^d (uniform = ceil(log2 N2); doublings = len(d+1) + 36; forward = len(n)):")
for c in ("delta", "omega"):
    fwd = LEN[c](n)
    tab = {d: (cl2(n * 2**d), LEN[c](d + 1) + fl2(n)) for d in range(1, 200)}
    first_cheaper = min(d for d in tab if tab[d][1] < tab[d][0])
    always_cheaper_from = max(d for d in tab if tab[d][1] >= tab[d][0]) + 1
    last_below_fwd = max(d for d in tab if tab[d][1] < fwd)
    last_not_above_fwd = max(d for d in tab if tab[d][1] <= fwd)
    print(f"       {c}: forward {fwd}; " + "; ".join(f"d={d}: {tab[d][0]} vs {tab[d][1]}" for d in (1, 2, 3, 4, 5, 6, 7, 8, 9, 36, 62, 63, 64, 126, 127)))
    print(f"         doublings mode first cheaper than uniform at d = {first_cheaper}, cheaper at every d >= {always_cheaper_from}; "
          f"cheaper than counting up to d = {last_below_fwd}, equal to it up to d = {last_not_above_fwd}; n*2^64 = {float(n * 2**64):.2e}")

print(f"\n{'ALL OK' if bad == 0 else str(bad) + ' PROBLEM(S)'}")
