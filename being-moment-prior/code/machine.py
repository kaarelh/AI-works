"""Analysis of the small-machine runs (bfworld.c): the whole two-part prior on
one concrete machine.

Usage: python3 machine.py ../results/bf_mc.txt ../results/bf_exact9.txt
Writes ../results/machine.out and machine.json next to the input.

Notation (probabilities over a uniformly random command tape):
  A(n)  the machine halts after exactly n events
  B(n)  it loops for ever after exactly n events, with no further event
  E     it loops for ever with events in the loop
  G(N)  as a pointer on a completed history of N being-moments: it attempts an
        advance past the end and later halts (so it stops at being-moment N)

As a world:   total N, completed with probability A(N), not completed with
              probability B(N); N = infinity with probability E.
As a stopping pointer:            sigma(n) = A(n), n >= 1.
As a completed-history pointer:   sigma_c(n | N) = A(n) for n < N, A(N) + G(N) for n = N.
"""
import json
import math
import os
import sys

import bfref

mc_path, ex_path = sys.argv[1], sys.argv[2]
mc = bfref.load(mc_path)
ex = bfref.load(ex_path)
n_s = mc["samples"]
NG = mc["NG"]
lines = []
res = {}


def say(s=""):
    lines.append(s)
    print(s)


def pm(count):
    """estimate and one binomial standard error"""
    p = count / n_s
    return p, math.sqrt(max(p * (1 - p), 0) / n_s)


# ------------------------------------------------------------------ cross-check
say("1. Monte Carlo against exact enumeration")
tot = ex["samples"]
L = ex["lchk"]
assert mc["lchk"] == L
zs = []


def cmp(name, k, mcv, exv):
    p = exv / tot
    if p * n_s < 25:
        return
    z = (mcv - p * n_s) / math.sqrt(p * (1 - p) * n_s)
    zs.append((abs(z), name, k, mcv / n_s, p))


# bfworld keeps the restricted tallies aL, bL only for fewer than NL events (301 unless the file says otherwise)
NL = mc.get("NL", 301)
skipped = [("A", k) for k, v in ex["a"].items() if k >= NL and v / tot * n_s >= 25] + \
          [("B", k) for k, v in ex["b"].items() if k >= NL and v / tot * n_s >= 25]
for k, v in ex["a"].items():
    if k < NL:
        cmp("A", k, mc["aL"].get(k, 0), v)
for k, v in ex["b"].items():
    if k < NL:
        cmp("B", k, mc["bL"].get(k, 0), v)
cmp("E", 0, mc["infL"], ex["inf"])
for k, v in ex["g"].items():
    cmp("G", k, mc["gL"].get(k, 0), v)
say(f"   exact: all 8^{L} = {tot} tapes of {L} commands; resolved without reading more: "
    f"{1 - ex['more'] / tot:.6f} of the mass")
say(f"   Monte Carlo: {n_s} random tapes, seed {mc['seed']}; the tallies of outcomes reached within {L} commands")
say("   are compared with the exact masses, for the statistics with at least 25 expected counts.")
if skipped:
    say(f"   (not compared, because these tallies are kept only for fewer than {NL} events: "
        + ", ".join(f"{nm}({k})" for nm, k in sorted(skipped, key=lambda t: t[1])) + ")")
res["crosscheck"] = {"exact_resolved": 1 - ex["more"] / tot}
for label, names in [("A(n), B(n), E", ("A", "B", "E")), ("G(N)", ("G",))]:
    sub = sorted(z for z in zs if z[1] in names)
    worst = sub[-1]
    mz2 = sum(z[0] ** 2 for z in sub) / len(sub)
    say(f"   {label:14s}: {len(sub):4d} statistics, largest |z| = {worst[0]:.2f} at {worst[1]}({worst[2]}), mean z^2 = {mz2:.3f}")
    res["crosscheck"][label] = {"n": len(sub), "max_abs_z": worst[0], "mean_z2": mz2}
say("   (the G(N) for different N are tallied from the same tapes and are strongly correlated,")
say("    so their mean z^2 is not expected to be close to 1)")
und = mc["cap"] + mc["over"] + mc["more"]
say(f"   undecided Monte Carlo runs (step cap or too many commands): {und}"
    f"; runs with more than 69999 events: {mc['a_over'] + mc['b_over']}")
res["undecided"] = und
say()

# ------------------------------------------------------------------ the world prior
A = {k: v / n_s for k, v in mc["a"].items()}
B = {k: v / n_s for k, v in mc["b"].items()}
E = mc["inf"] / n_s
G = {k: v / n_s for k, v in mc["g"].items()}
Gund = {k: v / n_s for k, v in mc["g_und"].items()}

sumA = sum(A.values())
sumB = sum(B.values())
say("2. The machine as a world")
say(f"   halts (completed history)        {sumA:.6f}     of which with no being-moment {A.get(0, 0):.6f}")
say(f"   loops silently (not completed)   {sumB:.6f}     of which with no being-moment {B.get(0, 0):.6f}")
say(f"   infinitely many being-moments    {E:.6f}  +- {pm(mc['inf'])[1]:.6f}")
nonempty = sumA - A.get(0, 0) + sumB - B.get(0, 0) + E
say(f"   worlds with at least one being-moment: {nonempty:.6f}; of these, infinite: {E / nonempty:.4f}")
res["world"] = {"halt": sumA, "silent": sumB, "inf": E, "A0": A.get(0, 0), "B0": B.get(0, 0),
                "inf_given_nonempty": E / nonempty}
LamF = {}                      # finite totals N >= 1
for k in set(A) | set(B):
    if k >= 1:
        LamF[k] = A.get(k, 0) + B.get(k, 0)
say("   the commonest finite totals N >= 1 (probability):")
top = sorted(LamF.items(), key=lambda kv: -kv[1])[:24]
say("     " + "  ".join(f"{k}: {v:.2e}" for k, v in top))
res["world"]["top_totals"] = top
fin = sum(LamF.values())
for lo, hi in [(1, 1), (2, 10), (11, 100), (101, 1000), (1001, 10 ** 9)]:
    s = sum(v for k, v in LamF.items() if lo <= k <= hi)
    say(f"   finite total in [{lo}, {hi}]: {s:.6f}  ({s / fin:.4f} of the finite non-empty worlds)")
    res["world"][f"N_{lo}_{hi}"] = s
say()

# ------------------------------------------------------------------ the pointer
say("3. The machine as a stopping pointer: sigma(n) = A(n)")
S_inf = sum(v for k, v in A.items() if k >= 1)
say(f"   total pointer mass of an infinite clock world, sum over n >= 1 of A(n): {S_inf:.6f}")
say(f"   share of rank 1: {A[1] / S_inf:.4f}   ranks 1-2: {(A[1] + A[2]) / S_inf:.4f}   ranks 1-4: "
    f"{sum(A.get(k, 0) for k in range(1, 5)) / S_inf:.4f}   ranks above 10: {sum(v for k, v in A.items() if k > 10) / S_inf:.5f}")
say("   A(n) for n = 1..12: " + "  ".join(f"{A.get(k, 0):.2e}" for k in range(1, 13)))
topA = sorted(((k, v) for k, v in A.items() if k > 12), key=lambda kv: -kv[1])[:16]
say("   the largest A(n) for n > 12: " + "  ".join(f"{k}: {v:.2e}" for k, v in topA))
res["pointer"] = {"S_inf": S_inf, "share_rank1": A[1] / S_inf,
                  "share_above10": sum(v for k, v in A.items() if k > 10) / S_inf,
                  "A_1_12": [A.get(k, 0) for k in range(1, 13)], "top_gt12": topA}
say("   by doubling k (ranks 2^k .. 2^(k+1)-1), share of the pointer mass:")
row = []
for k in range(0, 14):
    s = sum(v for n, v in A.items() if (1 << k) <= n < (1 << (k + 1)))
    row.append(s / S_inf)
say("     " + "  ".join(f"k={k}: {v:.2e}" for k, v in enumerate(row)))
res["pointer"]["doubling_shares"] = row
say()

say("4. The pointer on a completed history: the extra weight G(N) of the last being-moment")
say("   G(N): " + "  ".join(f"N={N}: {G.get(N, 0):.3e}" for N in (1, 2, 3, 4, 8, 15, 16, 17, 32, 100, 240, 256, 300)))
say(f"   G(N)/A(1), the price of 'the last' relative to 'the first': N=3: {G[3] / A[1]:.4f}  N=16: {G[16] / A[1]:.4f}  "
    f"N=100: {G[100] / A[1]:.4f}  N=300: {G[300] / A[1]:.4f}")
say(f"   undecided forks at N=16: {Gund.get(16, 0):.2e}")
res["completed"] = {"G": {N: G.get(N, 0) for N in (1, 2, 3, 4, 8, 15, 16, 17, 32, 100, 240, 256, 300)},
                    "G16_over_A1": G[16] / A[1], "G100_over_A1": G[100] / A[1]}
say("   pointer mass inside a world of N being-moments: shares of the first, the middle (ranks 2..N-1), the last")
for N in (16, 32, 61, 256):
    S = sum(A.get(k, 0) for k in range(1, N + 1))
    mid = sum(A.get(k, 0) for k in range(2, N))
    Sc = S + G.get(N, 0)
    say(f"     N={N:4d}  stopping:  first {A[1] / S:.4f}  middle {mid / S:.4f}  last {A.get(N, 0) / S:.2e}   |   "
        f"completed:  first {A[1] / Sc:.4f}  middle {mid / Sc:.4f}  last {(A.get(N, 0) + G.get(N, 0)) / Sc:.4f}"
        f"   (SSA: {1 / N:.4f}, {(N - 2) / N:.4f}, {1 / N:.4f})")
    res["completed"][f"world_{N}"] = {"stop": [A[1] / S, mid / S, A.get(N, 0) / S],
                                      "comp": [A[1] / Sc, mid / Sc, (A.get(N, 0) + G.get(N, 0)) / Sc]}
say("   the Doomsday likelihood ratio on this machine: the weight of rank n in a completed world of exactly n")
say("   being-moments, A(n) + G(n), divided by its weight A(n) in any longer world; in bits; and the price of")
say("   counting to n and of 'the last', in bits relative to rank 1")
say("       n      A(n)   (+- rel. s.e.)      G(n)     ratio    bits   log2 A(1)/A(n)   log2 A(1)/G(n)")
res["completed"]["doomsday_ratio"] = {}
for n in (2, 4, 8, 16, 17, 32, 61, 64, 100, 128, 200, 256, 300):
    if A.get(n, 0) <= 0 or G.get(n, 0) <= 0:
        continue
    rel = 1 / math.sqrt(A[n] * n_s)
    ratio = (A[n] + G[n]) / A[n]
    say(f"     {n:3d}   {A[n]:.3e}   ({rel:.3f})      {G[n]:.3e}   {ratio:9.1f}   {math.log2(ratio):5.2f}"
        f"   {math.log2(A[1] / A[n]):8.2f}   {math.log2(A[1] / G[n]):12.2f}")
    res["completed"]["doomsday_ratio"][n] = {"A": A[n], "G": G[n], "ratio": ratio, "bits": math.log2(ratio),
                                             "rel_se_A": rel}
say("   the same for a whole doubling: the pointer mass D_k of the ranks 2^k .. 2^(k+1)-1 in a completed world of")
say("   exactly N = 2^(k+1)-1 being-moments, D_k + G(N), divided by D_k (its mass in any longer world)")
res["completed"]["doubling_ratio"] = {}
for k in range(1, 9):
    N = 2 ** (k + 1) - 1
    if N > NG:
        break
    Dk = sum(A.get(n, 0) for n in range(2 ** k, N + 1))
    ratio = (Dk + G[N]) / Dk
    say(f"     k={k}  N={N:3d}   D_k = {Dk:.3e}   G(N) = {G[N]:.3e}   ratio {ratio:7.2f}   bits {math.log2(ratio):5.2f}")
    res["completed"]["doubling_ratio"][k] = {"N": N, "D": Dk, "G": G[N], "ratio": ratio, "bits": math.log2(ratio)}
say()

# ------------------------------------------------------------------ the prior on being-moments
say("5. The prior on being-moments")
maxn = max(A)
cum = [0.0] * (maxn + 2)            # cum[n] = sum of A(k) for 1 <= k <= n
for n in range(1, maxn + 1):
    cum[n] = cum[n - 1] + A.get(n, 0.0)


def S_upto(x):
    """pointer mass of the ranks 1..floor(x)"""
    return cum[min(int(x), maxn)]


# the bins of the fraction r = rank/total used for the table of its distribution
RBINS = ["r = 0 (infinite world)", "0 < r <= 0.01", "0.01 < r <= 0.1", "0.1 < r < 0.5", "r = 1/2",
         "0.5 < r < 1", "r = 1 (last or only)"]


def prior(completed_pointers):
    """returns dict of masses; weights Lam(world) * sigma(rank)"""
    out = {"inf": E * S_inf, "fin": 0.0, "r1": 0.0, "rank1": E * A[1], "small": 0.0,
           "large": 0.0, "large_r1": 0.0, "large_early": 0.0, "large_first": 0.0}
    rb = [0.0] * len(RBINS)
    rb[0] = E * S_inf
    for N, lam in LamF.items():
        S = S_upto(N)
        wlast = A.get(N, 0)
        extra = 0.0
        if completed_pointers and N in A:
            # only the completed part A(N) of the worlds of total N gets the extra pointer
            extra = A[N] * G.get(N, 0)
        w = lam * S + extra
        out["fin"] += w
        out["r1"] += lam * wlast + extra
        out["rank1"] += lam * A[1] + (extra if N == 1 else 0.0)   # in a world of one, the last is the first
        if N <= 10:
            out["small"] += w
        if N >= 12:
            out["large"] += w
            out["large_r1"] += lam * wlast + extra
            out["large_first"] += lam * A[1]
            out["large_early"] += lam * S_upto(N // 8)
        # distribution of r = n/N; integer arithmetic for the bin edges
        c001, c01 = S_upto(N // 100), S_upto(N // 10)
        half = A.get(N // 2, 0.0) if N % 2 == 0 else 0.0
        below_half = S_upto((N - 1) // 2)              # ranks n with 2n < N
        rb[1] += lam * c001
        rb[2] += lam * (c01 - c001)
        rb[3] += lam * (below_half - c01) if (N - 1) // 2 >= N // 10 else 0.0
        if N >= 2:
            rb[4] += lam * half
            rb[5] += lam * (S_upto(N - 1) - S_upto(N // 2))
        rb[6] += lam * wlast + extra
    out["rbins"] = rb
    return out


for name, flag in [("stopping pointers everywhere (mu)", False),
                   ("completed-history pointers where the world halts (mu^c)", True)]:
    p = prior(flag)
    Z = p["inf"] + p["fin"]
    say(f"   {name}:  Z = {Z:.6f}")
    say(f"     in a world with infinitely many being-moments (r = 0): {p['inf'] / Z:.4f}")
    say(f"     in a world with at most 10 being-moments:              {p['small'] / Z:.4f}")
    say(f"     in a finite world with at least 12:                    {p['large'] / Z:.6f}")
    say(f"     of rank 1 (the first being-moment of its world):       {p['rank1'] / Z:.4f}")
    say(f"     r = 1 (the last, or the only, being-moment):           {p['r1'] / Z:.4f}")
    say(f"     given a finite world of at least 12 being-moments:  first {p['large_first'] / p['large']:.4f}   "
        f"r <= 1/8 {p['large_early'] / p['large']:.4f}   last (r = 1) {p['large_r1'] / p['large']:.4f}")
    rb = p.pop("rbins")
    assert abs(sum(rb) - Z) < 1e-9 * Z, (sum(rb), Z)
    say("     distribution of the fraction r:  " + ";  ".join(f"{lab}: {v / Z:.4f}" for lab, v in zip(RBINS, rb)))
    res["rbins_completed" if flag else "rbins_stopping"] = {lab: v / Z for lab, v in zip(RBINS, rb)}
    res["prior_completed" if flag else "prior_stopping"] = {k: v / Z for k, v in p.items()} | {
        "Z": Z, "large_first_given_large": p["large_first"] / p["large"],
        "large_early_given_large": p["large_early"] / p["large"],
        "large_last_given_large": p["large_r1"] / p["large"]}
n_large_halt = sum(v for k, v in A.items() if k > NG)
# what the missing pointer 'the last' would add in those worlds, taking G(N) = G(NG) there
missing = n_large_halt * G[NG]
pcm = res["prior_completed"]
say(f"   (completed worlds with more than {NG} being-moments, for which G was not computed, have world-prior mass {n_large_halt:.2e};")
say(f"    with G(N) = G({NG}) there, the pointer 'the last' would add {missing:.2e} to Z of mu^c, a relative {missing / pcm['Z']:.1e},")
say(f"    and {100 * missing / (pcm['large'] * pcm['Z']):.3f} percentage points to 'last, given a finite world of at least 12')")
res["large_halt_mass"] = n_large_halt
res["large_halt_missing_last_points"] = 100 * missing / (pcm["large"] * pcm["Z"])
say()

out_dir = os.path.dirname(os.path.abspath(mc_path))
tag = "" if len(sys.argv) < 4 else "_" + sys.argv[3]
with open(os.path.join(out_dir, f"machine{tag}.out"), "w") as f:
    f.write("\n".join(lines) + "\n")
with open(os.path.join(out_dir, f"machine{tag}.json"), "w") as f:
    json.dump(res, f, indent=1, sort_keys=True, default=str)
