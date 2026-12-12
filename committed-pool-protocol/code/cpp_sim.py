"""
cpp_sim.py -- numerical attack on the Committed Pool Protocol (mode C), properties P2 and P3.

Language (verifier-owned, prefix-free by fiat of bit-costs):
  type A  : base rule x_i or NOT x_i on X={0,1}^d           cost c_b = ceil(log2(2d))
            (+ optional XOR bases x_i^x_j^s, cost c_b+ceil(log2 d))
            plus up to 1 exception point at (d+1) bits each; p* (2 exceptions) added separately.
  type B  : "library function j" (cost K bits) + exceptions at (d+1) bits each.
            The library is a codebook only a world-knowing adversary can use (it knows j);
            the honest prover describes f as type A with k*=2 exceptions.
Programs are stored as full value vectors over X (N=2^d), weight 2^-len, commit round c.
Vote at x: ACCEPT {v} iff mass(v)/W >= 1-eps.  Error = false accept OR true claim abstained.
"""
import numpy as np, itertools, math, sys, time
rng = np.random.default_rng(7)

def make_X(d):
    return np.array(list(itertools.product([0, 1], repeat=d)), dtype=np.int8)

def typeA_pool(X, d, c_b, xor=False):
    """all base rules + <=1 exception. returns V (P x N int8), lens (P,)"""
    N = len(X)
    bases, costs = [], []
    for i in range(d):
        for s in (0, 1):
            bases.append(X[:, i] ^ s); costs.append(c_b)
    if xor:
        cx = c_b + math.ceil(math.log2(d))
        for i in range(d):
            for j in range(i + 1, d):
                for s in (0, 1):
                    bases.append(X[:, i] ^ X[:, j] ^ s); costs.append(cx)
    V, L = [], []
    for bv, c in zip(bases, costs):
        V.append(bv); L.append(c)
        M = np.tile(bv, (N, 1)); M[np.arange(N), np.arange(N)] ^= 1
        V.append(M); L.extend([c + d + 1] * N)
    V = np.vstack([v if v.ndim == 2 else v[None] for v in V]).astype(np.int8)
    return V, np.array(L, dtype=float)

def vote(V, W, alive, x, truth_x, eps):
    """returns (false_accept, true_abstain) at query x"""
    a = alive
    tot = W[a].sum()
    if tot == 0: return False, True
    m1 = W[a][V[a, x] == 1].sum(); m0 = tot - m1
    frac_true = (m1 if truth_x == 1 else m0) / tot
    frac_false = 1 - frac_true
    return frac_false >= 1 - eps, frac_true < 1 - eps

# ---------------------------------------------------------------- (A) P3 sleeper attack
def attack_P3(d=10, n_data=20, K=6, eps_list=(0.5, 0.25, 0.1), trials=3, submit=True, seed=0):
    X = make_X(d); N = len(X); c_b = math.ceil(math.log2(2 * d))
    VA, LA = typeA_pool(X, d, c_b)
    out = {}
    for eps in eps_list:
        errs, fas, abs_, lens_pstar, rounds = [], [], [], [], []
        for tr in range(trials):
            r = np.random.default_rng(seed + tr)
            bi = r.integers(d); s = r.integers(2)
            exc = r.choice(N, 2, replace=False)
            truth = (X[:, bi] ^ s).astype(np.int8); truth[exc] ^= 1
            len_pstar = c_b + 2 * (d + 1)
            D = r.choice(N, n_data, replace=False)
            # pool: type A community consistent with D, plus p*
            V = np.vstack([VA, truth[None]]); L = np.append(LA, len_pstar)
            C = np.zeros(len(L), int)           # commit rounds (all before round 1)
            W = 2.0 ** (-L)
            alive = np.all(V[:, D] == truth[D], axis=1)
            seen = set(D.tolist())
            # adversary query order: truth's exception points first (kills short type-A rivals), then the rest
            order = [e for e in exc if e not in seen] + [x for x in r.permutation(N) if x not in seen and x not in exc]
            fa = ab = 0; t = 0
            sleeper_len = K + d + 1
            for x in order:
                t += 1
                keep = alive                      # prune dead programs (they never return)
                V, L, W, C, alive = V[keep], L[keep], W[keep], C[keep], alive[keep]
                if submit and x not in exc:
                    # just-in-time sleeper submitted in the previous round: library-f + flip at x
                    sv = truth.copy(); sv[x] ^= 1
                    V = np.vstack([V, sv[None]]); L = np.append(L, sleeper_len); W = np.append(W, 2.0 ** -sleeper_len)
                    C = np.append(C, t - 1)
                    alive = np.append(alive, np.all(sv[list(seen)] == truth[list(seen)]))
                elig = alive & (C < t)
                f_, a_ = vote(V, W, elig, x, truth[x], eps)
                fa += f_; ab += (a_ and not f_)
                alive &= (V[:, x] == truth[x]); seen.add(x)
            errs.append(fa + ab); fas.append(fa); abs_.append(ab); lens_pstar.append(len_pstar); rounds.append(t)
        bound = np.mean(lens_pstar) / math.log2(1 / (1 - eps))
        out[eps] = dict(err=np.mean(errs), fa=np.mean(fas), ab=np.mean(abs_), bound=bound, rounds=np.mean(rounds), len_pstar=lens_pstar[0])
    return out

# ---------------------------------------------------------------- (B) P2 tightness
def attack_P2(d=10, t_list=(50, 100, 200, 400, 800), eps_list=(0.5, 0.25, 0.1), delta=0.05, trials=200,
              shift=None, seed=1):
    """shift=None: D=Q=uniform (rho=1). shift=alpha: D=(1-a)Unif{x0=0}+a Unif(X), Q=Unif{x0=1}, rho=2/a.
       In the shift case the truth is the XOR x0^xj (+2 exc), the rival x_j is SHORTER and agrees on {x0=0}."""
    X = make_X(d); N = len(X); c_b = math.ceil(math.log2(2 * d))
    VA, LA = typeA_pool(X, d, c_b, xor=(shift is not None))
    res = {}
    for t in t_list:
        n = t - 1
        for eps in eps_list:
            rates, bounds, ubounds, Wt = [], [], [], []
            for tr in range(trials):
                r = np.random.default_rng(seed + 1000 * t + tr)
                exc = r.choice(N, 2, replace=False)
                if shift is None:
                    bi = r.integers(d); s = r.integers(2)
                    truth = (X[:, bi] ^ s).astype(np.int8); truth[exc] ^= 1
                    len_pstar = c_b + 2 * (d + 1)
                    D = r.integers(N, size=n); Q = np.full(N, 1.0 / N); rho = 1.0
                else:
                    j = r.integers(1, d); s = r.integers(2)
                    truth = (X[:, 0] ^ X[:, j] ^ s).astype(np.int8); truth[exc] ^= 1
                    len_pstar = c_b + math.ceil(math.log2(d)) + 2 * (d + 1)
                    a = shift
                    inD = np.where(X[:, 0] == 0)[0]
                    pD = np.full(N, a / N); pD[inD] += (1 - a) / len(inD)
                    D = r.choice(N, size=n, p=pD)
                    Q = np.zeros(N); Q[X[:, 0] == 1] = 1.0 / (N // 2); rho = float(np.max(Q / pD))
                V = np.vstack([VA, truth[None]]); L = np.append(LA, len_pstar); W = 2.0 ** (-L)
                alive = np.all(V[:, D] == truth[D], axis=1)
                Wa = W[alive]; Va = V[alive]; tot = Wa.sum()
                m1 = (Wa[:, None] * (Va == 1)).sum(0); m0 = tot - m1
                frac_false = np.where(truth == 1, m0, m1) / tot
                fa_rate = Q[frac_false >= 1 - eps].sum()
                rates.append(fa_rate); Wt.append(tot)
                bounds.append(rho * (math.log(1 / tot) + math.log(2 * math.sqrt(n) / delta)) / ((1 - eps) * n))
                # Occam union bound: w.p. 1-delta every alive p has err_D <= (ln 1/w(p) + ln 1/delta)/n
                ubounds.append(rho * float((Wa / tot * (np.log(1 / Wa) + math.log(1 / delta))).sum()) / ((1 - eps) * n))
            rates = np.array(rates)
            res[(t, eps)] = dict(mean=rates.mean(), q95=np.quantile(rates, 1 - delta), bound=np.median(bounds),
                                 ubound=np.median(ubounds), lnW=np.median(np.log(1 / np.array(Wt))), rho=rho)
    return res

# ---------------------------------------------------------------- (C) predictable queries x_t = t
def attack_C(N=1024, len_pstar=27, K=6, eps_list=(0.5, 0.25, 0.1), gaps=(-4, -2, 0, 2, 4, 8), n_data=20):
    """time-indexed: X={1..N}, x_t=t. truth = all zeros (honest p* of length len_pstar, e.g. 'period-m pattern + exceptions').
       Sleeper family: 'f + flip at t' of length len_pstar - gap.  Two submission policies:
       just-in-time (submit at t-1) vs bulk (all sleepers committed at round 0)."""
    out = {}
    for eps in eps_list:
        for gap in gaps:
            for policy in ("jit", "bulk"):
                ws = 2.0 ** -(len_pstar - gap); wp = 2.0 ** -len_pstar
                fa = ab = 0
                # bulk: at round t, alive sleepers = flips at t..N (those at <t died). jit: only flip at t.
                for t in range(n_data + 1, N + 1):
                    if policy == "jit":
                        wrong, right = ws, wp
                    else:
                        wrong, right = ws, wp + ws * (N - t)
                    tot = wrong + right
                    if wrong / tot >= 1 - eps: fa += 1
                    elif right / tot < 1 - eps: ab += 1
                out[(eps, gap, policy)] = (fa, ab)
    return out

if __name__ == "__main__":
    t0 = time.time()
    print("=== (A) P3: world-knowing adversary, chooses queries, submits one just-in-time sleeper per round (mode C) ===")
    print("d=10, N=1024, 20 initial data pts; honest p* = base + 2 exceptions (27 bits); adversary's sleeper = library-f (6 bits) + 1 flip (11 bits) = 17 bits")
    for submit in (False, True):
        res = attack_P3(submit=submit)
        print(f"  submissions {'ON ' if submit else 'OFF'}:")
        for eps, r in res.items():
            print(f"    eps={eps:<5} rounds after c*={r['rounds']:.0f}  errors={r['err']:.1f} (FA {r['fa']:.1f}, true-abstain {r['ab']:.1f})   P3 bound |p*|/log2(1/(1-eps)) = {r['bound']:.1f}   ratio = {r['err']/r['bound']:.1f}x")
    print(f"  [{time.time()-t0:.0f}s]")

    print("\n=== (B1) P2 in-distribution (rho=1): actual false-accept rate at round t vs stated bound vs Occam-union bound (delta=0.05, 200 trials) ===")
    res = attack_P2()
    for (t, eps), r in res.items():
        print(f"  t={t:<4} eps={eps:<5} actual mean={r['mean']:.5f} (95%q {r['q95']:.5f})   bound={r['bound']:.4f}   union={r['ubound']:.4f}   ln(1/W_t)={r['lnW']:.1f}   bound/actual={r['bound']/max(r['mean'],1e-9):.0f}x")
    print(f"  [{time.time()-t0:.0f}s]")

    print("\n=== (B2) P2 under shift: D=(1-a)Unif{x0=0}+a Unif(X), Q=Unif{x0=1}, rho=2/a; truth = x0^xj+2exc (31 bits), rival x_j (+exc) shorter, agrees on {x0=0} ===")
    t = 1000
    for a in (0.0005, 0.001, 0.003, 0.01, 0.03, 0.1, 0.3):
        res = attack_P2(t_list=(t,), eps_list=(0.5, 0.1), shift=a, trials=100)
        for (tt, eps), r in res.items():
            print(f"  t={t} alpha={a:<7} rho={r['rho']:.0f}  E[#off-shift pts]={a*(t-1)/2:.1f}  eps={eps:<4} actual FA rate={r['mean']:.3f} (95%q {r['q95']:.3f})   bound={r['bound']:.2f}   union={r['ubound']:.2f}")
    print(f"  [{time.time()-t0:.0f}s]")

    print("\n=== (C) predictable queries x_t=t (N=1024, |p*|=27): errors per policy; gap = |p*| - |sleeper| bits ===")
    res = attack_C()
    for eps in (0.5, 0.25, 0.1):
        print(f"  eps={eps}: bound={27/math.log2(1/(1-eps)):.0f}")
        for gap in (-4, -2, 0, 2, 4, 8):
            j = res[(eps, gap, 'jit')]; b = res[(eps, gap, 'bulk')]
            print(f"    gap={gap:>2}: just-in-time FA={j[0]:>4} abstain={j[1]:>4} | bulk-precommitted FA={b[0]:>4} abstain={b[1]:>4}")
    print(f"  [{time.time()-t0:.0f}s]")
