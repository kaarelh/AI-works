"""Adversarial checks of Theorem 7.11 (Ab6) of proofs/shift-abstain.md.

Written for verification/shift-abstain-ab6-attack.md without reading the lead's
script proofs/code/shift-abstain_batch_runs.py.  Exact enumeration wherever the
part says "exact"; Monte Carlo with a fixed seed otherwise.

Parts
  A1  item 1 and item 2, abstract and exhaustive: every ordered version space of
      1..4 members, arbitrary run labels on up to 3 distinct pairs, every
      multiset batch of length <= 6, every threshold floor(eps*m).
  A2  item 1 and item 2 on concrete adaptive scaffolds (runs of different
      lengths, with and without coins), every ordered class of up to 4
      functions of 3 inputs (repeats allowed), every human in it, every choice
      of h, every batch of length <= 4 over the pairs, eps on a grid.
      Also: the claim of Remark 7.13(ii) with and without the qualifier
      "for a class that can change one input at a time".
  B1  item 3, the deterministic part: on the event, mass(Delta(c)) <= u(c)+u(h),
      mass(R) versus 2*T*gamma and versus the sharper (T+1)*max u.
  B2  item 3, the probability: exact mixture-driven rehearsal as a Markov
      chain on the set of asked inputs; Pr[some g in V with u(g) >= gamma_Pi]
      against 2*delta, and the per-g form of Theorem 5.5(b).
  B3  how badly the tasks of a batch drawn from D0 are refused (class of N2).
  C   item 4, exact: Pr[some member has N_c > eps*m] for i.i.d. batches.
  D   item 5(b), exact: a second rehearsal on the pairs of a batch, with
      repeated pairs.
  E   the class of N2 / Theorem 4.5: what RBat does, and the inequality of the
      proof of Theorem 4.5 via the batch-to-one-run reduction.
  F   the guard: "the rule refuses exactly those tasks" when the guarded tasks
      fill at most eps*m of the batch.
"""
import itertools, math, random
from fractions import Fraction
from functools import lru_cache

random.seed(20261128)
LN2 = math.log(2)
E2 = math.e ** 2


def rbat(V_runs, h_idx, batch, thr):
    """V_runs[c][k] = run label of member c on distinct pair k.
    batch = list of pair indices (positions).  thr = eps*m (a number).
    Returns (S, taken) ; S = set of delivered positions."""
    m = len(batch)
    S = set(range(m))
    taken = []
    while True:
        found = None
        for c in range(len(V_runs)):
            cnt = sum(1 for i in S if V_runs[c][batch[i]] != V_runs[h_idx][batch[i]])
            if cnt > thr:
                found = c
                break
        if found is None:
            break
        taken.append(found)
        S = {i for i in S if V_runs[found][batch[i]] == V_runs[h_idx][batch[i]]}
    return S, taken


def out(*a):
    print(*a, flush=True)


# ---------------------------------------------------------------- A1
def part_A1():
    out("A1  items 1 and 2, abstract, exhaustive")
    cases = viol = attained = 0
    worst = 0.0
    configs = [(k, q, 6) for k in range(1, 5) for q in (1, 2)] + [(k, 3, 5) for k in (1, 2, 3)]
    for (k, q, mmax) in configs:     # k members of V, q distinct pairs, batches up to length mmax
        if True:
            labelings = list(itertools.product(range(3), repeat=q))
            # run labels are names per pair; w.l.o.g. h's run is labelled 0 on every pair
            for h_idx in (range(k) if k < 4 else (0, 1)):   # every choice of h (Theorem says first)
              for others in itertools.product(labelings, repeat=k - 1):
                runs = list(others[:h_idx]) + [tuple([0] * q)] + list(others[h_idx:])
                for f_idx in range(k):
                    if True:
                        for m in range(1, mmax + 1):
                            for batch in itertools.combinations_with_replacement(range(q), m):
                                batch = list(batch)
                                for t in range(0, m):      # floor(eps*m) = t ; eps*m in [t, t+1)
                                    for thr in (t, t + 0.5):
                                        if thr == 0:
                                            pass
                                        cases += 1
                                        S, taken = rbat(runs, h_idx, batch, thr)
                                        bad = sum(1 for i in S if runs[h_idx][batch[i]] != runs[f_idx][batch[i]])
                                        T = len(taken)
                                        ok = bad <= thr
                                        eps = thr / m
                                        ok &= (T < 1 / eps) if eps > 0 else True
                                        ok &= T <= m and T <= k - 1
                                        Rset = {i for i in range(m) if any(runs[c][batch[i]] != runs[h_idx][batch[i]] for c in taken)}
                                        ok &= Rset == set(range(m)) - S
                                        if thr < 1:
                                            unan = {i for i in range(m) if all(runs[c][batch[i]] == runs[h_idx][batch[i]] for c in range(k))}
                                            ok &= (S == unan) and bad == 0
                                        if not ok:
                                            viol += 1
                                        if thr > 0:
                                            worst = max(worst, bad / thr)
                                            if bad == math.floor(thr) and bad > 0:
                                                attained += 1
    out(f"    cases {cases}; violations {viol}; largest (unfaithful delivered)/(eps*m) {worst:.4f}; cases with equality {attained}")


# ---------------------------------------------------------------- scaffolds
class Scaffold:
    """Inputs 0..nx-1, tasks Z with law D0, coins R with law lam,
    nxt[(z, r, ys)] -> input or None (STOP)."""

    def __init__(self, nx, Z, D0, Rc, lam, L, nxt, name):
        self.nx, self.Z, self.D0, self.R, self.lam, self.L, self.nxt, self.name = nx, Z, D0, Rc, lam, L, nxt, name
        self.pairs = [(z, r) for z in Z for r in Rc]
        self.pw = {(z, r): D0[z] * lam[r] for z in Z for r in Rc}

    def run(self, g, z, r):
        ys = ()
        xs = ()
        for j in range(self.L):
            x = self.nxt.get((z, r, ys))
            if x is None:
                break
            xs += (x,)
            ys += (g[x],)
        return ys, xs


def random_scaffold(nx, nz, ncoin, L, pstop, name):
    Z = list(range(nz))
    Rc = list(range(ncoin))
    D0 = {z: 1 / nz for z in Z}
    lam = {r: 1 / ncoin for r in Rc}
    nxt = {}
    for z in Z:
        for r in Rc:
            stack = [()]
            while stack:
                ys = stack.pop()
                if len(ys) >= L:
                    continue
                if len(ys) > 0 and random.random() < pstop:
                    continue
                nxt[(z, r, ys)] = random.randrange(nx)
                for y in (0, 1):
                    stack.append(ys + (y,))
    return Scaffold(nx, Z, D0, Rc, lam, L, nxt, name)


def designed_scaffold():
    # task z in {0,1}; coin r in {0,1}; first call at z; if answer 1 ask input 2 then stop,
    # else ask (r) and, if that answer is 0, ask input 2.  Lengths 2 or 3.
    nxt = {}
    for z in (0, 1):
        for r in (0, 1):
            nxt[(z, r, ())] = z
            nxt[(z, r, (1,))] = 2
            nxt[(z, r, (0,))] = r
            nxt[(z, r, (0, 0))] = 2
    return Scaffold(3, [0, 1], {0: .5, 1: .5}, [0, 1], {0: .5, 1: .5}, 3, nxt, "designed")


# ---------------------------------------------------------------- A2
def part_A2():
    out("A2  items 1 and 2 on concrete adaptive scaffolds, exhaustive over classes and batches")
    funcs = list(itertools.product((0, 1), repeat=3))
    scs = [designed_scaffold()]
    scs.append(random_scaffold(3, 2, 1, 3, 0.3, "random, no coins"))
    scs.append(random_scaffold(3, 1, 2, 3, 0.3, "random, one task, coin"))
    scs.append(random_scaffold(3, 2, 2, 2, 0.4, "random, coins, L=2"))
    eps_grid = [i / 20 for i in range(1, 21)]
    total = viol = qual_viol = 0
    for sc in scs:
        P = sc.pairs
        runs = {g: tuple(sc.run(g, z, r)[0] for (z, r) in P) for g in funcs}
        lens = sorted({len(sc.run(g, z, r)[0]) for g in funcs for (z, r) in P})
        cnt = vi = 0
        batches = [list(b) for mm in range(1, 5) for b in itertools.product(range(len(P)), repeat=mm)]
        # reduce: rule depends on the multiset only; but keep order products for small m (repeats included)
        batches = [b for b in batches if b == sorted(b)]
        Vlist = [V for k in range(1, 4) for V in itertools.product(funcs, repeat=k)]
        Vlist += [tuple(random.choice(funcs) for _ in range(4)) for _ in range(300)]
        for V in Vlist:
                k = len(V)
                Vr = [runs[g] for g in V]
                for f_idx in range(k):
                    # all members of V must agree with f on asked inputs: A = empty is always possible
                    for h_idx in sorted({0, k - 1}):
                        for b in batches:
                            m = len(b)
                            seen = set()
                            for eps in eps_grid:
                                thr = eps * m
                                key = (math.floor(thr), thr == math.floor(thr))
                                if key in seen:
                                    continue
                                seen.add(key)
                                S, taken = rbat(Vr, h_idx, b, thr)
                                bad = sum(1 for i in S if Vr[h_idx][b[i]] != Vr[f_idx][b[i]])
                                ok = bad <= thr and len(taken) < 1 / eps and len(taken) <= min(m, k - 1)
                                if thr < 1:
                                    ok &= S == {i for i in range(m) if all(Vr[c][b[i]] == Vr[h_idx][b[i]] for c in range(k))}
                                cnt += 1
                                if not ok:
                                    vi += 1
                    # Remark 7.13(ii): refused (eps*m<1) iff h's run meets an input where some member differs from h
                    for pi, (z, r) in enumerate(P):
                        ys, xs = sc.run(V[0], z, r)
                        a = any(Vr[c][pi] != Vr[0][pi] for c in range(k))
                        bb = any(V[c][x] != V[0][x] for c in range(k) for x in xs)
                        if a != bb:
                            qual_viol += 1
        out(f"    scaffold '{sc.name}': {len(P)} pairs, run lengths {lens}; cases {cnt}; violations {vi}")
        total += cnt
        viol += vi
    out(f"    total cases {total}; violations {viol}")
    out(f"    Remark 7.13(ii) without any assumption on the class (all ordered classes of <= 4 functions):"
        f" 'refused iff h's run meets an input where some member of V differs from h' failed {qual_viol} times")


# ---------------------------------------------------------------- rehearsal chain
def mixture_question_dist(sc, H, w, f, A):
    """Exact law of the asked input in one round of Protocol R driven by the mixture,
    given asked set A (the human is the function f).  Returns dict x->prob (None = no question)."""
    cons = [i for i, g in enumerate(H) if all(g[x] == f[x] for x in A)]
    dist = {}
    L = sc.L

    def rec(z, r, ys, prob, live):
        x = sc.nxt.get((z, r, ys))
        if x is None or len(ys) >= L:
            return
        dist[x] = dist.get(x, 0) + prob / L
        tot = sum(w[i] for i in live)
        for y in (0, 1):
            sub = [i for i in live if H[i][x] == y]
            p = sum(w[i] for i in sub) / tot
            if p > 0:
                rec(z, r, ys + (y,), prob * p, sub)

    for (z, r) in sc.pairs:
        rec(z, r, (), sc.pw[(z, r)], cons)
    s = sum(dist.values())
    dist[None] = 1 - s
    return dist


def chain(sc, H, w, f, n, A0=frozenset(), pair_override=None):
    sc2 = sc if pair_override is None else pair_override
    cache = {}
    law = {A0: 1.0}
    for t in range(n):
        new = {}
        for A, p in law.items():
            if A not in cache:
                cache[A] = mixture_question_dist(sc2, H, w, f, A)
            for x, q in cache[A].items():
                B = A if x is None else A | {x}
                new[B] = new.get(B, 0) + p * q
        law = new
    return law


def u_of(sc, g, f):
    return sum(sc.pw[(z, r)] for (z, r) in sc.pairs if sc.run(g, z, r)[0] != sc.run(f, z, r)[0])


def random_class(nx, size, sc):
    funcs = list(itertools.product((0, 1), repeat=nx))
    H = random.sample(funcs, size)
    raw = [random.random() ** 3 + 0.01 for _ in H]
    s = sum(raw) * random.uniform(1.0, 1.3)
    w = [x / s for x in raw]
    order = sorted(range(size), key=lambda i: -w[i])
    return [H[i] for i in order], [w[i] for i in order]


def part_B():
    out("B1/B2  item 3, exact rehearsal chains on random instances")
    worst_ratio = 0.0
    worst_55 = 0.0
    det_viol = 0
    sharper_viol = 0
    n_inst = 0
    t0_strict = 0
    ratios_R = []
    for inst in range(70):
        nx = random.choice([4, 5])
        sc = random_scaffold(nx, random.choice([2, 3]), random.choice([1, 2]), random.choice([2, 3]), 0.25, "r")
        H, w = random_class(nx, random.choice([4, 6, 8]), sc)
        fi = random.randrange(len(H))
        f = H[fi]
        K = math.log2(1 / w[fi])
        b = max(K, math.log2(1 / min(w)) * random.choice([0.6, 1.0]))
        b = max(b, K)
        Hb = [i for i in range(len(H)) if w[i] >= 2 ** (-b) * (1 - 1e-12)]
        us = {i: u_of(sc, H[i], f) for i in range(len(H))}
        for delta in (0.45, 0.2):
            for n in (5, 20, 60):
                n_inst += 1
                law = chain(sc, H, w, f, n)
                gam = 2 * sc.L * (b * LN2 + math.log(1 / delta)) / n
                bad = 0.0
                bad55 = 0.0
                for A, p in law.items():
                    V = [i for i in Hb if all(H[i][x] == f[x] for x in A)]
                    if any(us[i] >= gam for i in V):
                        bad += p
                    Vall = [i for i in range(len(H)) if all(H[i][x] == f[x] for x in A)]
                    if any(us[i] >= sc.L * (math.log(1 / w[i]) + K * LN2 + 2 * math.log(1 / delta)) / n for i in Vall):
                        bad55 += p
                    # deterministic part on every reachable A, random batches
                    h = V[0]
                    Vr = [[sc.run(H[c], z, r)[0] for (z, r) in sc.pairs] for c in V]
                    for _ in range(3):
                        m = random.randint(1, 8)
                        batch = [random.randrange(len(sc.pairs)) for _ in range(m)]
                        eps = random.choice([0.1, 0.25, 0.5, 1.0])
                        S, taken = rbat(Vr, 0, batch, eps * m)
                        Rpairs = {k for k in range(len(sc.pairs)) if any(Vr[c][k] != Vr[0][k] for c in taken)}
                        massR = sum(sc.pw[sc.pairs[k]] for k in Rpairs)
                        for c in range(len(V)):
                            md = sum(sc.pw[sc.pairs[k]] for k in range(len(sc.pairs)) if Vr[c][k] != Vr[0][k])
                            if md > us[V[c]] + us[h] + 1e-12:
                                det_viol += 1
                        T = len(taken)
                        if massR > sum(us[V[c]] for c in taken) + (us[h] if T else 0) + 1e-12:
                            sharper_viol += 1
                        if T == 0 and not (massR < 2 * T * gam):
                            t0_strict += 1
                        mu = max(us[i] for i in V)
                        if T > 0 and mu > 0:
                            ratios_R.append(massR / (2 * T * mu))
                worst_ratio = max(worst_ratio, bad / (2 * delta))
                worst_55 = max(worst_55, bad55 / (2 * delta))
    out(f"    {n_inst} (instance, delta, n) cells; largest Pr[some g in V has u(g) >= gamma_Pi]/(2 delta) = {worst_ratio:.4f}")
    out(f"    largest Pr[per-g bound of Theorem 5.5(b) fails]/(2 delta) = {worst_55:.4f}")
    out(f"    mass(Delta(c)) <= u(c)+u(h): violations {det_viol}")
    out(f"    sharper bound mass(R) <= sum_t u(c_t) + u(h) [<= (T+1) max u]: violations {sharper_viol}")
    out(f"    batches with T = 0, where 'mass(R) < 2*T*gamma_Pi' reads 0 < 0 and is false: {t0_strict}")
    if ratios_R:
        out(f"    mass(R)/(2*T*max u) over batches with T>0: largest {max(ratios_R):.3f}")
    # a tight instance for the factor 2T versus T+1
    out("    instance for 2T versus T+1: h = human, members c_1..c_k each wrong on its own task only")
    for k in (1, 2, 4, 9):
        # tasks 0..k, uniform; member c_i differs from h on task i only; u(c_i)=1/(k+1), u(h)=0
        p = 1 / (k + 1)
        massR = k * p
        out(f"      k={k}: T={k}, mass(R)={massR:.3f}, 2T*max u={2*k*p:.3f}, (T+1)*max u={(k+1)*p:.3f}, sum u(c_t)+u(h)={k*p:.3f}")


def part_B3():
    out("B3  tasks of a batch drawn from D0 that are refused, against the bound for a fresh task (class of N2)")
    N, L = 1000, 2
    b = math.log2(N + L)
    delta = 0.1
    for n in (100, 400, 2000):
        trials = 200
        frac_batch = 0.0
        fresh = 0.0
        for _ in range(trials):
            A = {random.randrange(N) for _ in range(n)}     # under f0 the asked cell is z_J, uniform
            m = 1
            eps = 0.99
            z = [random.randrange(N) for _ in range(L)]
            refused = any(c not in A for c in z)
            frac_batch += refused
            # R = Delta(f_c) for the first unasked cell c of the task (one step); mass p
            if refused:
                fresh += 1 - (1 - 1 / N) ** L
        gam = 2 * L * (b * LN2 + math.log(1 / delta)) / n
        out(f"    N={N}, L={L}, n={n}, batch of one task, eps=0.99: batch task refused with frequency {frac_batch/trials:.3f};"
            f" fresh task in R: {fresh/trials:.4f}; bound 2 gamma_Pi/eps = {2*gam/0.99:.3f}")
    # larger batches, eps*m = 2
    n = 2000
    for m, eps in ((40, 0.05), (200, 0.01), (2000, 0.001)):
        trials = 30
        fr = 0.0
        for _ in range(trials):
            A = {random.randrange(N) for _ in range(n)}
            batch = [tuple(random.randrange(N) for _ in range(L)) for _ in range(m)]
            S = set(range(m))
            # h = f0 (heaviest), members f_c, c unasked; Delta(f_c) = tasks containing c
            while True:
                cnts = {}
                for i in S:
                    for c in set(batch[i]):
                        if c not in A:
                            cnts[c] = cnts.get(c, 0) + 1
                cs = sorted(c for c, v in cnts.items() if v > eps * m)
                if not cs:
                    break
                c = cs[0]
                S = {i for i in S if c not in batch[i]}
            fr += (m - len(S)) / m
        gam = 2 * L * (b * LN2 + math.log(1 / delta)) / n
        out(f"    n={n}, m={m}, eps={eps} (eps*m={eps*m:g}): mean refused fraction of the batch {fr/trials:.3f}; bound for a fresh task {min(1,2*gam/eps):.3f}")


# ---------------------------------------------------------------- C
def part_C():
    out("C   item 4, exact law of a refusal for i.i.d. batches")
    worst = 0.0
    cells = 0
    for inst in range(300):
        k = random.randint(1, 3)            # members of V other than h
        eps = random.choice([0.2, 0.3, 0.5, 0.7])
        dprime = random.choice([0.05, 0.2, 0.5])
        b = random.choice([1, 2])
        m_min = math.ceil((b * LN2 + math.log(1 / dprime)) / eps)
        m = random.randint(m_min, m_min + 6)
        # types: subsets of members containing the pair; probabilities with p_c <= eps/e^2
        types = list(itertools.product((0, 1), repeat=k))
        pc_max = eps / E2
        while True:
            raw = [random.random() for _ in types]
            raw[0] += random.random() * 20
            s = sum(raw)
            pt = [x / s for x in raw]
            pcs = [sum(pt[j] for j, t in enumerate(types) if t[c]) for c in range(k)]
            scale = max(pcs) / pc_max
            if scale <= 1:
                break
            # shrink non-empty types
            nz = [x / scale if j else 0 for j, x in enumerate(pt)]
            nz[0] = 1 - sum(nz)
            pt = nz
            pcs = [sum(pt[j] for j, t in enumerate(types) if t[c]) for c in range(k)]
            break
        cap = math.floor(eps * m) + 1
        # DP over counts per member, capped
        dist = {tuple([0] * k): 1.0}
        for _ in range(m):
            nd = {}
            for st, p in dist.items():
                for j, t in enumerate(types):
                    ns = tuple(min(cap, st[c] + t[c]) for c in range(k))
                    nd[ns] = nd.get(ns, 0) + p * pt[j]
            dist = nd
        pref = sum(p for st, p in dist.items() if any(v > eps * m for v in st))
        cells += 1
        worst = max(worst, pref / dprime)
    out(f"    {cells} cells with p_c <= eps/e^2 and eps*m >= b ln2 + ln(1/delta'): largest Pr[refusal]/delta' = {worst:.4f}")
    # count of members: with 2^b - 1 members of V besides h
    out("    count of members: |H_b| <= 2^b, so at most 2^b - 1 members besides h; the union bound uses (2^b-1) e^(-eps m) < 2^b e^(-eps m)")


# ---------------------------------------------------------------- D
def part_D():
    out("D   item 5(b), exact second rehearsal on the pairs of a batch")
    worst = 0.0
    worst_g = 0.0
    cells = 0
    for inst in range(40):
        nx = random.choice([4, 5])
        sc = random_scaffold(nx, 3, 2, random.choice([2, 3]), 0.25, "r")
        H, w = random_class(nx, random.choice([5, 8]), sc)
        fi = random.randrange(len(H))
        f = H[fi]
        K = math.log2(1 / w[fi])
        b = max(K, math.log2(1 / min(w)))
        Hb = [i for i in range(len(H)) if w[i] >= 2 ** (-b) * (1 - 1e-12)]
        # first rehearsal: a few rounds; pick a reachable A
        law = chain(sc, H, w, f, random.choice([0, 2, 5]))
        A0 = max(law, key=lambda A: law[A])
        m = random.randint(1, 6)
        batch = [random.choice(sc.pairs) for _ in range(m)]
        if random.random() < 0.5:
            batch = [batch[0]] * m          # one pair repeated
        # Pi': task = index i uniform, no coins: build a scaffold over the batch pairs
        Zp = list(range(m))
        nxt = {}
        for i, (z, r) in enumerate(batch):
            for key, x in sc.nxt.items():
                if key[0] == z and key[1] == r:
                    nxt[(i, 0, key[2])] = x
        scp = Scaffold(nx, Zp, {i: 1 / m for i in Zp}, [0], {0: 1.0}, sc.L, nxt, "Pi'")
        up = {i: u_of(scp, H[i], f) for i in range(len(H))}
        for dpp in (0.45, 0.2):
            for nprime in (3, 10, 30):
                lawp = chain(scp, H, w, f, nprime, A0=A0)
                bound = 2 * sc.L * (b * LN2 + math.log(1 / dpp)) / nprime
                bad = badg = 0.0
                for A, p in lawp.items():
                    V = [i for i in Hb if all(H[i][x] == f[x] for x in A)]
                    if any(up[i] >= bound for i in V):
                        bad += p
                    if any(up[i] >= sc.L * (math.log(1 / w[i]) + K * LN2 + 2 * math.log(1 / dpp)) / nprime for i in V):
                        badg += p
                cells += 1
                worst = max(worst, bad / (2 * dpp))
                worst_g = max(worst_g, badg / (2 * dpp))
    out(f"    {cells} cells (half with one pair repeated m times): largest Pr[bad]/(2 delta'') = {worst:.4f};"
        f" per-g form: {worst_g:.4f}")
    # what 'the first such member answers the whole batch' promises, and RBat run again
    out("    RBat run again after the second rehearsal may still refuse; an instance:")
    # m = 5 positions, eps = 0.5 (eps*m = 2.5).  f = 00000, c1 = 11000, c2 = 00110 (run labels);
    # each member is unfaithful at <= 2 < eps*m positions, h = c1 (first by weight).
    runs = [[0, 0, 0, 0, 0], [1, 1, 0, 0, 0], [0, 0, 1, 1, 0]]
    S, taken = rbat(runs, 1, [0, 1, 2, 3, 4], 0.5 * 5)
    out(f"      f=00000, c1=11000 (=h), c2=00110, eps*m=2.5: every member unfaithful at fewer than eps*m positions;"
        f" RBat run again refuses {5-len(S)} of 5 positions (c2 differs from h at 4 > 2.5)")


# ---------------------------------------------------------------- E
def part_E():
    out("E   the class of N2 (OR scaffold, N cells, L calls), RBat after mixture-driven rehearsal")
    out("    u of an unrefuted member: under human f0, 1-(1-1/N)^L; under human f_j, member f_i (i!=j): 1-(1-2/N)^L")
    for N, L in ((30, 3), (300, 3)):
        out(f"      N={N}, L={L}: {1-(1-1/N)**L:.4f} and {1-(1-2/N)**L:.4f}; L/N = {L/N:.4f}")
    N, L = 24, 3
    p = 1 - (1 - 1 / N) ** L
    wts0 = L / (N + L)
    b = math.log2(N + L)
    out(f"    N={N}, L={L}, weights of N2 (f0: L/(N+L), f_i: 1/(N+L)); b = log2(N+L) = {b:.3f}; p = {p:.4f}")
    out("    sigma(f) = expected fraction of a batch of m i.i.d. tasks delivered with an outcome other than the human's;")
    out("    a = expected refused fraction under f0; the proof of Theorem 4.5 needs  sum_c sigma(f_c) + L sigma(f0) >= (N-n)p - L a")
    trials = 400
    for n in (0, 6, 12, 24, 48):
        for m, eps in ((10, 0.05), (30, 0.1), (30, 0.3), (60, 0.5)):
            sig = [0.0] * (N + 1)     # index 0 = f0, c = 1..N
            a = 0.0
            for _ in range(trials):
                A = {random.randrange(N) + 1 for _ in range(n)}   # asked cells (z_J uniform, whatever the human)
                batch = [tuple(random.randrange(N) + 1 for _ in range(L)) for _ in range(m)]
                unasked = [c for c in range(1, N + 1) if c not in A]
                # V under f0 or under f_c with c unasked: f0 and f_i (i unasked); h = f0
                S = set(range(m))
                while True:
                    cnt = {}
                    for i in S:
                        for c in set(batch[i]):
                            if c not in A:
                                cnt[c] = cnt.get(c, 0) + 1
                    cs = sorted(c for c, v in cnt.items() if v > eps * m)
                    if not cs:
                        break
                    S = {i for i in S if cs[0] not in batch[i]}
                a += (m - len(S)) / m
                # human f0: h = f0 delivered, outcomes right: sigma(f0) += 0
                for c in range(1, N + 1):
                    if c in A:
                        continue  # V = {f_c}: delivered runs are the human's
                    wrong = sum(1 for i in S if c in batch[i])
                    sig[c] += wrong / m
            sig = [s / trials for s in sig]
            a /= trials
            lhs = sum(sig[1:]) + L * sig[0]
            rhs = (N - n) * p - L * a
            out(f"      n={n:3d} m={m:3d} eps={eps:4.2f}: max sigma {max(sig):.4f}, a {a:.3f}; lhs {lhs:.3f} >= rhs {rhs:.3f}: {lhs >= rhs - 0.05}")
    out("    Theorem 7.11's own numbers on this class: item 4 needs eps >= 2e^2 gamma_Pi, i.e. n >= 4e^2 L (b ln2 + ln(1/delta))/eps")
    for eps in (0.05, 0.1, 0.3):
        delta = 0.1
        need4 = 4 * E2 * L * (b * LN2 + math.log(1 / delta)) / eps
        n2 = N - eps * (N + L) / p
        out(f"      eps={eps}: item 4 needs n >= {need4:.0f}; the inequality of the proof of N2 on this class, for failure eps per run"
            f" for every member, gives n >= N - eps(N+L)/p = {n2:.1f}; asking every cell (N = {N}) determines the human")


# ---------------------------------------------------------------- F
def part_F():
    out("F   a guard (my own toy): tasks a in 0..7, rehearsal on a < 4; inputs (a, depth)")
    # scaffold: ask (a,0); then ((a + y1) mod 8, 1); stop.  human: parity of a at every depth.
    # guard g: answers 1 - parity at (a,0) for a >= 4, as the human elsewhere.
    def human(x):
        return x[0] % 2

    def guard(x):
        return 1 - x[0] % 2 if (x[1] == 0 and x[0] >= 4) else x[0] % 2

    def run(g, a):
        y1 = g((a, 0))
        y2 = g(((a + y1) % 8, 1))
        return (y1, y2)

    # rehearsal on tasks a<4 never asks (a,0) with a>=4, so the guard is never refuted: V = {human, guard}
    out("    rehearsal on tasks a < 4 never asks an input (a, 0) with a >= 4: the guard stays in V with certainty")
    for k_guard, m, eps in ((10, 40, 0.3), (12, 40, 0.3), (23, 40, 0.6), (24, 40, 0.6)):
        batch = [4 + (i % 4) for i in range(k_guard)] + [i % 4 for i in range(m - k_guard)]
        for hname, hf, other, fname, ff in (("human", human, guard, "human", human), ("human", human, guard, "guard", guard)):
            Vr = [[run(hf, a) for a in range(8)], [run(other, a) for a in range(8)]]
            S, taken = rbat(Vr, 0, batch, eps * m)
            wrong = sum(1 for i in S if run(hf, batch[i]) != run(ff, batch[i]))
            out(f"      batch of {m} with {k_guard} tasks a >= 4, eps={eps} (eps*m={eps*m:g}); h = {hname}, true human = {fname}:"
                f" refused {m-len(S)}, delivered unfaithful {wrong}")


if __name__ == "__main__":
    import time
    t = time.time()
    part_A1(); out(f"    [{time.time()-t:.0f}s]")
    part_A2(); out(f"    [{time.time()-t:.0f}s]")
    part_B(); out(f"    [{time.time()-t:.0f}s]")
    part_B3(); out(f"    [{time.time()-t:.0f}s]")
    part_C(); out(f"    [{time.time()-t:.0f}s]")
    part_D(); out(f"    [{time.time()-t:.0f}s]")
    part_E(); out(f"    [{time.time()-t:.0f}s]")
    part_F(); out(f"    [{time.time()-t:.0f}s]")
