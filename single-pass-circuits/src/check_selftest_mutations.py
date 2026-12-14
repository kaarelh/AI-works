"""Would the self-tests of lm_depth2_geom.py and lm_chat_axis.py notice a plausible error?  (Referee P, finding 9: of
15 errors planted in the first script, the self-test of that time passed with 12.  Referee S, finding 18: of 10 planted
in the second, its self-test of that time passed with 3.  Referee T, finding 12: of 18 planted in the second after it
had been rewritten, the self-test passed with 10.)  Each error below is one replacement in a COPY of the script in a
temporary folder; the copy's --selftest 1 is run and must fail.  For lm_depth2_geom.py the first 15 are referee P's
and the rest are errors in the measures added afterwards.  For lm_chat_axis.py, which was rewritten after referee S's
report, A1 to A8 are mine and are of the kinds referee S planted (a sign, a unit, a test drawn over the wrong set, a
state counted twice); T1 to T10 are the ten that referee T's report names as not noticed, written again from its
description; B1 to B8 are errors in the functions added after that report.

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


AXIS = os.path.join(HERE, "lm_chat_axis.py")
MUT_AXIS = {
    "A1 reports: the sign of the report": [("    sign = lambda i: 2 * int(mid[i]) - 1\n", "    sign = lambda i: 1 - 2 * int(mid[i])\n")],
    "A2 summarise: the exact test's orders drawn across the forms":
        [("        p2, p1, n_orders = perm_exact(odd, yg, fg)\n", "        p2, p1, n_orders = perm_exact(odd, yg, np.zeros(len(odd), int))\n")],
    "A3 combined: the exact test's orders drawn across the forms":
        [("    p2, p1, n_orders = perm_exact(xm, yw, fg)\n", "    p2, p1, n_orders = perm_exact(xm, yw, np.zeros(len(xm), int))\n")],
    "A4 summarise: every entry counted as a state (the error of referee S's finding 1)":
        [("    g = np.arange(len(P)) if g is None else np.asarray(g)\n", "    g = np.arange(len(P))\n")],
    "A5 line_states: the slot kept in the key, which gives 24 states":
        [('    key = [(c["form"], int(L.places[c["place"]][0]), int(L.places[c["place"]][1])) for c in cs]\n',
          '    key = [(c["form"], int(L.places[c["place"]][0]), int(L.places[c["place"]][1]), int(L.places[c["place"]][2])) for c in cs]\n')],
    "A6 combined: the pairs with the operand lines in the other order matched on the same order":
        [("k[1] == k2[2] and k[2] == k2[1]]", "k[1] == k2[1] and k[2] == k2[2]]")],
    "A7 reports: the sign of the answer": [('* (2 * int(truth[c["oo"]]) - 1) for c in cs])', '* (1 - 2 * int(truth[c["oo"]])) for c in cs])')],
    "A8 summarise: a state's report taken from its first entry, not averaged over its two":
        [("        yg = col(y)\n", "        yg = np.array([np.asarray(y)[np.flatnonzero(g == k)[0]] for k in range(g.max() + 1)])\n")],
    "T1 place: the distance from the line with the part along the step left in":
        [("off=float(np.sqrt(max(float(x @ x) - float(x @ s) ** 2 / ss, 0.0) / ss))))", "off=float(np.sqrt(max(float(x @ x), 0.0) / ss))))")],
    "T2 combined: the rows not set to unit spread":
        [("    xm = np.mean([x / np.std(x) for x in xs], axis=0)\n", "    xm = np.mean(xs, axis=0)\n")],
    "T3 combined: the answer's correlation computed from the report":
        [("r_answer_within=corr(xm, aw), r_report_answer_within", "r_answer_within=corr(xm, yw), r_report_answer_within")],
    "T4 combined: the arguments of the partial correlation exchanged":
        [("partial_given_answer=partial(xm, yw, aw),", "partial_given_answer=partial(xm, aw, yw),")],
    "T5 combined: the correlations by form computed from the answer":
        [("r_by_form=[corr(xm[fg == f], yg[fg == f]) for f in (0, 1)]", "r_by_form=[corr(xm[fg == f], yag[fg == f]) for f in (0, 1)]")],
    "T6 summarise: the one-sided value given as the test within a form":
        [("r_by_form=[corr(odd[fg == f], yg[fg == f]) for f in (0, 1)], p_by_form=[b[0] for b in byf])",
          "r_by_form=[corr(odd[fg == f], yg[fg == f]) for f in (0, 1)], p_by_form=[b[1] for b in byf])")],
    "T7 summarise: the length of the open step taken over the entries":
        [('length=mse(col([p["length"] for p in P])),', 'length=mse([p["length"] for p in P]),')],
    "T8 summarise: the other prompts' coordinates by form exchanged between the forms":
        [("rest_by_form=[mse(rest[fg == f]) for f in (0, 1)],", "rest_by_form=[mse(rest[fg == f]) for f in (1, 0)],")],
    "T9 summarise: the rare-value prompts' coordinates by form exchanged between the forms":
        [("odd_by_form=[mse(odd[fg == f]) for f in (0, 1)],", "odd_by_form=[mse(odd[fg == f]) for f in (1, 0)],")],
    "T10 calibrate_axis: the value step's line started from the hidden cell's other prompts only":
        [('            base = (0.5 * (mx["hr"] + mx["or"]), 0.5 * (my["hr"] + my["or"]))\n', '            base = (mx["hr"], my["hr"])\n')],
    "B1 perm_aligned: the layouts of the second form taken in the reverse order":
        [("    idx = np.array([[keys.index((f,) + l) for l in lay] for f in forms])      # [forms, layouts] -> state\n",
          "    idx = np.array([[keys.index((f,) + l) for l in (lay if f == forms[0] else lay[::-1])] for f in forms])\n")],
    "B2 perm_aligned: the one-sided and the two-sided value exchanged":
        [("    return float(np.mean(np.abs(sums) >= abs(s0) - 1e-12)), float(np.mean(sums >= s0 - 1e-12)), int(len(perms))\n",
          "    return float(np.mean(sums >= s0 - 1e-12)), float(np.mean(np.abs(sums) >= abs(s0) - 1e-12)), int(len(perms))\n")],
    "B3 by_state: the error taken over the prompts":
        [("se=float(yy.std(ddof=1) / np.sqrt(len(yy))), right=int((yy > 0).sum()),", "se=float(y[e].std(ddof=1) / np.sqrt(e.sum())), right=int((yy > 0).sum()),")],
    "B4 by_state: the states that are right counted over the prompts":
        [("se=float(yy.std(ddof=1) / np.sqrt(len(yy))), right=int((yy > 0).sum()),", "se=float(yy.std(ddof=1) / np.sqrt(len(yy))), right=int((y[e] > 0).sum()),")],
    "B5 by_state: report against answer over the prompts given as the figure over the states":
        [("r_answer=corr(yy, yag[m]),", "r_answer=corr(y[e], ya[e]),")],
    "B6 pair_signs: a pair of lines counted as agreeing if one of its forms agrees":
        [("    la = [all(agree[n] for n in by[l]) for l in lines]\n", "    la = [any(agree[n] for n in by[l]) for l in lines]\n")],
    "B7 layouts_averaged: one form's values in place of the mean of the forms":
        [("    xm, ym = x[idx].mean(0), y[idx].mean(0)\n", "    xm, ym = x[idx][0], y[idx][0]\n")],
    "B8 by_state: the pairings as sharp as the observed one not counted":
        [("third_p = float(np.mean([share([np.array(q) for q in P_]) >= s0 - 1e-12 for P_ in allp]))", "third_p = float(np.mean([share([np.array(q) for q in P_]) > s0 + 1e-12 for P_ in allp]))")],
}


def run(path):
    env = dict(os.environ, PYTHONPATH=HERE, OPENBLAS_NUM_THREADS="1", OMP_NUM_THREADS="1", MKL_NUM_THREADS="1")
    r = subprocess.run([sys.executable, "-B", path, "--selftest", "1"], capture_output=True, text=True, env=env)
    lines = (r.stdout + r.stderr).strip().split("\n")
    return r.returncode, sum(l.startswith("PASS") for l in lines), [l for l in lines if l.startswith("FAIL")], lines[-1]


def plant(script, mut):
    src = open(script).read()
    caught = 0
    print(f"## {os.path.basename(script)}")
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, "copy_" + os.path.basename(script))
        open(path, "w").write(src)
        code, n_pass, fails, last = run(path)
        print(f"unchanged copy: exit {code}, {n_pass} PASS, {len(fails)} FAIL")
        assert code == 0 and not fails
        for name, reps in mut.items():
            s = src
            for old, new, *cnt in reps:
                assert s.count(old) == (cnt[0] if cnt else 1), (name, s.count(old))
                s = s.replace(old, new)
            open(path, "w").write(s)
            code, n_pass, fails, last = run(path)
            hit = code != 0
            caught += hit
            what = (fails[0][4:].strip()[:84] if fails else last[:90]) if hit else ""
            print(f"{'caught    ' if hit else 'NOT CAUGHT'}  {name}: {n_pass} PASS, {len(fails)} FAIL" + (f"   [{what}]" if hit else ""))
    print(f"{caught} of {len(mut)} planted errors make the self-test fail\n")
    return caught == len(mut)


def main():
    ok = [plant(SRC, MUT), plant(AXIS, MUT_AXIS)]
    return all(ok)


if __name__ == "__main__":
    sys.exit(0 if main() else 1)
