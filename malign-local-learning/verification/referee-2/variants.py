"""Referee 2: the "Variants" paragraph after Lemma 1 and the "Sequence form" paragraph after
Theorem 1 of note.md (revised version), tested with the referee's own implementation.

Uses rg.py and stage.py of ../referee-1 (written from the note's definitions; they do not
import the note's code).  Nothing here imports code/growth.py.

Parts
  threshold   Definition 1 with "lowers the error by at least theta".  k = 3: every reachable
              stage of every run on all 6560 data sets, theta = 2, 3, 4, leap 3, full and unate
              basis.  k = 3 and k = 4: uniform runs with Theorem 1 checked on every Gamma_t.
  weights,    err counts observations; a data point carries n0 observations of label 0 and n1
  noisy       of label 1 (n0 + n1 >= 1).  Two families: weights only (one label per point,
              weight 1..5; part "weights") and noisy labels (0..3 observations of each label;
              part "noisy"; part "noisy_leap2" has more data sets at leap 2).  k = 3: every
              reachable stage at leap 3, up to 3000 states per
              data set (300 with noisy labels; data sets that have more are counted as
              truncated).  k = 3, 4: uniform runs with Theorem 1.
  fresh_k2    fresh data at each stage, k = 2, exhaustive: every sequence of data sets (any
              labels, not one fixed world) and every admissible block, leap 3, until no state
              is new.
  fresh       fresh data, k = 3 (leap 3) and k = 4 (leap 2 and 3), uniform runs; batches small
              enough to have frozen inputs; one fixed world, or arbitrary labels per stage.
  weaker      fresh data with a weaker improvement condition (five ways of dropping part of
              the comparison set): does Lemma 1 survive?  It should not.
  sequence    data = the first N terms of a sequence indexed by binary digits.

In every part "violations" counts failures of Lemma 1 (a), (b), (c) or Lemma 2 (i)-(iii) for
an admissible block (relative to the data of its stage), of the claim in the proof of
Lemma 1 where it is asserted, and of Theorem 1 (a), (b), (c) for a circuit (relative to the
data named in the part).

Usage: python3 variants.py <part> [out.json]
"""
import json
import os
import random
import sys
import time
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "referee-1"))

from rg import ALL16, UNATE14, Toy                                     # noqa: E402
from stage import (check_stage, check_theorem1, count_blocks, expand,   # noqa: E402
                   grouped_admissible, sample_block)
from run_lemmas import distinct_datasets                               # noqa: E402


class WToy(Toy):
    """Data with n0[u] observations of label 0 and n1[u] of label 1 at the data point u.
    err(h) = number of observations that h gets wrong."""

    def __init__(self, k, counts):
        pts = [u for u, (a, b) in counts.items() if a + b > 0]
        super().__init__(k, pts, 0)
        self.n0 = [counts.get(u, (0, 0))[0] for u in range(self.N)]
        self.n1 = [counts.get(u, (0, 0))[1] for u in range(self.N)]
        self.total = sum(self.n0) + sum(self.n1)
        self._cache = {}

    def err(self, t):
        key = t & self.dmask
        e = self._cache.get(key)
        if e is None:
            e = 0
            for u in self.I:
                e += self.n0[u] if (key >> u) & 1 else self.n1[u]
            self._cache[key] = e
        return e


def claim_fails(T, W, L):
    """The claim in the proof of Lemma 1: every constant, wire and negated wire has error >= L."""
    for t in [0, T.FULL] + list(W):
        if T.err(t) < L or T.err(t ^ T.FULL) < L:
            return True
    return False


def add(tot, res):
    for key, v in res.items():
        if isinstance(v, dict):
            d = tot.setdefault(key, {})
            for a, b in v.items():
                d[str(a)] = d.get(str(a), 0) + b
        elif isinstance(v, list):
            tot.setdefault(key, [])
            tot[key] += v
        elif key.startswith("max_"):
            tot[key] = max(tot.get(key, 0), v)
        else:
            tot[key] = tot.get(key, 0) + v


def finish(tot, t0):
    tot["violations"] = len(tot.get("viol", []))
    tot["viol"] = [repr(v)[:300] for v in tot.get("viol", [])[:5]]
    tot["seconds"] = round(time.time() - t0, 1)
    return tot


# ----------------------------------------------------------------- exhaustive exploration
def explore(T, leap, tables, theta, max_states=None):
    """Every stage that any run can reach (Definition 1 with threshold theta; theta = 1 is the
    note's Definition 1).  States are deduplicated by (multiset of gate functions on I, L).
    With max_states the exploration of one data set stops after that many states (depth
    first), and the data set is counted as truncated."""
    L0, _ = T.best_trivial()
    seen = set()
    stack = [((), L0)]
    res = {"states": 0, "stages": 0, "blocks": 0, "len": {1: 0, 2: 0, 3: 0}, "stuck_states": 0,
           "fit_states": 0, "viol": [], "max_gates": 0, "data_sets_truncated": 0}
    while stack:
        key = stack.pop()
        if key in seen:
            continue
        if max_states is not None and res["states"] >= max_states:
            res["data_sets_truncated"] = 1
            break
        seen.add(key)
        gt, L = key
        res["states"] += 1
        res["max_gates"] = max(res["max_gates"], len(gt))
        W = list(T.X) + list(gt)
        if claim_fails(T, W, L):
            res["viol"].append(("claim", T.I, gt, L))
        if L == 0:
            res["fit_states"] += 1
            continue
        bound = L - theta + 1                    # err <= L - theta  <=>  err < bound
        if bound <= 0:
            res["stuck_states"] += 1
            continue
        m, groups = grouped_admissible(T, W, bound, leap, tables)
        if m == 0:
            res["stuck_states"] += 1
            continue
        res["stages"] += 1
        res["len"][m] += 1
        viol = []
        res["blocks"] += check_stage(T, W, bound, m, groups, tables, viol)
        if viol:
            res["viol"].append((T.I, gt, L, repr(viol[:2])))
        for Rs, ts, C in groups:
            cur = W + list(ts)
            lasts = {T.g(tt, cur[a], cur[b]) & T.dmask for (tt, a, b) in C}
            for tl in lasts:
                e = T.err(tl)
                if e > L - theta:
                    res["viol"].append(("not-improving", T.I, gt, L, e))
                new = tuple(sorted(gt + tuple(t & T.dmask for t in ts) + (tl,)))
                stack.append((new, e))
    return res


def run_theta(T, leap, rng, tables, theta, viol, t1_extra=1):
    """One uniform run with threshold theta; all admissible blocks checked, Theorem 1 on Gamma_t."""
    L0, best = T.best_trivial()
    _, h = rng.choice(best)
    W, gates, L = list(T.X), [], L0
    res = {"runs": 1, "stages": 0, "blocks": 0, "len": {1: 0, 2: 0, 3: 0}, "stuck": 0, "fit": 0,
           "gates": 0, "t1_circuits": 0, "off": 0, "P": 0, "C": 0}
    while L > 0:
        bound = L - theta + 1
        if bound <= 0:
            break
        m, groups = grouped_admissible(T, W, bound, leap, tables)
        if m == 0:
            break
        res["stages"] += 1
        res["len"][m] += 1
        res["blocks"] += check_stage(T, W, bound, m, groups, tables, viol)
        for _ in range(t1_extra):
            check_theorem1(T, gates + list(sample_block(groups, rng)), viol, rng)
            res["t1_circuits"] += 1
        blk = sample_block(groups, rng)
        W = T.extend(W, blk)
        gates = gates + list(blk)
        h = W[-1]
        L = T.err(h)
        if claim_fails(T, W, L):
            viol.append(("claim", T.I, gates, L))
    t1 = check_theorem1(T, gates, viol, rng)
    res["t1_circuits"] += 1
    for key in ("off", "P", "C"):
        res[key] += t1[key]
    for fz in T.frozen:
        if T.depends_on(h, fz):
            viol.append(("T1c-hypothesis", fz))
    res["stuck" if L > 0 else "fit"] += 1
    res["gates"] += len(gates)
    return res


# ------------------------------------------------------------------------------ threshold
def w_thr_states(job):
    (k, pts, target), leap, basis, theta = job
    return explore(Toy(k, pts, target), leap, ALL16 if basis == "full" else UNATE14, theta)


def w_thr_runs(job):
    (k, pts, target), leap, basis, theta, runs, seed = job
    T = Toy(k, pts, target)
    rng = random.Random(seed)
    tot = {}
    for _ in range(runs):
        viol = []
        add(tot, run_theta(T, leap, rng, ALL16 if basis == "full" else UNATE14, theta, viol))
        if viol:
            tot.setdefault("viol", []).append((job[0], repr(viol[:2])))
    return tot


def random_sets(k, n, lo, hi, seed):
    rng = random.Random(seed)
    out = []
    for _ in range(n):
        pts = rng.sample(range(1 << k), rng.randint(lo, hi))
        out.append((k, tuple(sorted(pts)), rng.getrandbits(1 << k)))
    return out


def pooled(fn, jobs, chunk=8):
    tot = {}
    with Pool(4) as p:
        for r in p.imap_unordered(fn, jobs, chunksize=chunk):
            add(tot, r)
    return tot


def do_threshold():
    out = {}
    d3 = distinct_datasets(3)
    for theta in (2, 3, 4):
        for basis in ("full", "unate"):
            t0 = time.time()
            tot = pooled(w_thr_states, [(d, 3, basis, theta) for d in d3], 16)
            tot["data_sets"] = len(d3)
            out["k3_every_reachable_stage_leap3_%s_theta%d" % (basis, theta)] = finish(tot, t0)
            print(theta, basis, json.dumps(tot), flush=True)
    for theta in (2, 3):
        t0 = time.time()
        tot = pooled(w_thr_runs, [(d, 3, "full", theta, 3, 1000 + i) for i, d in enumerate(d3)], 16)
        out["k3_runs_with_theorem1_leap3_theta%d" % theta] = finish(tot, t0)
        print("k3 runs", theta, json.dumps(tot), flush=True)
    s4 = random_sets(4, 6000, 6, 16, 901)
    for theta in (2, 3):
        t0 = time.time()
        tot = pooled(w_thr_runs, [(d, 2, "full", theta, 1, 2000 + i) for i, d in enumerate(s4)])
        out["k4_runs_with_theorem1_leap2_theta%d" % theta] = finish(tot, t0)
        print("k4 leap2", theta, json.dumps(tot), flush=True)
    t0 = time.time()
    tot = pooled(w_thr_runs, [(d, 3, "full", 2, 1, 3000 + i) for i, d in enumerate(s4[:1000])], 4)
    out["k4_runs_with_theorem1_leap3_theta2"] = finish(tot, t0)
    print("k4 leap3", json.dumps(tot), flush=True)
    return out


# -------------------------------------------------------------------------------- weights
def random_counts(k, rng, noisy, lo, hi):
    pts = rng.sample(range(1 << k), rng.randint(lo, hi))
    counts = {}
    for u in pts:
        if noisy:
            a, b = rng.randint(0, 3), rng.randint(0, 3)
            if a + b == 0:
                a, b = (1, 0) if rng.random() < 0.5 else (0, 1)
        else:
            w = rng.randint(1, 5)
            a, b = (w, 0) if rng.random() < 0.5 else (0, w)
        counts[u] = (a, b)
    return counts


def w_wt_states(job):
    k, counts, leap, basis, theta, cap = job
    T = WToy(k, counts)
    r = explore(T, leap, ALL16 if basis == "full" else UNATE14, theta, max_states=cap)
    conflict = any(T.n0[u] and T.n1[u] for u in T.I)
    r["data_sets_with_conflicting_observations"] = int(conflict)
    r["fit_states_on_data_with_conflict"] = r["fit_states"] if conflict else 0
    return r


def w_wt_runs(job):
    k, counts, leap, basis, theta, seed = job
    T = WToy(k, counts)
    rng = random.Random(seed)
    viol = []
    r = run_theta(T, leap, rng, ALL16 if basis == "full" else UNATE14, theta, viol)
    if viol:
        r["viol"] = [(sorted(counts.items()), repr(viol[:2]))]
    return r


def do_weights(noisy_family=False):
    out = {}
    for noisy in (noisy_family,):
        rng = random.Random(78 if noisy else 77)
        name = "noisy_labels" if noisy else "weights_only"
        sets3 = [random_counts(3, rng, noisy, 3, 8) for _ in range(5000)]
        # With noisy labels almost every data set has conflicting observations, so every run
        # ends stuck, and a stuck state costs a full search at the leap: smaller sizes.
        n_full, n_unate, cap, n3, n4, n4b = ((400, 100, 300, 2000, 1000, 24) if noisy
                                             else (1500, 300, 3000, 5000, 3000, 500))
        for basis in ("full", "unate"):
            t0 = time.time()
            use = sets3[:n_full] if basis == "full" else sets3[:n_unate]
            tot = pooled(w_wt_states, [(3, c, 3, basis, 1, cap) for c in use], 16)
            tot["data_sets"] = len(use)
            tot["cap_states_per_data_set"] = cap
            out["k3_every_reachable_stage_leap3_%s_%s" % (basis, name)] = finish(tot, t0)
            print(name, basis, json.dumps(tot), flush=True)
        t0 = time.time()
        tot = pooled(w_wt_states, [(3, c, 3, "full", 2, cap) for c in sets3[:n_full]], 16)
        tot["data_sets"] = n_full
        tot["cap_states_per_data_set"] = cap
        out["k3_every_reachable_stage_leap3_full_%s_with_threshold_2" % name] = finish(tot, t0)
        print(name, "theta 2", json.dumps(tot), flush=True)
        t0 = time.time()
        tot = pooled(w_wt_runs, [(3, c, 3, "full", 1, 500 + i) for i, c in enumerate(sets3[:n3])], 16)
        out["k3_runs_with_theorem1_leap3_%s" % name] = finish(tot, t0)
        print(name, "k3 runs", json.dumps(tot), flush=True)
        sets4 = [random_counts(4, rng, noisy, 5, 16) for _ in range(3000)]
        t0 = time.time()
        tot = pooled(w_wt_runs, [(4, c, 2, "full", 1, 700 + i) for i, c in enumerate(sets4[:n4])])
        out["k4_runs_with_theorem1_leap2_%s" % name] = finish(tot, t0)
        print(name, "k4 leap2", json.dumps(tot), flush=True)
        t0 = time.time()
        tot = pooled(w_wt_runs, [(4, c, 3, "full", 1, 900 + i) for i, c in enumerate(sets4[:n4b])], 4)
        out["k4_runs_with_theorem1_leap3_%s" % name] = finish(tot, t0)
        print(name, "k4 leap3", json.dumps(tot), flush=True)
    return out


# ----------------------------------------------------------------------------- fresh data
def comparison_set(T, X, W, hyp, mode):
    """The functions a block's last gate must beat strictly on the data of the stage.
    mode 'note' is the note's condition; the others drop part of it."""
    F = T.FULL
    gates = W[len(X):]
    if mode == "note":
        return [0, F] + [t for w in W for t in (w, w ^ F)]
    if mode == "current_hypothesis_only":
        return [hyp]
    if mode == "no_negations":
        return [0, F] + list(W)
    if mode == "no_constants":
        return [t for w in W for t in (w, w ^ F)]
    if mode == "no_inputs":
        return [0, F] + [t for w in gates for t in (w, w ^ F)]
    if mode == "only_trivial_and_last_gate":
        last = gates[-1:] if gates else []
        return [0, F] + [t for w in list(X) + last for t in (w, w ^ F)]
    raise ValueError(mode)


def lean_violations(TU, X, gates):
    """Is the circuit lean on the data points of TU?  List of (gate index, what)."""
    W = list(X)
    bad = []
    for i, (tt, a, b) in enumerate(gates):
        t = TU.g(tt, W[a], W[b])
        if TU.silent(t):
            bad.append((i, "silent"))
        if any(TU.repeats(t, w) for w in W):
            bad.append((i, "repeats"))
        W.append(t)
    return bad


def fresh_run(k, datasets, leap, rng, mode="note", tables=ALL16, t1=True):
    """datasets: list of (points, target).  Stage t uses datasets[t-1]."""
    base = Toy(k, range(1 << k), 0)
    X = list(base.X)
    W, gates = list(X), []
    hyp = None
    union = set()
    res = {"runs": 1, "stages_offered": 0, "stages": 0, "blocks": 0, "len": {1: 0, 2: 0, 3: 0},
           "stages_with_a_frozen_input": 0, "stages_with_two_inputs_that_repeat": 0,
           "gates": 0, "t1_circuits": 0, "viol": [],
           "stages_where_an_older_gate_is_silent_on_the_new_data": 0,
           "stages_where_an_older_gate_repeats_an_earlier_wire_on_the_new_data": 0,
           "final_circuits_not_lean_on_the_last_data_alone": 0,
           "final_circuits_not_lean_on_the_union": 0, "final_circuits_with_gates": 0,
           "final_gates_reading_an_input_frozen_on_the_union": 0,
           "weak_stages_with_a_bad_block": 0, "example": []}
    last_T = None
    for (pts, target) in datasets:
        T = Toy(k, pts, target)
        res["stages_offered"] += 1
        union |= set(pts)
        if hyp is None:                       # h0 on the first data: a best trivial hypothesis
            hyp = rng.choice(T.best_trivial()[1])[1]
        cmp_set = comparison_set(T, X, W, hyp, mode)
        L = min(T.err(t) for t in cmp_set)
        if L == 0:
            continue
        m, groups = grouped_admissible(T, W, L, leap, tables)
        if m == 0:
            continue
        res["stages"] += 1
        res["len"][m] += 1
        res["stages_with_a_frozen_input"] += bool(T.frozen)
        res["stages_with_two_inputs_that_repeat"] += any(
            T.repeats(X[i], X[j]) for i in range(k) for j in range(i))
        if gates:
            old = lean_violations(T, X, gates)
            res["stages_where_an_older_gate_is_silent_on_the_new_data"] += any(
                w == "silent" for _, w in old)
            res["stages_where_an_older_gate_repeats_an_earlier_wire_on_the_new_data"] += any(
                w == "repeats" for _, w in old)
        viol = []
        res["blocks"] += check_stage(T, W, L, m, groups, tables, viol)
        if viol:
            if mode == "note":
                res["viol"].append((pts, target, gates, repr(viol[:2])))
            else:
                res["weak_stages_with_a_bad_block"] += 1
                if not res["example"]:
                    res["example"].append({"stage_data_points": list(pts),
                                           "labels": [(target >> u) & 1 for u in pts],
                                           "gates_before": [list(g) for g in gates],
                                           "bound": L, "first_violations": repr(viol[:2])})
        blk = sample_block(groups, rng)
        W = T.extend(W, blk)
        gates = gates + list(blk)
        hyp = W[-1]
        last_T = T
        if mode == "note":
            TU = Toy(k, sorted(union), 0)
            bad = lean_violations(TU, X, gates)
            if bad:
                res["viol"].append(("not-lean-on-union", sorted(union), gates, bad))
            if t1:
                v2 = []
                check_theorem1(TU, gates, v2, rng)
                res["t1_circuits"] += 1
                if v2:
                    res["viol"].append(("theorem1-on-union", sorted(union), gates, repr(v2[:2])))
    res["gates"] = len(gates)
    if gates:
        res["final_circuits_with_gates"] = 1
        TU = Toy(k, sorted(union), 0)
        res["final_circuits_not_lean_on_the_union"] = int(bool(lean_violations(TU, X, gates)))
        res["final_circuits_not_lean_on_the_last_data_alone"] = int(
            bool(lean_violations(last_T, X, gates)))
        res["final_gates_reading_an_input_frozen_on_the_union"] = sum(
            1 for (tt, a, b) in gates if a in TU.frozen or b in TU.frozen)
    return res


def fresh_data(k, rng, stages, lo, hi, fixed_world):
    world = rng.getrandbits(1 << k)
    out = []
    for _ in range(stages):
        pts = tuple(sorted(rng.sample(range(1 << k), rng.randint(lo, hi))))
        out.append((pts, world if fixed_world else rng.getrandbits(1 << k)))
    return out


def w_fresh(job):
    k, leap, stages, lo, hi, fixed, mode, n, seed = job
    rng = random.Random(seed)
    tot = {}
    for _ in range(n):
        add(tot, fresh_run(k, fresh_data(k, rng, stages, lo, hi, fixed), leap, rng, mode))
    return tot


def do_fresh():
    out = {}
    fams = [("k3_leap3_one_world_batches_of_3_to_5", 3, 3, 6, 3, 5, True, 40000),
            ("k3_leap3_one_world_batches_of_3_to_8", 3, 3, 6, 3, 8, True, 20000),
            ("k3_leap3_any_labels_batches_of_3_to_8", 3, 3, 6, 3, 8, False, 20000),
            ("k4_leap2_one_world_batches_of_3_to_8", 4, 2, 6, 3, 8, True, 6000),
            ("k4_leap2_any_labels_batches_of_3_to_16", 4, 2, 6, 3, 16, False, 4000),
            ("k4_leap3_one_world_batches_of_4_to_10", 4, 3, 5, 4, 10, True, 400)]
    for name, k, leap, stages, lo, hi, fixed, n in fams:
        t0 = time.time()
        per = 50 if leap == 2 or k == 3 else 5
        jobs = [(k, leap, stages, lo, hi, fixed, "note", per, 10 * i + k) for i in range(n // per)]
        tot = pooled(w_fresh, jobs, 2)
        tot.pop("example", None)
        tot.pop("weak_stages_with_a_bad_block", None)
        out[name] = finish(tot, t0)
        print(name, json.dumps(tot), flush=True)
    return out


def do_fresh_k2():
    """k = 2, exhaustive.  A state is (gate list, union of the data so far).  From every state,
    every data set (80 of them: I nonempty, any labels) and every admissible block (leap 3)."""
    t0 = time.time()
    k = 2
    base = Toy(k, range(4), 0)
    X = list(base.X)
    data = [(pts, target) for (_, pts, target) in distinct_datasets(2)]
    seen = set()
    stack = [((), 0)]
    res = {"data_sets_per_stage": len(data), "states": 0, "stages": 0, "blocks": 0,
           "len": {1: 0, 2: 0, 3: 0}, "max_gates": 0, "circuits_checked_for_theorem1": 0,
           "viol": [], "states_not_lean_on_their_union": 0,
           "stages_with_a_frozen_input": 0}
    while stack:
        gates, um = stack.pop()
        W = base.rebuild(list(gates))
        key = (tuple(W[k:]), um)
        if key in seen:
            continue
        seen.add(key)
        res["states"] += 1
        res["max_gates"] = max(res["max_gates"], len(gates))
        for (pts, target) in data:
            T = Toy(k, pts, target)
            L = min(T.err(t) for t in comparison_set(T, X, W, None, "note"))
            if L == 0:
                continue
            m, groups = grouped_admissible(T, W, L, 3, ALL16)
            if m == 0:
                continue
            res["stages"] += 1
            res["len"][m] += 1
            res["stages_with_a_frozen_input"] += bool(T.frozen)
            viol = []
            res["blocks"] += check_stage(T, W, L, m, groups, ALL16, viol)
            if viol:
                res["viol"].append((gates, pts, target, repr(viol[:2])))
            um2 = um | T.dmask
            TU = Toy(k, [u for u in range(4) if (um2 >> u) & 1], 0)
            for blk in expand(groups):
                g2 = gates + tuple(blk)
                bad = lean_violations(TU, X, g2)
                if bad:
                    res["states_not_lean_on_their_union"] += 1
                    res["viol"].append(("not-lean-on-union", g2, um2, bad))
                v2 = []
                check_theorem1(TU, list(g2), v2)
                res["circuits_checked_for_theorem1"] += 1
                if v2:
                    res["viol"].append(("theorem1", g2, um2, repr(v2[:2])))
                stack.append((g2, um2))
    return finish(res, t0)


def do_weaker():
    out = {}
    for mode in ("note", "current_hypothesis_only", "no_negations", "no_constants", "no_inputs",
                 "only_trivial_and_last_gate"):
        t0 = time.time()
        rng = random.Random(31)
        tot = {}
        for _ in range(3000):
            add(tot, fresh_run(3, fresh_data(3, rng, 6, 3, 8, True), 2, rng, mode, t1=False))
        keep = {key: tot[key] for key in ("runs", "stages", "blocks", "weak_stages_with_a_bad_block",
                                          "final_circuits_with_gates",
                                          "final_circuits_not_lean_on_the_union")}
        keep["violations_under_the_note_condition"] = len(tot.get("viol", []))
        keep["example"] = tot.get("example", [])[:1]
        keep["seconds"] = round(time.time() - t0, 1)
        out[mode] = keep
        print(mode, json.dumps(keep), flush=True)
    return out


# ------------------------------------------------------------------------------- sequence
def seq_run(k, N, target, leap, rng, viol):
    T = Toy(k, range(N), target)
    L0, best = T.best_trivial()
    _, h = rng.choice(best)
    W, gates, L = list(T.X), [], L0
    res = {"runs": 1, "stages": 0, "blocks": 0, "gates": 0, "fit": 0, "stuck": 0,
           "gates_constant_on_the_past": 0, "dyadic_runs": 0, "dyadic_fit": 0, "dyadic_stuck": 0,
           "dyadic_not_periodic": 0, "dyadic_inputs_of_type_C": 0, "dyadic_gates_reading_a_top_digit": 0,
           "dyadic_fit_runs_not_repeating_the_data": 0,
           "dyadic_stuck_runs_that_do_not_repeat_the_data": 0,
           "nondyadic_runs": 0, "nondyadic_off": 0, "nondyadic_C": 0}
    hyps = [h]
    while L > 0:
        m, groups = grouped_admissible(T, W, L, leap, ALL16)
        if m == 0:
            break
        res["stages"] += 1
        res["blocks"] += check_stage(T, W, L, m, groups, ALL16, viol)
        blk = sample_block(groups, rng)
        W = T.extend(W, blk)
        gates = gates + list(blk)
        h = W[-1]
        hyps.append(h)
        L = T.err(h)
    t1 = check_theorem1(T, gates, viol, rng)
    res["gates"] = len(gates)
    res["fit" if L == 0 else "stuck"] = 1
    res["gates_constant_on_the_past"] = sum(1 for t in W[k:] if T.silent(t))
    if N & (N - 1) == 0:
        mlog = N.bit_length() - 1
        res["dyadic_runs"] = 1
        res["dyadic_fit" if L == 0 else "dyadic_stuck"] = 1
        for ht in hyps:                                   # every h_t, including h_0
            if any(((ht >> n) & 1) != ((ht >> (n % N)) & 1) for n in range(1 << k)):
                res["dyadic_not_periodic"] += 1
        res["dyadic_inputs_of_type_C"] = t1["C"]
        res["dyadic_gates_reading_a_top_digit"] = sum(
            1 for (tt, a, b) in gates if mlog <= a < k or mlog <= b < k)
        repeats_data = all(((h >> n) & 1) == ((target >> (n % N)) & 1) for n in range(1 << k))
        if L == 0:
            res["dyadic_fit_runs_not_repeating_the_data"] = int(not repeats_data)
        else:
            res["dyadic_stuck_runs_that_do_not_repeat_the_data"] = int(not repeats_data)
    else:
        res["nondyadic_runs"] = 1
        res["nondyadic_off"] = t1["off"]
        res["nondyadic_C"] = t1["C"]
    return res


def w_seq(job):
    k, N, leap, targets, seed = job
    rng = random.Random(seed)
    tot = {}
    for tg in targets:
        viol = []
        add(tot, seq_run(k, N, tg, leap, rng, viol))
        if viol:
            tot.setdefault("viol", []).append((k, N, tg, repr(viol[:2])))
    return tot


def w_seq_states(job):
    k, N, target = job
    return explore(Toy(k, range(N), target), 3, ALL16, 1)


def do_sequence():
    out = {}
    # k = 3: every cut and every sequence; every reachable stage (leap 3), and 5 runs each
    t0 = time.time()
    jobs = [(3, N, tg) for N in range(1, 9) for tg in range(1 << N)]
    tot = pooled(w_seq_states, jobs, 8)
    tot["data_sets"] = len(jobs)
    out["k3_every_cut_every_sequence_every_reachable_stage_leap3"] = finish(tot, t0)
    print(json.dumps(tot), flush=True)
    t0 = time.time()
    jobs = [(3, N, 3, [tg] * 5, 17 * N + tg) for N in range(1, 9) for tg in range(1 << N)]
    out["k3_every_cut_every_sequence_5_runs_leap3"] = finish(pooled(w_seq, jobs, 8), t0)
    print(json.dumps(out["k3_every_cut_every_sequence_5_runs_leap3"]), flush=True)
    rng = random.Random(4)
    for name, k, leap, per, cuts in (
            ("k4_every_cut_leap2", 4, 2, 300, range(1, 17)),
            ("k4_every_cut_leap3", 4, 3, 40, range(1, 17)),
            ("k5_every_cut_leap2", 5, 2, 20, range(1, 33)),
            ("k5_dyadic_cuts_leap2", 5, 2, 100, (4, 8, 16)),
            ("k6_dyadic_cuts_leap2", 6, 2, 20, (4, 8, 16))):
        t0 = time.time()
        jobs = []
        for N in cuts:
            tgs = [rng.getrandbits(N) for _ in range(per)]
            for i in range(0, per, 10):
                jobs.append((k, N, leap, tgs[i:i + 10], rng.getrandbits(30)))
        out[name] = finish(pooled(w_seq, jobs, 2), t0)
        print(name, json.dumps(out[name]), flush=True)
    return out


def do_noisy():
    return do_weights(True)


def do_noisy_leap2():
    """Noisy labels at leap 2, where a stuck state is cheap to confirm: more data sets."""
    out = {}
    rng = random.Random(79)
    sets3 = [random_counts(3, rng, True, 3, 8) for _ in range(3000)]
    t0 = time.time()
    tot = pooled(w_wt_states, [(3, c, 2, "full", 1, 3000) for c in sets3], 16)
    tot["data_sets"] = len(sets3)
    tot["cap_states_per_data_set"] = 3000
    out["k3_every_reachable_stage_leap2_full_noisy_labels"] = finish(tot, t0)
    print("noisy leap2 full", json.dumps(tot), flush=True)
    sets4 = [random_counts(4, rng, True, 5, 16) for _ in range(2000)]
    t0 = time.time()
    tot = pooled(w_wt_runs, [(4, c, 2, "full", 1, 1700 + i) for i, c in enumerate(sets4)])
    out["k4_runs_with_theorem1_leap2_noisy_labels_more"] = finish(tot, t0)
    print("noisy k4 leap2", json.dumps(tot), flush=True)
    return out


PARTS = {"threshold": do_threshold, "weights": do_weights, "noisy": do_noisy, "noisy_leap2": do_noisy_leap2,
         "fresh": do_fresh,
         "fresh_k2": do_fresh_k2, "weaker": do_weaker, "sequence": do_sequence}

if __name__ == "__main__":
    part = sys.argv[1]
    res = PARTS[part]()
    if len(sys.argv) > 2:
        with open(sys.argv[2], "w") as f:
            json.dump({part: res}, f, indent=1)
    if part in ("fresh_k2",):
        print(json.dumps(res, indent=1))
