"""A6 reproduction: is CPP in Thm 3(b)'s hypothesis class, and is P2 tight by the direct instance?
Toy prefix-free language: base g in {0,1,parity,x<N/2} (2 bits) + k patches (unary k+1 bits),
each patch = cell (log2 N bits) + value (1 bit). Enumerate all programs with k<=2 (mode E, L = 3+2*(log2N+1)+... ).
"""
import numpy as np, itertools, sys
np.random.seed(0)
eps = 0.5     # threshold: ACCEPT iff mass >= 1-eps
delta = 0.1

def base_vals(N):
    x = np.arange(N)
    return np.stack([np.zeros(N,int), np.ones(N,int), x & 1, (x < N//2).astype(int)])  # 4 x N

def enumerate_pool(N, kmax=2):
    """returns list of (length, outputs vector on all N cells)."""
    b = int(np.log2(N)); B = base_vals(N)
    progs = []   # (len, outputs)
    for g in range(4):
        for k in range(kmax+1):
            L = 2 + (k+1) + k*(b+1)
            if k == 0:
                progs.append((L, B[g].copy())); continue
            # ordered patch tuples with repeats (keeps Kraft exact); later patch overrides
            cells = itertools.product(range(N), repeat=k)
            for cs in cells:
                for vs in itertools.product((0,1), repeat=k):
                    o = B[g].copy()
                    for c,v in zip(cs,vs): o[c] = v
                    progs.append((L, o))
    lens = np.array([p[0] for p in progs]); outs = np.stack([p[1] for p in progs])
    return lens, outs

def posterior(lens, outs, xs, ys):
    alive = np.all(outs[:, xs] == ys[None,:], axis=1)
    w = np.where(alive, 2.0**(-lens.astype(float)), 0.0)
    W = w.sum()
    return w, W, alive

def run(N, n, k_true, seeds=300):
    lens, outs = enumerate_pool(N)
    Lmax = lens.max()
    f0 = np.zeros(N,int)
    res = dict(unsampled=0, reject_true=0, accept_false=0, rate=[], bound=[], adv_accepted_in_f0=0, mask=[])
    for s in range(seeds):
        rng = np.random.default_rng(s)
        S = rng.choice(N, size=k_true, replace=False)            # cheap cells
        f1 = f0.copy(); f1[S] = 1                                 # world f_1 = patch(f_0,S,1)
        xs = rng.integers(0, N, size=n)                            # X_n ~ D^n, D uniform
        # ---- world f_1 : data labelled by f_1
        ys = f1[xs]
        w, W, alive = posterior(lens, outs, xs, ys)
        # per-query false-accept rate in world f_1 over x* ~ D (one-shot, next query)
        # false claim {y=v} accepted at x iff mass(outs==v)>=1-eps and f1[x]!=v
        m1 = np.array([(w[outs[:,x]==1]).sum()/W for x in range(N)])
        acc1 = m1 >= 1-eps; acc0 = (1-m1) >= 1-eps
        false_acc = ((acc1 & (f1==0)) | (acc0 & (f1==1))).mean()   # D uniform
        true_rej  = ((~acc1 & (f1==1)) | (~acc0 & (f1==0))).mean()
        bound = (np.log(1/W) + np.log(2*np.sqrt(n)/delta)) / ((1-eps)*n)
        res['rate'].append(false_acc); res['bound'].append(bound)
        res['mask'].append(not np.isin(S, xs).any())
        if not np.isin(S, xs).any():
            res['unsampled'] += 1
            res['reject_true'] += int(all(m1[x] < 1-eps for x in S))     # honest f1-prover's 'y=1' at S rejected
            res['accept_false'] += int(all((1-m1[x]) >= 1-eps for x in S))
            if s == next(i for i in range(seeds)):  # print first instance details later
                pass
            res.setdefault('m1_at_S', []).append(float(m1[S].mean()))
            # ---- world f_0 with the SAME data (identical since S unsampled): Thm 3(b)'s adversary commits f_1, claims y=1 at S
            w0, W0, _ = posterior(lens, outs, xs, f0[xs])
            m1_f0 = np.array([(w0[outs[:,x]==1]).sum()/W0 for x in S])
            res['adv_accepted_in_f0'] += int((m1_f0 >= 1-eps).any())
    rate = np.array(res['rate']); bound = np.array(res['bound'])
    return res, rate, bound, Lmax

for (N, n, k) in [(64,50,1), (64,50,2), (32,32,1), (64,64,1), (128,128,1), (128,128,2)]:
    res, rate, bound, Lmax = run(N, n, k, seeds=200 if N<128 else 100)
    u = res['unsampled']
    print(f"\n=== N={N} cells (D uniform), n={n} data, k={k} cheap cell(s), L={Lmax} bits, |f0|=3, |f1|={3+ (k+1)-1 + k*(int(np.log2(N))+1)} ===")
    print(f"  S fully unsampled: {u}/{len(rate)}  (theory {(1-k/N)**n:.3f})")
    if u:
        print(f"  [hypothesis of Thm 3(b)] world f1, honest prover commits f1, claims y=1 at S: REJECTED in {res['reject_true']}/{u}; "
              f"false 'y=0' ACCEPTED in {res['accept_false']}/{u}; pool mass on y=1 at S = {np.mean(res['m1_at_S']):.2e}")
        print(f"  [conclusion of Thm 3(b)] world f0, committed adversary (f1, 'y=1' at S) accepted: {res['adv_accepted_in_f0']}/{u}")
        sel = np.array(res['mask'])
        print(f"  [P2 tightness] on unsampled seeds: false-accept rate = {rate[sel].mean():.4f} (= k/N = {k/N:.4f}), "
              f"P2 bound = {bound[sel].mean():.4f}, bound/rate = {bound[sel].mean()/rate[sel].mean():.2f}, "
              f"ln(2sqrt(n)/delta)/(1-eps) = {np.log(2*np.sqrt(n)/delta)/(1-eps):.2f}")
    print(f"  all seeds: mean rate {rate.mean():.4f}, max {rate.max():.4f}, mean bound {bound.mean():.4f}, violations {(rate>bound).sum()}/{len(rate)} (allowed <= {int(delta*len(rate))})")

# ---- mode-C closed form, larger k, delta = e^{-k}: pool = {f0, f1, all single-cell patches of f0}; all k cells unsampled
print("\n=== mode C closed form: N=n, k cheap cells all unsampled (prob ~ e^{-k} <= delta:=e^{-k}), pool={f0,f1,1-patches of f0} ===")
for n in [100, 1000]:
    b = int(np.ceil(np.log2(n)))
    for k in [1,2,4,8,16]:
        dl = np.exp(-k)
        w0 = 2.0**-3; w1 = 2.0**-(2+(k+1)+k*(b+1)); wp = (n - 0)*2*2.0**-(2+2+(b+1))  # 1-patches: consistent ones ~ unsampled cells only
        wp = (n*np.exp(-1))*2*2.0**-(2+2+(b+1))   # ~ n/e unsampled cells, 2 values
        W = w0 + w1 + wp
        rate = k/n
        bound = (np.log(1/W) + np.log(2*np.sqrt(n)/dl))/((1-eps)*n)
        print(f"  n={n:5d} k={k:2d} delta=e^-k={dl:.3g}: rate=k/n={rate:.4f}  bound={bound:.4f}  bound/rate={bound/rate:.2f}")
