"""Referee 2 (numbers), addendum: compare tables.out.workingcopy / tables.json.workingcopy (the author's
uncommitted four-mode regeneration of 10:28 UTC) with mine_v2.json (recompute_v2.py), digit for digit,
and check that everything outside Tables D, E and the new lines of F is unchanged from commit 9f766789.
"""
import json
import math
import os
import re
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
mine = json.load(open(os.path.join(HERE, "mine_v2.json")))
auth = json.load(open(os.path.join(HERE, "tables.json.workingcopy")))
new = open(os.path.join(HERE, "tables.out.workingcopy")).read().split("\n")
old = subprocess.run(["git", "show", "9f766789:being-moment-prior/results/tables.out"], capture_output=True, text=True,
                     cwd=HERE).stdout.split("\n")
problems, rows, count = [], [], 0


def prob(where, text):
    problems.append((where, text))
    print("  *** MISMATCH", where, "::", text)


def like(token, value):
    t = token.rstrip(",;)")
    if re.fullmatch(r"-?\d+", t):
        return str(int(round(value)))
    m = re.fullmatch(r"-?\d+\.(\d+)e[+-]\d+", t)
    if m:
        return f"{value:.{len(m.group(1))}e}"
    m = re.fullmatch(r"-?\d+\.(\d+)", t)
    if m:
        return f"{value:.{len(m.group(1))}f}"
    raise ValueError(token)


def chk(table, qty, token, value, alt=None):
    """alt: a second value (e.g. without the author's truncation); reported if it would print differently."""
    global count
    count += 1
    t = token.rstrip(",;)")
    ok = like(t, value) == t
    status = "ok" if ok else "MISMATCH"
    if not ok:
        prob(f"{table} {qty}", f"printed {t}, mine gives {like(t, value)} ({value!r})")
    if alt is not None and like(t, alt) != t:
        status += f"; summed over all N it would print {like(t, alt)}"
        print(f"  note: {table} {qty}: printed {t}; with the log-backward sum over all N: {like(t, alt)} ({alt!r})")
    rows.append([table, qty, value, t, status])


# 1. sections that must be unchanged
def section(lines, letter):
    out, on = [], False
    for ln in lines:
        m = re.match(r"TABLE (\w)\.", ln)
        if m:
            on = m.group(1) == letter
        if on:
            out.append(ln)
    return out


print("1. sections of the new tables.out that are identical to the committed one")
for letter in "ABCGH":
    same = section(new, letter) == section(old, letter)
    print(f"   Table {letter}: {'identical' if same else 'CHANGED'}")
    if not same:
        prob(f"Table {letter}", "changed between commit 9f766789 and the working copy")
oldF = [l for l in section(old, "F")]
newF = [l for l in section(new, "F") if "with pointers that use the end" not in l]
print(f"   Table F without the new 'pointers that use the end' lines: {'identical' if oldF == newF else 'CHANGED'}")
if oldF != newF:
    prob("Table F", "old lines changed")

# 2. Table D
print("2. Table D")
labs = ("10n", "1e3 n", "1e6 n", "n^2", "1e40", "1e80")
for ln in section(new, "D"):
    m = re.match(r"\s+SSA\s+" + r"\s+".join([r"(\S+)"] * 6) + r"\s*$", ln)
    if m:
        for i, lab in enumerate(labs):
            chk("D", f"SSA N2={lab}", m.group(i + 1), mine["D"]["SSA"][lab])
    m = re.match(r"\s+closed (\w+) pen=(\d+)( \(3 modes\))?\s+" + r"\s+".join([r"(\S+)"] * 6) + r"\s+\((\S+) bits at most\)", ln)
    if m:
        key = f"{m.group(1)}|pen{m.group(2)}" + ("|3modes" if m.group(3) else "")
        name = f"closed {m.group(1)} pen={m.group(2)}{m.group(3) or ''}"
        for i, lab in enumerate(labs):
            chk("D", f"{name} N2={lab}", m.group(i + 4), mine["D"][key][lab])
        # the author's 'bits at most' is log2 of the 1e80 column; the supremum over N2 is the limit N2 -> infinity
        chk("D", f"{name} bits at most [= log2 of the 1e80 column]", m.group(10), mine["D"][key]["bits_at_1e80"])
        sup = like(m.group(10), mine["D"][key]["bits_sup"])
        if sup != m.group(10):
            print(f"  note: {name}: printed '{m.group(10)} bits at most', but the supremum over N2 is "
                  f"{mine['D'][key]['sup']:.1f} = {sup} bits (ratio at N2 = n*2^1000: {mine['D'][key]['ratio_at_n_2^d']['1000']:.1f})")
            rows[-1][4] += f"; NOT the supremum over N2, which is {sup} bits (ratio {mine['D'][key]['sup']:.1f})"
    m = re.match(r"\s+(delta|omega): forward (\d+);", ln)
    if m:
        c = m.group(1)
        chk("D", f"bits by mode, {c} forward", m.group(2), {"delta": 47, "omega": 49}[c])
        for d, u, lb in re.findall(r"d=(\d+): uniform (\d+), log-backward (\d+)", ln):
            chk("D", f"bits by mode, {c} d={d} uniform", u, mine["D"]["bits_by_mode"][c][d]["uniform"])
            chk("D", f"bits by mode, {c} d={d} log-backward", lb, mine["D"]["bits_by_mode"][c][d]["logback"])

# 3. Table E
print("3. Table E")
cols = ("ssa", "open", "closed_pen1", "closed_pen1_3m", "closed_pen5", "closed_pen10", "closed_pen20", "closed_pen40")
prior = None
for ln in section(new, "E"):
    m = re.match(r"\s+world prior: (\w+)\s+\(prior mass of N >= n: (\S+)\)", ln)
    if m:
        prior = m.group(1)
    m = re.match(r"\s+(N [=<] .*?)\s{2,}" + r"\s+".join([r"(\S+)"] * 8) + r"\s*$", ln)
    if m:
        lab = m.group(1).strip()
        for i, col in enumerate(cols):
            chk("E", f"{prior} prior, {lab}, {col}", m.group(i + 2), mine["E"][prior]["cut6000"][lab][col],
                alt=mine["E"][prior]["full"][lab][col])
    m = re.match(r"\s+closed pen=(\d+)( 3m)?: share .*: (\S+), (\S+), (\S+), (\S+)", ln)
    if m:
        key = f"mode_shares_pen{m.group(1)}" + ("_3m" if m.group(2) else "")
        for i, md in enumerate(("forward", "uniform", "backward", "log-backward")):
            chk("E", f"{prior} prior, pen={m.group(1)}{m.group(2) or ''}, mode share {md}", m.group(i + 3),
                mine["E"][prior]["cut6000"][key][i], alt=mine["E"][prior]["full"][key][i])
    m = re.search(r"taking N up to 2\^20000 instead of 2\^6000 changes it by a relative (\S+)\)", ln)
    if m:
        chk("E", f"{prior} prior, log-backward sum: relative change 2^6000 -> 2^20000", m.group(1),
            mine["E"][prior]["logback"]["rel_20000_vs_6000"])
        rows[-1][4] += (f"; the whole neglected tail (all N beyond 2^6000) is a relative "
                        f"{mine['E'][prior]['logback']['rel_all_vs_6000']:.1e}")

# 4. Table F, new lines
print("4. Table F, new lines")
eps = None
for ln in section(new, "F"):
    m = re.match(r"\s+eps = (\S+)\s+physical", ln)
    if m:
        eps = m.group(1)
    m = re.match(r"\s+with pointers that use the end \(omega, pen=(\d+)(, 3 modes)?\), middle member of generation 36: (\S+)", ln)
    if m:
        key = f"pen{m.group(1)}" + ("_3modes" if m.group(2) else "")
        chk("F", f"eps={eps}, closed omega pen={m.group(1)}{m.group(2) or ''}, middle member of generation 36",
            m.group(3), mine["F"][eps][key])

# 5. JSON
print("5. tables.json.workingcopy against mine_v2.json")
nj = 0


def cj(where, a, b, tol=1e-11):
    global nj
    nj += 1
    if a != b and abs(a - b) > tol * max(abs(a), abs(b)):
        prob("json " + where, f"mine {a!r} author {b!r}")


for key, row in auth["D"].items():
    if key == "bits_by_mode":
        for c in row:
            for d in row[c]:
                cj(f"D bits {c} {d} uniform", mine["D"]["bits_by_mode"][c][d]["uniform"], row[c][d]["uniform"])
                cj(f"D bits {c} {d} logback", mine["D"]["bits_by_mode"][c][d]["logback"], row[c][d]["logback"])
        continue
    for lab in row:
        cj(f"D {key} {lab}", mine["D"][key][lab], row[lab])
for c in ("delta", "omega"):
    for lab, row in auth["E"][c].items():
        if lab == "logback_truncation_rel":
            cj(f"E {c} {lab}", mine["E"][c]["logback"]["rel_20000_vs_6000"], row, 1e-6)
        elif lab.startswith("mode_shares"):
            for i in range(4):
                cj(f"E {c} {lab}[{i}]", mine["E"][c]["cut6000"][lab][i], row[i])
        else:
            for col in row:
                cj(f"E {c} {lab} {col}", mine["E"][c]["cut6000"][lab][col], row[col], 1e-9 if col == "ssa" else 1e-11)
for e in auth["F"]:
    for k, v in auth["F"][e].items():
        if k.startswith("closed_omega_"):
            cj(f"F {e} {k}", mine["F"][e][k.replace("closed_omega_", "")], v, 1e-10)
print(f"   {nj} numbers compared")

with open(os.path.join(HERE, "compare_v2_rows.md"), "w") as fh:
    fh.write("| table | quantity | mine | tables.out (working copy, 10:28 UTC) | status |\n|---|---|---|---|---|\n")
    for t, q, v, o, s in rows:
        fh.write(f"| {t} | {q} | {v:.7g} | {o} | {s} |\n")
print(f"\n{count} printed numbers compared; rows written to compare_v2_rows.md")
print(f"TOTAL mismatches: {len(problems)}")
for a, b in problems:
    print("  -", a, "::", b)
