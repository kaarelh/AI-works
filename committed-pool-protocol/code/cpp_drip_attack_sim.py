"""
drip_attack_sim.py -- attacks on CPP's aggregate guarantee P3/P4/P6 (cpp_draft.md).

Literal implementation of the CPP spec: pool of (program, length, commit round); Alive_t =
committed before t and consistent with ALL past outcomes; vote = Kraft-weighted fraction;
ACCEPT iff m >= 1-eps; elimination on outcome; submissions allowed at any time.

Instance ("private-point language"): X = {0..M-1}, Y = {0,1}, f = 0 everywhere.
  p*  = '0' + l zero bits          length l+1   computes f            (the honest lifetime-correct program)
  q_i = '1' + (l-b)-bit index i    length l+1-b computes [x == i]     (M = 2^(l-b) of them; prefix-free)
Queries x_t = t-1 (predictable: "the next y"; or prover-chosen -- P3 allows any queries).
Drip adversary: submits q_{x_t} during round t-1 (eligible at t), never earlier. Claims {1} (false);
honest side claims {0} (true).
Runs: (A) mode C raw Kraft (the draft)  (B) mode E: all q_i in the pool from c=0
      (C) mode C with entry-scaling (C3's repair: newcomer enters at 2^-|q| * W_t)
      (D) lag Delta, mode E, pool {p*, q==1}          (E) no p* in the pool.
"""
import numpy as np

def bound(lp, eps): return lp / np.log2(1 / (1 - eps))

def run_cpp(M, progs, submit_at, queries, eps, claims_false, claims_true, lag=0, entry_scaled=False):
    """progs: list of (vec over X, length). submit_at[i] = round at which program i is submitted
    (0 = before the protocol). Returns (#false accepts, #true-claim abstentions, #rounds)."""
    n = len(progs); V = np.array([p[0] for p in progs]); L = np.array([p[1] for p in progs], float)
    w = 2.0 ** -L
    c = np.array(submit_at)                         # commit round
    alive = np.ones(n, bool); entered = np.zeros(n, bool)
    ys = []; xs = []
    fa = ab = 0
    T = len(queries)
    for t in range(1, T + 1):
        x = queries[t - 1]; xs.append(x); y_true = 0
        # programs submitted during round t-1 (c = t-1) are eligible from t; consistency with all past
        new = (c == t - 1) & ~entered
        if entry_scaled and t > 1:                       # seed pool (c=0) at raw Kraft; later entrants
            Wt = w[alive & entered].sum()                # scale by the alive mass they join (C3 rule)
            for i in np.where(new)[0]:
                w[i] = 2.0 ** -L[i] * Wt
        entered |= new
        # outcomes that have arrived: rounds s <= t-1-lag
        s = t - 2 - lag                                  # the one round whose outcome newly arrives
        if 0 <= s < len(ys):
            alive &= ~(V[:, xs[s]] != ys[s])
        elig = alive & entered & (c < t)
        W = w[elig].sum()
        if W > 0:
            mF = w[elig & (V[:, x] == 1)].sum() / W   # claim {1}
            mT = w[elig & (V[:, x] == 0)].sum() / W   # claim {0}
            if mF >= 1 - eps: fa += 1
            if mT < 1 - eps: ab += 1
        else:
            ab += 1
        ys.append(y_true)
    return fa, ab, T

def private_point_instance(l, b):
    M = 2 ** (l - b)
    X = np.arange(M)
    pstar = (np.zeros(M, int), l + 1)
    qs = [((X == i).astype(int), l + 1 - b) for i in range(M)]
    return M, pstar, qs

if __name__ == "__main__":
    print("=== (A) drip attack, mode C, raw Kraft (the draft's P3) ===")
    for l, b, eps in [(14, 1, 0.5), (14, 4, 0.1), (10, 1, 0.5)]:
        M, pstar, qs = private_point_instance(l, b)
        progs = [pstar] + qs
        submit = [0] + [i for i in range(M)]           # q_i submitted during round i (x_{i+1} = i)
        queries = list(range(M))
        fa, ab, T = run_cpp(M, progs, submit, queries, eps, None, None)
        print(f"|p*|={l+1} |q|={l+1-b} eps={eps} M={M}: false accepts={fa}, true-claim abstentions={ab}, "
              f"rounds={T}; claimed bound={bound(l+1,eps):.1f}; additive bound 2^|p*|(1-eps)/eps={2**(l+1)*(1-eps)/eps:.0f}")

    print("\n=== (B) same instance, mode E (all q_i committed at 0) ===")
    for l, b, eps in [(14, 1, 0.5), (14, 4, 0.1)]:
        M, pstar, qs = private_point_instance(l, b)
        fa, ab, T = run_cpp(M, [pstar] + qs, [0] * (M + 1), list(range(M)), eps, None, None)
        print(f"|p*|={l+1} eps={eps}: false accepts={fa}, abstentions={ab}, bound={bound(l+1,eps):.1f}")

    print("\n=== (C) drip attack under entry-scaling (C3 repair) ===")
    for l, b, eps in [(14, 1, 0.5), (14, 4, 0.1), (14, 10, 0.1)]:
        M, pstar, qs = private_point_instance(l, b)
        submit = [0] + [i for i in range(M)]
        fa, ab, T = run_cpp(M, [pstar] + qs, submit, list(range(M)), eps, None, None, entry_scaled=True)
        print(f"|p*|={l+1} |q|={l+1-b} eps={eps}: false accepts={fa}, abstentions={ab}, "
              f"bound (|p*|+log2 e)/log2(1/(1-eps))={bound(l+1+np.log2(np.e),eps):.1f}")

    print("\n=== (D) outcome lag Delta, mode E, pool {p*, q==1}, |p*|=2, |q|=1, eps=1/2 ===")
    for lag in [0, 1, 2, 5, 10]:
        M = 64
        progs = [(np.zeros(M, int), 2), (np.ones(M, int), 1)]
        fa, ab, T = run_cpp(M, progs, [0, 0], list(range(M)), 0.5, None, None, lag=lag)
        print(f"lag={lag}: false accepts={fa} (claimed bound |p*|=2; C6 Thm4 says Delta*bound)")

    print("\n=== (E) no lifetime-correct program in the pool (pre-p* phase), mode C ===")
    l, b = 10, 1
    M, pstar, qs = private_point_instance(l, b)
    submit = [i for i in range(M)]
    fa, ab, T = run_cpp(M, qs, submit, list(range(M)), 0.5, None, None)
    print(f"adversary-only pool, {T} rounds: false accepts={fa}  (P3/P4/P6 say nothing here)")
