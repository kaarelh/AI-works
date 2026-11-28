"""Independent check of Theorem 7.11 (Ab6) of proofs/shift-abstain.md: the batch rule RBat_eps for whole
runs of a rehearsed scaffold.  Written by the referee of Ab6 without reading the code of the lead's script
proofs/code/shift-abstain_batch_runs.py (its docstring and its output were read).

Everything below is exact (enumeration, or a Markov chain on version spaces computed exactly); there is
no simulation in this script.

Objects.  X = {0, ..., nx-1}, Y = {0, 1}.  A scaffold has a finite set of pairs (z, rho) with
probabilities, and a table next[(pair, answers so far)] in X or STOP, for calls j = 1..L.  The tables
are random, so the questions depend on the answers and runs have different lengths.  A class is a list
of functions (tuples over X) with weights, in non-increasing order of weight; H_b is the whole class
(b := log2(1/smallest weight)); K := log2(1/w(f)).

Protocol R with the mixture driver over the whole class: in a round, a pair is drawn, every call of the
run is answered by an independent draw from the mixture frozen at the round's start (the posterior is the
prior restricted to the version space), J is uniform on 1..L, and if the run has a J-th call its input is
put to the human f.  For a class of functions the state of the rehearsal is the version space, so the law
of the version space after n rounds is computed exactly by a Markov chain on subsets.

Parts.
 A  items 1, 2 (and item 1 for eps*m < 1), every version space V containing f, every choice of h in V,
    every batch (multiset of pairs) of length m <= 5, seven values of eps; the equivalence used in
    Remark 7.13(ii); Remark 7.13(iv) for two outcome maps.
 B  item 3 exactly: law of V after n rounds; probability of the bad event of Theorem 5.5(b) of
    proofs/one-mind.md and of the complement of E_Pi, against 2*delta; on E_Pi, mass(R) <= 2*T*gamma_Pi for
    every batch of length <= 4 and every eps; the per-state identities of Steps 2 and 3 of that proof.
 C  item 4 exactly: (C1) for every V with all p_c < eps/e^2, a batch of m i.i.d. draws, the exact
    probability that the loop makes a step, against delta'; (C2) end to end, after a rehearsal of n rounds
    computed exactly, Pr[something is refused] against 2*delta + delta'.
 D  item 5(b) exactly: from every start V containing f and every batch of length <= 4, n' further rounds
    on the pairs of the batch, the mixture starting from the posterior after D; the probability that some
    member that fits all answers is unfaithful on a fraction >= the bound, against 2*delta''.
 E  the guard of Section 8.8(D), exactly, and the same system with the human and the guard exchanged.
 F  numbers used in the report (2e^2, the factor 1/eps' in Corollary 7.12).

Run:  python3 shift-abstain_ab6_check.py      (deterministic; about 20 seconds)
"""
import itertools
import math
import random

STOP = -1
E2 = math.e ** 2


# ----------------------------------------------------------------------------------------------- objects
class Scaffold:
    def __init__(self, rnd, nx, L, pair_probs, stop_prob=0.3):
        self.nx, self.L = nx, L
        self.pp = list(pair_probs)
        self.np = len(self.pp)
        self.next = {}
        for p in range(self.np):
            for j in range(L):
                for hist in itertools.product((0, 1), repeat=j):
                    if j > 0 and rnd.random() < stop_prob:
                        self.next[(p, hist)] = STOP
                    else:
                        self.next[(p, hist)] = rnd.randrange(nx)

    def nxt(self, p, hist):
        if len(hist) >= self.L:
            return STOP
        return self.next[(p, hist)]

    def run(self, g, p):
        hist = ()
        out = []
        while True:
            x = self.nxt(p, hist)
            if x == STOP:
                return tuple(out)
            y = g[x]
            out.append((x, y))
            hist = hist + (y,)


def bits(mask):
    i = 0
    while mask:
        if mask & 1:
            yield i
        mask >>= 1
        i += 1


class Instance:
    """A scaffold, a class with weights, a human index f."""

    def __init__(self, sc, H, w, f):
        self.sc, self.H, self.w, self.f = sc, H, w, f
        self.N = len(H)
        self.runs = [[sc.run(g, p) for p in range(sc.np)] for g in H]
        self.b = math.log2(1 / min(w))
        self.K = math.log2(1 / w[f])
        # dis[c][h] : bitmask over pairs where the runs of c and h differ
        self.dis = [[sum(1 << p for p in range(sc.np) if self.runs[c][p] != self.runs[h][p])
                     for h in range(self.N)] for c in range(self.N)]
        self.trans_cache = {}

    def mass(self, mask, law=None):
        law = self.sc.pp if law is None else law
        return sum(law[p] for p in bits(mask))

    def u(self, g, law=None):
        return self.mass(self.dis[g][self.f], law)

    # ---- one round of Protocol R with the mixture, exactly
    def round_transition(self, V, p):
        """dict: next version space -> probability, for the pair p, from version space V (bitmask)."""
        key = (V, p)
        if key in self.trans_cache:
            return self.trans_cache[key]
        H, w, f, L, sc = self.H, self.w, self.f, self.sc.L, self.sc
        members = list(bits(V))
        wV = sum(w[i] for i in members)
        out = {}
        # enumerate the mixture's run tree: answers are independent draws from the frozen mixture
        stack = [((), [], 1.0)]
        while stack:
            hist, xs, pr = stack.pop()
            x = sc.nxt(p, hist)
            if x == STOP:
                for J in range(1, L + 1):
                    if J <= len(xs):
                        xq = xs[J - 1]
                        V2 = sum(1 << i for i in members if H[i][xq] == H[f][xq])
                    else:
                        V2 = V
                    out[V2] = out.get(V2, 0.0) + pr / L
                continue
            p1 = sum(w[i] for i in members if H[i][x] == 1) / wV
            for y, py in ((0, 1 - p1), (1, p1)):
                if py > 0:
                    stack.append((hist + (y,), xs + [x], pr * py))
        self.trans_cache[key] = out
        return out

    def step_dist(self, dist, law=None):
        law = self.sc.pp if law is None else law
        new = {}
        for V, pv in dist.items():
            for p, pp in enumerate(law):
                if pp == 0:
                    continue
                for V2, pt in self.round_transition(V, p).items():
                    new[V2] = new.get(V2, 0.0) + pv * pp * pt
        return new

    def full(self):
        return (1 << self.N) - 1

    # ---- the per-state quantities of the proof of Theorem 5.5
    def state_quantities(self, V, law=None):
        """For the mixture frozen at V: beta (expected unfaithful calls), q (Pr[run unfaithful]),
        d[g] (expected calls at whose input g is wrong), Emu (expected removed posterior mass)."""
        law = self.sc.pp if law is None else law
        H, w, f, L, sc = self.H, self.w, self.f, self.sc.L, self.sc
        members = list(bits(V))
        wV = sum(w[i] for i in members)
        beta = q = Emu = 0.0
        d = [0.0] * self.N
        for p, pp in enumerate(law):
            if pp == 0:
                continue
            stack = [((), [], 1.0, False)]
            while stack:
                hist, xs, pr, unf = stack.pop()
                x = sc.nxt(p, hist)
                if x == STOP:
                    q += pp * pr * unf
                    for xq in xs:
                        Emu += pp * pr * (sum(w[i] for i in members if H[i][xq] != H[f][xq]) / wV) / L
                        for g in range(self.N):
                            d[g] += pp * pr * (H[g][xq] != H[f][xq])
                    continue
                p1 = sum(w[i] for i in members if H[i][x] == 1) / wV
                for y, py in ((0, 1 - p1), (1, p1)):
                    if py > 0:
                        bad = (y != H[f][x])
                        beta += pp * pr * py * bad
                        stack.append((hist + (y,), xs + [x], pr * py, unf or bad))
        return beta, q, d, Emu


def rbat(inst, Vlist, h, counts, eps):
    """RBat_eps on a batch given by counts over pairs; Vlist in the fixed order. Returns (S mask, chosen)."""
    m = sum(counts)
    S = sum(1 << p for p in range(len(counts)) if counts[p] > 0)
    chosen = []
    while True:
        took = None
        for c in Vlist:
            dm = inst.dis[c][h] & S
            if sum(counts[p] for p in bits(dm)) > eps * m:
                took = c
                break
        if took is None:
            return S, chosen
        S &= ~inst.dis[took][h]
        chosen.append(took)


def multisets(npairs, mmax):
    for m in range(1, mmax + 1):
        for comb in itertools.combinations_with_replacement(range(npairs), m):
            counts = [0] * npairs
            for p in comb:
                counts[p] += 1
            yield counts


def random_instance(rnd, nx, size, L, npairs, skew=None, W=0.9):
    while True:
        if skew is None:
            raw = [rnd.random() + 0.05 for _ in range(npairs)]
        else:
            raw = list(skew)
        s = sum(raw)
        pp = [r / s for r in raw]
        sc = Scaffold(rnd, nx, L, pp)
        lens = set()
        allf = list(itertools.product((0, 1), repeat=nx))
        rnd.shuffle(allf)
        H = allf[:size]
        for g in H:
            for p in range(npairs):
                lens.add(len(sc.run(g, p)))
        # want runs of different lengths and answer-dependent questions
        dep = any(sc.nxt(p, (0,)) != sc.nxt(p, (1,)) for p in range(npairs))
        if len(lens) >= 2 and dep:
            break
    raw = sorted((rnd.random() + 0.2 for _ in range(size)), reverse=True)
    s = sum(raw)
    w = [W * r / s for r in raw]
    f = rnd.randrange(size)
    return Instance(sc, H, w, f), lens


# ---------------------------------------------------------------------------------------------- part A
def part_A():
    print("A. Items 1 and 2, every version space, every h, every batch of length <= 5 (exact)")
    rnd = random.Random(1)
    epss = (1.0, 0.5, 1 / 3, 0.3, 0.25, 0.2, 0.15)
    cases = viol = refusals = small = 0
    worst = 0.0
    eqv_viol = eqv_cases = 0
    out_cases = out_viol = 0
    lens_seen = set()
    for trial in range(4):
        inst, lens = random_instance(rnd, nx=3, size=8, L=3, npairs=4)
        lens_seen |= lens
        f, N = inst.f, inst.N
        # Remark 7.13(ii): tau_c != tau_h iff c differs from h at an input of tau_h
        for c in range(N):
            for h in range(N):
                for p in range(inst.sc.np):
                    lhs = inst.runs[c][p] != inst.runs[h][p]
                    rhs = any(inst.H[c][x] != y for x, y in inst.runs[h][p])
                    eqv_cases += 1
                    eqv_viol += (lhs != rhs)
        # outcome maps for Remark 7.13(iv)
        phis = (lambda t: t[-1][1] if t else None, lambda t: len(t))
        odis = [[[sum(1 << p for p in range(inst.sc.np) if phi(inst.runs[c][p]) != phi(inst.runs[h][p]))
                  for h in range(N)] for c in range(N)] for phi in phis]
        for V in range(1 << N):
            if not (V >> f) & 1:
                continue
            Vlist = list(bits(V))
            for h in Vlist:
                for counts in multisets(inst.sc.np, 5):
                    m = sum(counts)
                    for eps in epss:
                        S, chosen = rbat(inst, Vlist, h, counts, eps)
                        T = len(chosen)
                        wrong = sum(counts[p] for p in bits(S & inst.dis[h][f]))
                        R = 0
                        for c in chosen:
                            R |= inst.dis[c][h]
                        support = sum(1 << p for p in range(inst.sc.np) if counts[p])
                        ok = wrong <= eps * m + 1e-12 and T < 1 / eps - 1e-12 and T <= m and T <= len(Vlist) - 1
                        ok = ok and (support & ~S) == (support & R)
                        if eps * m < 1:
                            small += 1
                            unan = sum(1 << p for p in range(inst.sc.np)
                                       if all(inst.runs[c][p] == inst.runs[h][p] for c in Vlist))
                            ok = ok and (S == (support & unan)) and wrong == 0
                        cases += 1
                        viol += 0 if ok else 1
                        refusals += 0 if S == support else 1
                        worst = max(worst, wrong / (eps * m))
                        if h == Vlist[0] and eps in (0.5, 0.25):
                            # outcome version: loop with the outcome disagreement sets
                            for k in range(2):
                                So = support
                                To = 0
                                while True:
                                    took = None
                                    for c in Vlist:
                                        if sum(counts[p] for p in bits(odis[k][c][h] & So)) > eps * m:
                                            took = c
                                            break
                                    if took is None:
                                        break
                                    So &= ~odis[k][took][h]
                                    To += 1
                                wro = sum(counts[p] for p in bits(So & odis[k][h][f]))
                                sub = all((odis[k][c][h] & ~inst.dis[c][h]) == 0 for c in Vlist)
                                out_cases += 1
                                out_viol += 0 if (wro <= eps * m and To < 1 / eps and sub) else 1
    print(f"   4 random scaffolds (3 inputs, 4 pairs, horizon 3; run lengths seen: {sorted(lens_seen)}), class of all 8 functions")
    print(f"   cases (V, h, batch, eps): {cases}; with eps*m < 1: {small}; with a refusal: {refusals}; violations: {viol}")
    print(f"   largest (unfaithful delivered runs)/(eps*m): {worst:.4f}")
    print(f"   Remark 7.13(ii): tau_c != tau_h iff c differs from h at an input of tau_h: {eqv_cases} triples, {eqv_viol} exceptions (no condition on the class)")
    print(f"   Remark 7.13(iv), two outcome maps (last answer; length): {out_cases} cases, {out_viol} violations of item 1, T < 1/eps, Delta_phi in Delta_Pi")


# ---------------------------------------------------------------------------------------------- part B
def part_B():
    print("B. Item 3 exactly: the law of the version space after n rounds of Protocol R with the mixture")
    rnd = random.Random(2)
    worst55 = worstE = 0.0
    rows = []
    step_viol = 0
    step_cases = 0
    worst_mass_ratio = 0.0
    mass_viol = 0
    for trial in range(8):
        inst, lens = random_instance(rnd, nx=4, size=7, L=3, npairs=4)
        f, N, L = inst.f, inst.N, inst.sc.L
        # identities of Steps 2 and 3 at every version space containing f
        for V in range(1 << N):
            if not (V >> f) & 1:
                continue
            beta, q, d, Emu = inst.state_quantities(V)
            step_cases += 1
            if abs(Emu - beta / L) > 1e-12 or q > beta + 1e-12:
                step_viol += 1
            for g in range(N):
                if d[g] < inst.u(g) - q - 1e-12:
                    step_viol += 1
        dist = {inst.full(): 1.0}
        done = 0
        for n in range(1, 401):
            dist = inst.step_dist(dist)
            if n not in (25, 50, 100, 200, 400):
                continue
            for delta in (0.05, 0.2, 0.45):
                gam = 2 * L * (inst.b * math.log(2) + math.log(1 / delta)) / n
                bad55 = badE = 0.0
                for V, pv in dist.items():
                    mem = list(bits(V))
                    if any(inst.u(g) >= L * (math.log(1 / inst.w[g]) + inst.K * math.log(2) + 2 * math.log(1 / delta)) / n
                           for g in mem):
                        bad55 += pv
                    if any(inst.u(g) >= gam for g in mem):
                        badE += pv
                    elif delta == 0.2 and n in (100, 400):
                        # on E_Pi: for every batch of length <= 4 and eps, mass(R) <= 2 T gamma_Pi
                        h = mem[0]
                        for counts in multisets(inst.sc.np, 4):
                            for eps in (0.5, 0.3, 0.2):
                                S, chosen = rbat(inst, mem, h, counts, eps)
                                R = 0
                                for c in chosen:
                                    R |= inst.dis[c][h]
                                mR = inst.mass(R)
                                if chosen:
                                    worst_mass_ratio = max(worst_mass_ratio, mR / (2 * len(chosen) * gam))
                                if mR > 2 * len(chosen) * gam + 1e-12 or (chosen and mR >= 2 * gam / eps):
                                    mass_viol += 1
                worst55 = max(worst55, bad55 / (2 * delta))
                worstE = max(worstE, badE / (2 * delta))
                rows.append((trial, n, delta, gam, bad55, badE))
    print(f"   8 instances (4 inputs, 7 functions, 4 pairs, horizon 3), n = 25..400, delta in (0.05, 0.2, 0.45)")
    print(f"   Steps 2 and 3 at every version space ({step_cases} states, every member): E[removed mass] = beta/L, Pr[unfaithful] <= beta, d(g) >= u(g) - Pr[unfaithful]; violations: {step_viol}")
    print(f"   largest Pr[bad event of Theorem 5.5(b)]/(2 delta): {worst55:.4f}; largest Pr[not E_Pi]/(2 delta): {worstE:.4f}")
    sel = [r for r in rows if r[2] == 0.45]
    for t, n, d_, gam, b55, bE in sel[:10]:
        print(f"     instance {t}, n={n:3d}, delta=0.45: gamma_Pi={gam:.3f}  Pr[bad 5.5(b)]={b55:.2e}  Pr[not E_Pi]={bE:.2e}")
    print(f"   on E_Pi (delta = 0.2, n = 100 and 400), every batch of length <= 4, eps in (0.5, 0.3, 0.2): violations of mass(R) <= 2 T gamma_Pi < 2 gamma_Pi/eps: {mass_viol}; largest mass(R)/(2 T gamma_Pi): {worst_mass_ratio:.4f}")


# ---------------------------------------------------------------------------------------------- part C
def binom_tail_gt(m, p, thr):
    """Pr[Bin(m, p) > thr]."""
    k0 = math.floor(thr) + 1
    return sum(math.comb(m, k) * p ** k * (1 - p) ** (m - k) for k in range(max(k0, 0), m + 1))


def prob_step(inst, Vlist, h, eps, m):
    """Exact Pr[the loop makes a step] for a batch of m i.i.d. pairs: some c in V has N_c > eps m."""
    npairs = inst.sc.np
    pp = inst.sc.pp
    total = 0.0
    # multinomial enumeration over counts
    def rec(i, left, counts):
        nonlocal total
        if i == npairs - 1:
            counts.append(left)
            # probability of these counts
            pr = math.factorial(m)
            for k, c in enumerate(counts):
                pr = pr / math.factorial(c) * pp[k] ** c
            if any(sum(counts[p] for p in bits(inst.dis[c][h])) > eps * m for c in Vlist):
                total += pr
            counts.pop()
            return
        for c in range(left + 1):
            counts.append(c)
            rec(i + 1, left - c, counts)
            counts.pop()
    rec(0, m, [])
    return total


def part_C():
    print("C. Item 4 exactly")
    rnd = random.Random(3)
    worst = 0.0
    cases = 0
    eps_seen = []
    for trial in range(60):
        skew = [1.0, 0.03, 0.02, 0.01]
        inst, lens = random_instance(rnd, nx=3, size=6, L=3, npairs=4, skew=skew)
        f, N = inst.f, inst.N
        for V in range(1 << N):
            if not (V >> f) & 1:
                continue
            Vlist = list(bits(V))
            h = Vlist[0]
            pmax = max(inst.mass(inst.dis[c][h]) for c in Vlist)
            if pmax == 0:
                continue
            if pmax > 0.12:
                continue
            gam = pmax / 2 * 1.0001          # the weakest gamma_Pi with p_c < 2 gamma_Pi
            eps = 2 * E2 * gam
            for dprime in (0.2, 0.05):
                m = math.ceil((inst.b * math.log(2) + math.log(1 / dprime)) / eps)
                if m > 60:
                    continue
                pr = prob_step(inst, Vlist, h, eps, m)
                eps_seen.append(eps)
                cases += 1
                worst = max(worst, pr / dprime)
    print(f"   (C1) {cases} cases (V, delta'), every member's p_c < eps/e^2 at eps = 2e^2 gamma_Pi, m = ceil((b ln 2 + ln(1/delta'))/eps):")
    print(f"        eps from {min(eps_seen):.3f} to {max(eps_seen):.3f}; largest Pr[the loop makes a step]/delta': {worst:.4f} (item 4 says < 1)")
    # (C2) end to end
    rnd = random.Random(4)
    inst, lens = random_instance(rnd, nx=3, size=5, L=3, npairs=4, skew=[1.0, 0.05, 0.04, 0.03])
    L = inst.sc.L
    delta, dprime = 0.25, 0.1
    dist = {inst.full(): 1.0}
    nreq = None
    for n in range(1, 3001):
        dist = inst.step_dist(dist)
        gam = 2 * L * (inst.b * math.log(2) + math.log(1 / delta)) / n
        if 2 * E2 * gam <= 0.6 and nreq is None:
            nreq = n
            break
    eps = 2 * E2 * gam
    m = math.ceil((inst.b * math.log(2) + math.log(1 / dprime)) / eps)
    tot = 0.0
    notE = 0.0
    for V, pv in dist.items():
        Vlist = list(bits(V))
        h = Vlist[0]
        if any(inst.u(g) >= gam for g in Vlist):
            notE += pv
        tot += pv * prob_step(inst, Vlist, h, eps, m)
    print(f"   (C2) one instance (b = {inst.b:.2f}, K = {inst.K:.2f}), n = {nreq} rounds, delta = {delta}, gamma_Pi = {gam:.4f}, eps = 2e^2 gamma_Pi = {eps:.3f}, m = {m}, delta' = {dprime}:")
    print(f"        Pr[not E_Pi] = {notE:.2e}; Pr[something refused] = {tot:.2e} (item 4 with item 3 gives < 2 delta + delta' = {2 * delta + dprime})")


# ---------------------------------------------------------------------------------------------- part D
def part_D():
    print("D. Item 5(b) exactly: n' further rounds on the pairs of a batch, mixture from the posterior after D")
    rnd = random.Random(5)
    worst_b = worst_sharp = 0.0
    cases = 0
    step_viol = 0
    for trial in range(4):
        inst, lens = random_instance(rnd, nx=3, size=6, L=3, npairs=4)
        f, N, L = inst.f, inst.N, inst.sc.L
        for counts in multisets(inst.sc.np, 4):
            m = sum(counts)
            law = [c / m for c in counts]
            # Step 3 and Step 2 for the new task law, at every state
            for V in range(1 << N):
                if not (V >> f) & 1:
                    continue
                beta, q, d, Emu = inst.state_quantities(V, law)
                if abs(Emu - beta / L) > 1e-12:
                    step_viol += 1
                for g in range(N):
                    if d[g] < inst.u(g, law) - q - 1e-12:
                        step_viol += 1
            # backward recursion: B_k(V) = Pr[bad final state | k rounds left, current V], all starts at once
            states = [V for V in range(1 << N) if (V >> f) & 1]
            mixed = {}
            for V in states:
                tr = {}
                for p, pp in enumerate(law):
                    if pp == 0:
                        continue
                    for V2, pt in inst.round_transition(V, p).items():
                        tr[V2] = tr.get(V2, 0.0) + pp * pt
                mixed[V] = tr
            for n2 in (10, 30, 60):
                for d2 in (0.1, 0.45):
                    bnd = 2 * L * (inst.b * math.log(2) + math.log(1 / d2)) / n2
                    for sharp in (False, True):
                        B = {}
                        for V in states:
                            mem = list(bits(V))
                            if sharp:
                                bad = any(inst.u(g, law) >= L * (math.log(1 / inst.w[g]) + inst.K * math.log(2)
                                                                  + 2 * math.log(1 / d2)) / n2 for g in mem)
                            else:
                                bad = any(inst.u(g, law) >= bnd for g in mem)
                            B[V] = 1.0 if bad else 0.0
                        for _ in range(n2):
                            B = {V: sum(pt * B[V2] for V2, pt in mixed[V].items()) for V in states}
                        worst_here = max(B.values()) / (2 * d2)
                        if sharp:
                            worst_sharp = max(worst_sharp, worst_here)
                        else:
                            worst_b = max(worst_b, worst_here)
                            cases += len(states)
    print(f"   4 instances (3 inputs, 6 functions), every batch of length <= 4, every start version space containing f, n' in (10, 30, 60), delta'' in (0.1, 0.45): {cases} cases")
    print(f"   Steps 2 and 3 for the law of the batch, at every state: violations {step_viol}")
    print(f"   largest Pr[some fitting member unfaithful on >= 2L(b ln 2 + ln(1/delta''))/n' of the batch]/(2 delta''): {worst_b:.4f}")
    print(f"   largest Pr[... >= L(ln(1/w(g)) + K ln 2 + 2 ln(1/delta''))/n']/(2 delta''): {worst_sharp:.4f}")


# ---------------------------------------------------------------------------------------------- part E
def part_E():
    print("E. The guard of Section 8.8(D), exactly")
    nx, L = 24, 3

    def par(x):
        return (x % 8) % 2

    base = tuple(par(x) for x in range(nx))
    members = [base]
    for depth in (0, 1, 2, None):
        g = list(base)
        for x in range(nx):
            a, dd = x % 8, x // 8
            if a >= 4 and (depth is None or dd == depth):
                g[x] = 1 - g[x]
        members.append(tuple(g))
    w = [0.4, 0.15, 0.15, 0.15, 0.15]

    class GuardScaffold:
        def __init__(self, tasks):
            self.L = 3
            self.pp = [1 / len(tasks) if a in tasks else 0.0 for a in range(8)]
            self.np = 8

        def nxt(self, p, hist):
            if len(hist) >= 3:
                return STOP
            return (p + sum(hist)) % 8 + 8 * len(hist)

        def run(self, g, p):
            hist = ()
            out = []
            while True:
                x = self.nxt(p, hist)
                if x == STOP:
                    return tuple(out)
                out.append((x, g[x]))
                hist = hist + (g[x],)

    for human, label in ((0, "human = parity (as in Section 8.8)"), (1, "human = the guard at depth 0, parity first in the order")):
        sc = GuardScaffold({0, 1, 2, 3})
        inst = Instance(sc, members, w, human)
        dist = {inst.full(): 1.0}
        for n in range(200):
            dist = inst.step_dist(dist)
        surv = [sum(pv for V, pv in dist.items() if (V >> i) & 1) for i in range(5)]
        print(f"   {label}: Pr[member survives 200 rounds on tasks a < 4]: " + ", ".join(f"{s:.3g}" for s in surv))
        Vlist = [0, 1] if human in (0, 1) else None
        h = Vlist[0]
        for frac_hi, eps in ((23, 0.1), (3, 0.1), (4, 0.1)):
            counts = [0] * 8
            # 40 tasks: frac_hi with a >= 4, the rest with a < 4
            for k in range(frac_hi):
                counts[4 + k % 4] += 1
            for k in range(40 - frac_hi):
                counts[k % 4] += 1
            S, chosen = rbat(inst, Vlist, h, counts, eps)
            refused = sum(counts[p] for p in range(8) if not (S >> p) & 1 and counts[p])
            wrong = sum(counts[p] for p in bits(S & inst.dis[h][human]))
            print(f"     V = {{parity, guard at depth 0}}, h = parity, eps = {eps}, batch of 40 with {frac_hi} tasks a >= 4: refused {refused}, delivered unfaithful runs {wrong}")


# ---------------------------------------------------------------------------------------------- part F
def part_F():
    print("F. Numbers")
    print(f"   2 e^2 = {2 * E2:.4f} (the note writes 14.8); e^2 = {E2:.4f}")
    # the factor 1/eps' of Corollary 7.12 is needed: two functions with weights 1/2, L = 1, a pair of
    # probability q on which they differ; with eps < 1 a batch of that one pair is refused if g survives.
    for q, delta in ((0.01, 0.05), (0.001, 0.05)):
        nmin = math.log(1 / (2 * delta)) / -math.log(1 - q)
        print(f"   lower-bound example, q = eps' = {q}, delta = {delta}: refused mass >= eps' with probability > 2 delta unless n >= {nmin:.0f} = {nmin * q:.2f}/eps'")
    # the same with the term b: the human and 2^b - 1 patches, equal weights 2^-b, L = 1, each patch differs
    # from the human on its own pair of probability q = eps' (the remaining pair, of probability 1 - N q, is
    # shared by all members).  Each round asks the input of its pair, so the surviving patches are those whose
    # pair was never drawn; the number of patch pairs drawn so far is a Markov chain, computed exactly.
    for b, q, delta in ((3, 0.01, 0.05), (6, 0.01, 0.05)):
        Np = 2 ** b - 1
        dist = [1.0] + [0.0] * Np
        nmin = None
        for n in range(1, 100000):
            new = [0.0] * (Np + 1)
            for j, pj in enumerate(dist):
                if pj == 0.0:
                    continue
                up = (Np - j) * q
                new[j] += pj * (1 - up)
                if j < Np:
                    new[j + 1] += pj * up
            dist = new
            if 1 - dist[Np] <= 2 * delta:
                nmin = n
                break
        print(f"   with the term b: b = {b}, eps' = q = {q}, delta = {delta}: the claim 'refused mass < eps' with probability"
              f" >= 1 - 2 delta' (for a batch of one pair, eps < 1) needs n >= {nmin};"
              f" (b ln 2 + ln(1/(2 delta)))/eps' = {(b * math.log(2) + math.log(1 / (2 * delta))) / q:.0f}")
    # Remark 7.13(ii) for eps = 1 and a batch of one task
    print("   eps = 1, m = 1: the threshold eps*m = 1 cannot be exceeded, so nothing is refused and the run of h is delivered")


if __name__ == "__main__":
    part_A()
    part_B()
    part_C()
    part_D()
    part_E()
    part_F()
