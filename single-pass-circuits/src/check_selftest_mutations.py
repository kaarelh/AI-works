"""Would the self-test of lm_depth2_geom.py notice a plausible error?  (Referee P, finding 9: of 15 errors planted in
the script, the self-test of that time passed with 12.)  Each error below is one replacement in a COPY of the script
in a temporary folder; the copy's --selftest 1 is run and must fail.  The first 15 are referee P's; the rest are
errors in the measures added afterwards.

  python src/check_selftest_mutations.py
"""
import os, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "lm_depth2_geom.py")
U = "u = np.mean([V[(w, q, c_)] for q in L.other[p]], axis=0); u = u / (np.linalg.norm(u) + 1e-30)"
OWN = "own_step={str(c_): float(np.mean(ow[c_]) / (bs[c_] + 1e-30)) for c_ in (0, 1)},"
WITHIN = '(("a, b", (0, 1)), ("a, c", (0, 2)), ("b, c", (1, 2)))'
MUT = {
    "M1 cos_single: open and hidden cells swapped":
        [("cos_single_open=single(op_), cos_single_hidden=single(hd_),", "cos_single_open=single(hd_), cos_single_hidden=single(op_),")],
    "M2 own_step: the whole vector's projection in place of the own form's step": [(OWN, OWN.replace("ow[c_]", "al[c_]"))],
    "M2b own_step: divided by the base at the other value of c": [(OWN, OWN.replace("bs[c_]", "bs[1 - c_]"))],
    "M3 own_part: direction taken from all placements (not held out)": [(U, U.replace("L.other[p]", "L.places"))],
    "M3b own_part: direction taken at the other value of c": [(U, U.replace("V[(w, q, c_)]", "V[(w, q, 1 - c_)]"))],
    "M4 one threshold: forms and placements not centred": [("xs.append(x - x.mean()); ys.append(y[i_])", "xs.append(x); ys.append(y[i_])")],
    "M5 share4: over all 8 states, not at one value of c": [("m = L.cv[i_] == c_\n", "m = np.ones(len(i_), dtype=bool)\n")],
    "M6 one threshold, 'other gate': scores the own gate":
        [('pooled["other gate"] = pool(gfn[fO[0]], gfn[fA[0]])', 'pooled["other gate"] = pool(gfn[fA[0]], gfn[fO[0]])')],
    "M7 word share: sum of squares of D not about its mean":
        [("out.append(0.5 * ss(A - O) / (ss(A) + ss(O) + 1e-30))", "out.append(0.5 * float(((A - O) ** 2).sum()) / (ss(A) + ss(O) + 1e-30))")],
    "M8 line codes, within: 'a, c' and 'b, c' swapped (both functions)": [(WITHIN, '(("a, b", (0, 1)), ("a, c", (1, 2)), ("b, c", (0, 2)))', 2)],
    "M9 same vector in other placements: open and hidden swapped":
        [("cos_other_placement_open=rep(op_), cos_other_placement_hidden=rep(hd_),", "cos_other_placement_open=rep(hd_), cos_other_placement_hidden=rep(op_),")],
    "M10 own form's step of the OR: taken from none to both":
        [('S[("OR", p, c_)] = 0.5 * (h["OR"][0, 1] + h["OR"][1, 0]) - h["OR"][0, 0]', 'S[("OR", p, c_)] = h["OR"][1, 1] - h["OR"][0, 0]')],
    "M11 held-out read-off: direction taken from all placements (own one included)":
        [("for i_ in (L.sel[(f, q)] for q in L.other[p]))", "for i_ in (L.sel[(f, q)] for q in L.places))")],
    "M12 line codes: pairs of placements on the same pair of lines included":
        [("            for q in L.other[p]:\n                for (lp, rp), x in T[p].items():", "            for q in L.places:\n                for (lp, rp), x in T[p].items():")],
    "M13 separation: spread of the whole read-off, not within the classes":
        [("sd = np.sqrt((x1.var() * len(x1) + x0.var() * len(x0)) / len(x))", "sd = x.std()")],
    # errors in the measures added after referee P's report
    "N1 own_len: divided by the base at the other value of c":
        [("own_len={str(c_): float(np.mean([np.linalg.norm(S[(w, p, c_)]) for p in L.places]) / (bs[c_] + 1e-30)) for c_ in (0, 1)},",
          "own_len={str(c_): float(np.mean([np.linalg.norm(S[(w, p, c_)]) for p in L.places]) / (bs[1 - c_] + 1e-30)) for c_ in (0, 1)},")],
    "N2 the other form's step of the OR's vector: taken from none to both":
        [('S2[("OR", p, c_)] = 0.5 * (h["AND"][0, 1] + h["AND"][1, 0]) - h["AND"][0, 0]', 'S2[("OR", p, c_)] = h["AND"][1, 1] - h["AND"][0, 0]')],
    "N3 own_sq_part: divided by the own step's squared length":
        [("S[(w, p, c_)] @ V[(w, p, c_)] / (V[(w, p, c_)] @ V[(w, p, c_)] + 1e-30)", "S[(w, p, c_)] @ V[(w, p, c_)] / (S[(w, p, c_)] @ S[(w, p, c_)] + 1e-30)")],
    "N4 value_form: the single terms' symmetric and antisymmetric parts swapped":
        [('sym, anti = 0.5 * (t["a"] + t["b"]), 0.5 * (t["a"] - t["b"])', 'anti, sym = 0.5 * (t["a"] + t["b"]), 0.5 * (t["a"] - t["b"])')],
    "N5 value_form: the pair term counted with what no value can give":
        [('acc["two_values"] += 2 * sq(sym) + sq(t["ab"]); acc["a_vs_b"] += 2 * sq(anti)', 'acc["two_values"] += 2 * sq(sym); acc["a_vs_b"] += 2 * sq(anti) + sq(t["ab"])')],
    "N6 value_account: the gate's value not centred":
        [("M = np.outer(g - g.mean(), v)", "M = np.outer(g, v)")],
    "N7 value_account: the contrast vector at one value of c only":
        [("v = 0.5 * (V[(w, p, 0)] + V[(w, p, 1)])\n            M = np.outer", "v = V[(w, p, 0)]\n            M = np.outer")],
    "N8 line_codes_fine: the direction not removed":
        [("T0[p] = {(lines[r], r): t[r] - (t[r] @ u) * u for r in range(3)}", "T0[p] = {(lines[r], r): t[r] for r in range(3)}")],
    "N9 line_codes_fine: operand against third input counted as two operands":
        [('            if rp == 2 or rq == 2:\n                return line + "operand and third input"\n', "")],
    "N10 line_codes_fine: the share along the direction taken of the term's length, not its square":
        [("along[r].append(float((t[r] @ u) ** 2 / (t[r] @ t[r] + 1e-30)))", "along[r].append(float(abs(t[r] @ u) / (np.linalg.norm(t[r]) + 1e-30)))")],
}


def run(path):
    env = dict(os.environ, PYTHONPATH=HERE, OPENBLAS_NUM_THREADS="1", OMP_NUM_THREADS="1", MKL_NUM_THREADS="1")
    r = subprocess.run([sys.executable, "-B", path, "--selftest", "1"], capture_output=True, text=True, env=env)
    lines = (r.stdout + r.stderr).strip().split("\n")
    return r.returncode, sum(l.startswith("PASS") for l in lines), [l for l in lines if l.startswith("FAIL")], lines[-1]


def main():
    src = open(SRC).read()
    caught = 0
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, "geom_copy.py")
        open(path, "w").write(src)
        code, n_pass, fails, last = run(path)
        print(f"unchanged copy: exit {code}, {n_pass} PASS, {len(fails)} FAIL")
        assert code == 0 and not fails
        for name, reps in MUT.items():
            s = src
            for old, new, *cnt in reps:
                assert s.count(old) == (cnt[0] if cnt else 1), (name, s.count(old))
                s = s.replace(old, new)
            open(path, "w").write(s)
            code, n_pass, fails, last = run(path)
            hit = code != 0
            caught += hit
            what = (fails[0][6:90] if fails else last[:90]) if hit else ""
            print(f"{'caught    ' if hit else 'NOT CAUGHT'}  {name}: {n_pass} PASS, {len(fails)} FAIL" + (f"   [{what}]" if hit else ""))
    print(f"{caught} of {len(MUT)} planted errors make the self-test fail")
    return caught == len(MUT)


if __name__ == "__main__":
    sys.exit(0 if main() else 1)
