"""Ownership/clock/channel attacks on the Committed Pool Protocol (CPP) draft.
Mass-ledger simulation (no actual programs needed: the vote depends only on Kraft masses).

Setup: honest pool holds lifetime-correct p* with |p*| = |f| + s (it is correct but not the
shortest; the adversary knows f). Adversary chooses queries (P7: "if the prover chooses x_t,
P2 is void and only P3 remains"). Each round t it submits, just before x_t is revealed, a fresh
program g_t = "f except at x_t -> v", |g_t| = |f| + c + ell(t), ell = Elias-gamma length of the
cheap query index t; g_t is consistent with all past data (x_t fresh), eligible at round t? No:
c(g_t)=t-1 < t, eligible. It disagrees with f only at x_t. Claim P={v}; accepted iff its share
of alive mass >= 1-eps. Feedback eliminates g_t. Repeat.
Ledgers: raw Kraft (the draft) vs entry-scaled (C3: newcomer weight 2^{-|q|} * W_{c(q)}).
"""
import numpy as np

def elias_gamma_len(t):
    return 2*int(np.floor(np.log2(t))) + 1

def run(s, c=2, eps=0.5, T=10**6, ledger="raw", lag=1, reveal_prob=1.0, seed=0):
    rng = np.random.default_rng(seed)
    H = 2.0**(-s)              # honest alive mass, in units of 2^{-|f|}
    adv_alive = []             # list of (mass, round eliminated at) for lag handling
    false_acc = 0
    p3_bound = s / np.log2(1/(1-eps))  # |p*|/log2(1/(1-eps)) minus the |f| part; |p*|-|f|=s only; we report s
    for t in range(1, T+1):
        # adversary's fresh raw mass this round
        a = 2.0**(-(c + elias_gamma_len(t)))
        # remove adversary programs whose outcome has now been revealed
        adv_alive = [(m, tr) for (m, tr) in adv_alive if tr > t]
        W_alive = H + sum(m for m, _ in adv_alive)
        eff = a if ledger == "raw" else a * W_alive
        # alive adversary programs from earlier rounds agree with f at x_t (their exception is elsewhere),
        # so they vote AGAINST the false claim.
        share = eff / (eff + W_alive)
        if share >= 1 - eps:
            false_acc += 1
            revealed = rng.random() < reveal_prob
            if revealed:
                adv_alive.append((eff, t + lag))   # eliminated once y_t arrives, lag rounds later
            else:
                adv_alive.append((eff, np.inf))    # never revealed: sleeper stays alive
        else:
            break  # once fresh mass can no longer win, it never will (a decreases in t)
        if false_acc > 10**6:
            break
    return false_acc

if __name__ == "__main__":
    print("Replenishment attack, chosen queries, eps=1/2, c=2 overhead bits, exact feedback each round")
    print(" s=|p*|-|f|   P3 claims <= |p*|   raw-Kraft false accepts   entry-scaled false accepts")
    for s in [8, 12, 16, 20, 24, 30]:
        raw = run(s, ledger="raw", T=10**7)
        es  = run(s, ledger="entry")
        print(f"  {s:3d}          |f|+{s}            {raw:10d}                 {es}")
    print()
    print("Lag attack: PRE-COMMITTED (c=0) chain of sleepers g_j = 'f except on block A_j -> v', |A_j| = Delta,")
    print(" A_j = Delta consecutive cheap points at position 4^j (Elias-gamma cost 4j+1 bits), outcomes revealed Delta rounds late.")
    print(" Both ledgers coincide at c=0. Count false accepts vs P3's |p*| and C6 Thm 4's Delta*|p*|.")
    for s in [16, 24, 32]:
        for lag in [1, 4, 16]:
            H = 2.0**(-s); c=2
            masses = [2.0**(-(c + elias_gamma_len(lag) + 4*j+1)) for j in range(1, 200)]
            masses = [m for m in masses if m > 0]
            assert sum(masses) <= 1
            alive = masses[:]; acc = 0
            for j in range(len(masses)):
                # block j: queries in A_j; disagreeing mass = alive[j]; others (alive[k], k>j) agree with f
                others = H + sum(alive[j+1:])
                if alive[j]/(alive[j]+others) >= 0.5:
                    acc += lag        # Delta accepts before y arrives and g_j is eliminated
                else:
                    break
            print(f"  s={s:2d} Delta={lag:2d}: false accepts={acc:4d}   (P3 says <= |f|+{s}; C6 says <= Delta*|p*|)")
    print()
    print("Pre-committed fresh-per-round family (every g_t at round 0, raw ledger):")
    s=16; c=2; T=2000
    masses = np.array([2.0**(-(c+elias_gamma_len(t))) for t in range(1,T+1)])
    H = 2.0**(-s); acc=0; alive=masses.copy()
    for t in range(T):
        others = H + alive[t+1:].sum()
        if alive[t]/(alive[t]+others) >= 0.5: acc+=1
    print(f"  false accepts = {acc}  (halving argument applies; P3 holds for the pre-committed pool)")
    print()
    print("Selective revelation (accepted round's outcome never produced), entry-scaled ledger, s=16:")
    # a sleeper family: one program 'f except on A -> v', |A| = k cheap points, mass 2^{-(c+K(A))}; never eliminated
    # each x in A gives a false accept forever: count = k per sleeper, unbounded in k (K(A) ~ log k for A = {1..k}).
    for s in [16, 30]:
      H=2.0**(-s)
      for k in [10, 100, 1000, 10000]:
        mA = 2.0**(-(c+elias_gamma_len(k)))  # A = the first k cheap points
        share = mA/(mA+H)
        print(f"  s={s} k={k}: sleeper share={share:.3f} -> {k if share>=0.5 else 0} false accepts, none scored by P3")
