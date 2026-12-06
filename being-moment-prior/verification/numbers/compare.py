"""Referee 2 (numbers): three comparisons.

 1. mine.json (recompute.py)   against  results/tables.json   (numerically)
 2. mine.json                  against  results/tables.out    (digit for digit, in the
                                                               format each number is printed in)
 3. the tables of note.md (Sections 7 and 8)  against  my exact values and tables.out
    (is each number in the note the correct rounding of the exact value?)

Prints a log and writes compare_rows.md, the side-by-side table used in the report.
Reads the three files from git (commit 9f766789); writes nothing outside this directory.
"""
import json
import math
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
COMMIT = "9f766789"      # the version refereed in Part A; results/ and note.md changed afterwards


def committed(path):
    """the file as it is in COMMIT (the working copy was being edited while I refereed)."""
    r = subprocess.run(["git", "show", f"{COMMIT}:being-moment-prior/{path}"], capture_output=True, text=True, cwd=HERE)
    assert r.returncode == 0, r.stderr
    return r.stdout


mine = json.load(open(os.path.join(HERE, "mine.json")))
auth = json.loads(committed("results/tables.json"))
out_lines = committed("results/tables.out").split("\n")
note = committed("note.md").split("\n")
print(f"comparing with results/tables.json, results/tables.out and note.md of commit {COMMIT}")

problems = []        # (where, text)
rows = []            # (table, quantity, mine, tables.out token, note token, status)
n_json = n_out = n_note = 0


def prob(where, text):
    problems.append((where, text))
    print("  *** MISMATCH", where, "::", text)


# ---------------------------------------------------------------- 1. JSON
print("1. mine.json against results/tables.json")


def cmpnum(where, a, b, tol=1e-12):
    global n_json
    n_json += 1
    if a == b:
        return
    if abs(a - b) > tol * max(abs(a), abs(b)):
        prob("json " + where, f"mine {a!r}  author {b!r}  rel.diff {abs(a-b)/max(abs(a),abs(b)):.2e}")


for c in ("gamma", "delta", "omega"):
    for km, ka in (("len_n", "len_n"), ("len_36", "len_floorlog"), ("w1", "w1"), ("first10", "first10"),
                   ("block36", "block36"), ("tail_n", "tail_n")):
        cmpnum(f"A {c} {ka}", mine["A"][c][km], auth["A"][c][ka])
    for N in ("1e3", "1e6", "1e11", "1e20", "1e40", "1e80"):
        for k in ("S", "last_half", "last_1pct", "above_sqrt", "q99", "q999"):
            cmpnum(f"B {c} {N} {k}", float(mine["B"][c][N][k]), auth["B"][c][N][k], 1e-12 if k[0] != "q" else 2e-16)
    cmpnum(f"G {c}", mine["G"][c]["ratio"], auth["G"][c])
for key in auth["C"]:
    for N in auth["C"][key]:
        cmpnum(f"C {key} {N} pointer", mine["C"][key][N]["pointer"], auth["C"][key][N]["pointer"])
        cmpnum(f"C {key} {N} ssa", mine["C"][key][N]["ssa"], auth["C"][key][N]["ssa"])
for key in auth["D"]:
    for N2 in auth["D"][key]:
        cmpnum(f"D {key} {N2}", mine["D"][key][N2], auth["D"][key][N2])
max_ssa_rel = 0.0
for c in ("delta", "omega"):
    for row in auth["E"][c]:
        if row.startswith("mode_shares"):
            for i in range(3):
                cmpnum(f"E {c} {row}[{i}]", mine["E"][c][row][i], auth["E"][c][row][i])
            continue
        for col in auth["E"][c][row]:
            a, b = mine["E"][c][row][col], auth["E"][c][row][col]
            if col == "ssa":
                if a and b:
                    max_ssa_rel = max(max_ssa_rel, abs(a - b) / max(a, b))
                cmpnum(f"E {c} {row} {col}", a, b, 1e-9)     # author: float harmonic sums
            else:
                cmpnum(f"E {c} {row} {col}", a, b)
for eps in auth["F"]:
    for k in ("pointer", "ssa_g10", "ssa_g30", "ssa_limit"):
        cmpnum(f"F {eps} {k}", mine["F"][eps][k], auth["F"][eps][k])
    cmpnum(f"F {eps} ssa_uncond", mine["F"][eps]["ssa_uncond"], auth["F"][eps]["ssa_uncond"], 1e-7)
for N in auth["H"]:
    for c in auth["H"][N]:
        for j in auth["H"][N][c]:
            cmpnum(f"H {N} {c} j={j}", mine["H"][N][c][j], auth["H"][N][c][j])
print(f"  {n_json} numbers compared; largest relative difference in the SSA column of Table E: {max_ssa_rel:.2e}")
print(f"  F ssa_uncond, eps = 1/36: mine {mine['F']['1/36']['ssa_uncond']!r}  author {auth['F']['1/36']['ssa_uncond']!r}"
      "   (author sums 600 generations, I sum 700; (35/36)^600 = 4.6e-8)")

# ---------------------------------------------------------------- 2. tables.out
print("2. mine.json against results/tables.out, in the printed format")


def like(token, value):
    """format `value` the way `token` is formatted."""
    t = token.rstrip(",;)")
    if re.fullmatch(r"-?\d+", t):
        return str(int(round(value)))
    m = re.fullmatch(r"-?\d+\.(\d+)e[+-]\d+", t)
    if m:
        return f"{value:.{len(m.group(1))}e}"
    m = re.fullmatch(r"-?\d+e[+-]\d+", t)
    if m:
        return f"{value:.0e}"
    m = re.fullmatch(r"-?\d+\.(\d+)", t)
    if m:
        return f"{value:.{len(m.group(1))}f}"
    raise ValueError(token)


def chk(table, qty, token, value, record=True):
    global n_out
    n_out += 1
    t = token.rstrip(",;)")
    want = like(t, value)
    ok = want == t
    if not ok:
        prob(f"tables.out {table} {qty}", f"printed {t}, mine gives {want} ({value!r})")
    if record:
        rows.append([table, qty, value, t, "", "ok" if ok else "MISMATCH"])
    return ok


sec = None
code = None
prior = None
for ln in out_lines:
    m = re.match(r"TABLE (\w)\.", ln)
    if m:
        sec = m.group(1)
        continue
    if sec == "A":
        m = re.match(r"\s+(gamma|delta|omega)\s+len\(n\) =\s+(\d+) bits\s+len\(36\) =\s+(\d+) bits\s+w\(1\) = (\S+)\s+"
                     r"mass of ranks 1\.\.10 = (\S+)\s+mass of doubling 36 = (\S+)\s+mass of ranks >= n = (\S+)", ln)
        if m:
            c = m.group(1)
            for qty, tok, key in (("len(n)", 2, "len_n"), ("len(36)", 3, "len_36"), ("w(1)", 4, "w1"),
                                  ("mass of ranks 1..10", 5, "first10"), ("mass of doubling 36", 6, "block36"),
                                  ("mass of ranks >= n", 7, "tail_n")):
                chk("A", f"{c} {qty}", m.group(tok), mine["A"][c][key])
        m = re.search(r"floor\(log2 n\) = (\d+)", ln)
        if m:
            chk("A", "floor(log2 n)", m.group(1), 36)
    elif sec == "B":
        m = re.fullmatch(r"\s+(gamma|delta|omega)", ln)
        if m:
            code = m.group(1)
        m = re.match(r"\s+N = (\S+)\s+last half (\S+)\s+last 1% (\S+)\s+above sqrt\(N\) (\S+)\s+"
                     r"99% of the mass is on ranks <= (\S+)\s+99\.9% <= (\S+)", ln)
        if m:
            N = m.group(1)
            for qty, tok, key in (("last half", 2, "last_half"), ("last 1%", 3, "last_1pct"),
                                  ("above sqrt(N)", 4, "above_sqrt"), ("99% rank", 5, "q99"), ("99.9% rank", 6, "q999")):
                chk("B", f"{code} N={N} {qty}", m.group(tok), float(mine["B"][code][N][key]))
    elif sec == "C":
        m = re.match(r"\s+n0 = (\S+)\s+(gamma|delta|omega)", ln)
        if m:
            key = f"{m.group(1)}|{m.group(2)}"
            for N, p, s in re.findall(r"N=(1e\d+): (\S+) \(SSA (\S+)\)", ln):
                chk("C", f"n0={m.group(1)} {m.group(2)} N={N}", p, mine["C"][key][N]["pointer"])
                chk("C", f"n0={m.group(1)} {m.group(2)} N={N} SSA", s, mine["C"][key][N]["ssa"])
    elif sec == "D":
        labs = ("10n", "1e3 n", "1e40", "1e80")
        m = re.match(r"\s+SSA\s+(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s*$", ln)
        if m:
            for i, lab in enumerate(labs):
                chk("D", f"SSA N2={lab}", m.group(i + 1), mine["D"]["SSA"][lab])
        m = re.match(r"\s+closed (\w+) pen=(\d+)\s+(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s+\((\S+) bits at most\)", ln)
        if m:
            key = f"{m.group(1)}|pen{m.group(2)}"
            for i, lab in enumerate(labs):
                chk("D", f"closed {m.group(1)} pen={m.group(2)} N2={lab}", m.group(i + 3), mine["D"][key][lab])
            chk("D", f"closed {m.group(1)} pen={m.group(2)} bits at most", m.group(7), mine["D"][key]["bits"])
        m = re.search(r"delta: (\d+), omega: (\d+)", ln)
        if m and "saving" in ln:
            chk("D", "saving delta", m.group(1), mine["D"]["saving"]["delta"])
            chk("D", "saving omega", m.group(2), mine["D"]["saving"]["omega"])
    elif sec == "E":
        m = re.match(r"\s+world prior: (\w+)\s+\(prior mass of N >= n: (\S+)\)", ln)
        if m:
            prior = m.group(1)
            chk("E", f"{prior} prior mass of N >= n", m.group(2), mine["E"][prior]["prior_mass_N_ge_n"])
        m = re.match(r"\s+(N [=<] .*?)\s{2,}(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s*$", ln)
        if m:
            lab = m.group(1).strip()
            for i, col in enumerate(("ssa", "open", "closed_pen1", "closed_pen10", "closed_pen20", "closed_pen40")):
                chk("E", f"{prior} prior, {lab}, {col}", m.group(i + 2), mine["E"][prior][lab][col])
        m = re.match(r"\s+closed pen=(\d+): share .*: (\S+), (\S+), (\S+)", ln)
        if m:
            for i, md in enumerate(("forward", "uniform", "backward")):
                chk("E", f"{prior} prior, pen={m.group(1)}, mode share {md}", m.group(i + 2),
                    mine["E"][prior][f"mode_shares_pen{m.group(1)}"][i])
    elif sec == "G":
        if "ratio of the pointer masses" in ln:
            for c, v in re.findall(r"(gamma|delta|omega): (\S+)", ln):
                chk("G", f"{c} S(1e24)/S(1e12)", v, mine["G"][c]["ratio"])
        if "relative to a world of one being" in ln:
            for c, v in re.findall(r"(gamma|delta|omega): (\S+)", ln):
                chk("G", f"{c} S(1e24)/S(1)", v, mine["G"][c]["vs_one"])
    elif sec == "F":
        m = re.match(r"\s+eps = (\S+)\s+physical chance (\S+)\s+pointer prior (\S+)\s+SSA given generation 10: (\S+), "
                     r"generation 30: (\S+) \(limit \(1\+eps\)/2 = (\S+)\)\s+SSA unconditional (\S+)\s+expected number of beings: (\S+)", ln)
        if m:
            eps = m.group(1)
            for qty, tok, key in (("physical chance", 2, "physical"), ("pointer prior", 3, "pointer"),
                                  ("SSA generation 10", 4, "ssa_g10"), ("SSA generation 30", 5, "ssa_g30"),
                                  ("SSA limit", 6, "ssa_limit"), ("SSA unconditional", 7, "ssa_uncond")):
                chk("F", f"eps={eps} {qty}", m.group(tok), mine["F"][eps][key])
            if m.group(8) != "infinite":
                prob("tables.out F", f"eps={eps}: expected number of beings printed {m.group(8)}")
    elif sec == "H":
        m = re.match(r"\s+N = (\S+)\s+(delta|omega)", ln)
        if m:
            for j, v in re.findall(r"j=(\d+): (\S+)", ln):
                chk("H", f"N={m.group(1)} {m.group(2)} j={j}", v, mine["H"][m.group(1)][m.group(2)][j])
print(f"  {n_out} printed numbers compared")

# ---------------------------------------------------------------- 3. note.md
print("3. tables of note.md against the exact values")
MINUS = "−"


def parse_note_number(tok):
    """return (value, unit of the last digit shown) or None."""
    t = tok.strip().replace(MINUS, "-").replace(",", "")
    m = re.fullmatch(r"(\d+)(?:\.(\d+))?·10\^(-?\d+)", t)
    if m:
        d = len(m.group(2) or "")
        ex = int(m.group(3))
        return float(f"{m.group(1)}.{m.group(2) or '0'}e{ex}"), 10.0 ** (ex - d)
    m = re.fullmatch(r"(\d+)(?:\.(\d+))?", t)
    if m:
        d = len(m.group(2) or "")
        return float(t), 10.0 ** (-d)
    return None


def find_row(table, qty):
    for r in rows:
        if r[0] == table and r[1] == qty:
            return r
    return None


def chk_note(table, qty, tok, value, where, outkey=None):
    """Is the note's token the correct rounding of the exact value?"""
    global n_note
    n_note += 1
    pv = parse_note_number(tok)
    if pv is None:
        prob(f"note {where}", f"cannot parse {tok!r}")
        return
    v, u = pv
    err = abs(v - value)
    # exact ties (e.g. 1025.5 -> 1026) are accepted either way
    ok = err <= u / 2 * (1 + 1e-9)
    status = "ok" if ok else f"NOTE WRONG by {err / u:.2f} units of the last digit"
    r = find_row(table, outkey or qty)
    if r is not None:
        r[4] = tok.strip()
        if not ok:
            r[5] = (r[5] + "; " if r[5] != "ok" else "") + "note: " + status
    else:
        rows.append([table, qty, value, "", tok.strip(), status if ok else "note: " + status])
    if not ok:
        prob(f"note {where}", f"{qty}: note has {tok.strip()}, exact value {value:.6g} (correct rounding "
             f"{'%.*f' % (max(0, -int(round(math.log10(u)))), value) if u < 1 and value > 1e-3 else '%.6g' % value})")


def tables_in_note():
    blocks, cur = [], []
    for i, ln in enumerate(note):
        if ln.startswith("|"):
            cur.append((i + 1, [c.strip() for c in ln.strip().strip("|").split("|")]))
        elif cur:
            blocks.append(cur)
            cur = []
    return blocks


N_LAB = {"10^3": "1e3", "10^6": "1e6", "10^11": "1e11", "10^12": "1e12", "10^20": "1e20", "10^40": "1e40", "10^80": "1e80"}
found = set()
for blk in tables_in_note():
    head = " | ".join(blk[0][1])
    body = blk[2:]
    if "physical chance" in head:
        found.add("F")
        for line, cells in body:
            eps = cells[0]
            chk_note("F", f"eps={eps} physical chance", cells[1], mine["F"][eps]["physical"], f"line {line} (Sec. 7 table)")
            chk_note("F", f"eps={eps} pointer prior", cells[2], mine["F"][eps]["pointer"], f"line {line}")
            chk_note("F", f"eps={eps} SSA generation 10", cells[3], mine["F"][eps]["ssa_g10"], f"line {line}")
            chk_note("F", f"eps={eps} SSA limit", cells[4], mine["F"][eps]["ssa_limit"], f"line {line}")
            if cells[5] != "infinite":
                prob(f"note line {line}", "expected number of beings not 'infinite'")
    elif "length of n" in head:
        found.add("codes")
        for line, cells in body:
            c = cells[0].split()[-1]
            chk_note("A", f"{c} len(n)", cells[3], mine["A"][c]["len_n"], f"line {line} (Sec. 8 code table)")
            chk_note("A", f"{c} len(36)", cells[4], mine["A"][c]["len_36"], f"line {line}")
    elif "last half, delta" in head:
        found.add("B")
        for line, cells in body:
            N = N_LAB[cells[0]]
            w = f"line {line} (Sec. 8, 'How early')"
            chk_note("B", f"delta N={N} last half", cells[1], mine["B"]["delta"][N]["last_half"], w)
            chk_note("B", f"omega N={N} last half", cells[2], mine["B"]["omega"][N]["last_half"], w)
            chk_note("B", f"gamma N={N} last half", cells[3], mine["B"]["gamma"][N]["last_half"], w)
            chk_note("B", f"delta N={N} above sqrt(N)", cells[4], mine["B"]["delta"][N]["above_sqrt"], w)
            chk_note("B", f"omega N={N} above sqrt(N)", cells[5], mine["B"]["omega"][N]["above_sqrt"], w)
            qd, qo = cells[6].split("/")
            chk_note("B", f"delta N={N} 99% rank", qd, float(mine["B"]["delta"][N]["q99"]), w)
            chk_note("B", f"omega N={N} 99% rank", qo, float(mine["B"]["omega"][N]["q99"]), w)
    elif "r > 1/2" in head:
        found.add("H")
        for line, cells in body:
            w = f"line {line} (Sec. 8, 'The fraction')"
            if cells[0] == "SSA":
                for j, tok in zip((1, 3, 10, 20), cells[1:]):
                    chk_note("H", f"SSA j={j}", tok, 1 - 2.0 ** -j, w)
                continue
            m = re.fullmatch(r"N = (\S+), (\w+)", cells[0])
            N, c = N_LAB[m.group(1)], m.group(2)
            for j, tok in zip((1, 3, 10, 20), cells[1:]):
                chk_note("H", f"N={N} {c} j={j}", tok, mine["H"][N][c][str(j)], w)
    elif head.startswith("n₀ | code"):
        found.add("C")
        NL = [N_LAB[h.split("= ")[1]] for h in blk[0][1][2:]]
        for line, cells in body:
            w = f"line {line} (Sec. 8, 'Given that one is not among the first')"
            n0 = {"10^9": "1e+09", "10^10": "1e+10", "5·10^10": "5e+10"}[cells[0]]
            for N, tok in zip(NL, cells[2:]):
                if cells[1] == "SSA":
                    chk_note("C", f"n0={n0} delta N={N} SSA", tok, mine["C"][f"{n0}|delta"][N]["ssa"], w)
                else:
                    chk_note("C", f"n0={n0} {cells[1]} N={N}", tok, mine["C"][f"{n0}|{cells[1]}"][N]["pointer"], w)
    elif "N₂ = 10n" in head:
        found.add("D")
        labs = ("10n", "1e3 n", "1e40", "1e80")
        for line, cells in body:
            w = f"line {line} (Sec. 8, likelihood-ratio table)"
            if cells[0] == "SSA":
                for lab, tok in zip(labs, cells[1:5]):
                    chk_note("D", f"SSA N2={lab}", tok, mine["D"]["SSA"][lab], w)
            elif cells[0].startswith("SIA"):
                for lab, tok in zip(labs, cells[1:5]):
                    chk_note("D", f"SIA/open N2={lab}", tok, 1.0, w)
                chk_note("D", "SIA/open bits", cells[5], 0.0, w)
            else:
                m = re.fullmatch(r"closed, (\w+), pen = (\d+)", cells[0])
                key = f"{m.group(1)}|pen{m.group(2)}"
                for lab, tok in zip(labs, cells[1:5]):
                    chk_note("D", f"closed {m.group(1)} pen={m.group(2)} N2={lab}", tok, mine["D"][key][lab], w)
                chk_note("D", f"closed {m.group(1)} pen={m.group(2)} bits at most", cells[5], mine["D"][key]["bits"], w)
    elif head.startswith("omega prior") or head.startswith("delta prior"):
        prior = head.split()[0]
        found.add("E " + prior)
        cols = ("ssa", "open", "closed_pen1", "closed_pen10", "closed_pen20")
        for line, cells in body:
            w = f"line {line} (Sec. 8, posterior table, {prior} prior)"
            lab = {"N = n (the last being)": "N = n (the last)", "N < n + 1000": "N < n + 1000", "N < 2n": "N < 2n",
                   "N < 10n": "N < 10n", "N < 1000n": "N < 1e3 n", "N < n²": "N < n^2"}[cells[0]]
            for col, tok in zip(cols, cells[1:]):
                chk_note("E", f"{prior} prior, {lab}, {col}", tok, mine["E"][prior][lab][col], w)
print(f"  tables found in note.md: {sorted(found)};  {n_note} numbers checked")
need = {"F", "codes", "B", "H", "C", "D", "E omega", "E delta"}
if found != need:
    prob("note", f"tables not found: {sorted(need - found)}")

# ---------------------------------------------------------------- output
with open(os.path.join(HERE, "compare_rows.md"), "w") as fh:
    fh.write("| table | quantity | mine (exact arithmetic, shown to 7 digits) | tables.out | note.md | status |\n|---|---|---|---|---|---|\n")
    for t, q, v, o, nn, s in rows:
        vs = f"{v:.7g}" if isinstance(v, float) else str(v)
        fh.write(f"| {t} | {q} | {vs} | {o or '–'} | {nn or '–'} | {s} |\n")
print(f"\nrows written to compare_rows.md: {len(rows)}")
print(f"TOTAL mismatches: {len(problems)}")
for wre, txt in problems:
    print("  -", wre, "::", txt)
