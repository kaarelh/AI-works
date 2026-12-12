"""Numeric verification of the algebra behind the G1-G4 verdicts for the
Exhibited-Posterior Protocol draft.

Everything here is pure mass accounting: programs are abstracted to
(length, alive-interval, value-at-x*) tuples, which is all the claims use.
"""
import math
from itertools import product
import random

log2 = math.log2

print("=" * 72)
print("PART 1: G1 counterexample (raw-Kraft entry weights, adaptive junk)")
print("=" * 72)
# p* : length k=10, consistent forever, submitted at t=0.
# junk1: length 3, submitted after round 1 (consistent with D_1), wrong at round 2.
# junk2: length 4, submitted after round 2 (consistent with D_2), wrong at round 3.
# All other rounds: only consistent survivors present -> mixture predicts
# deterministically correctly -> 0 loss. Kraft feasibility:
k = 10
kraft_total = 2**-k + 2**-3 + 2**-4
print(f"Kraft mass used by {{p*, junk1, junk2}} = {kraft_total:.4f}  (<= 1: {kraft_total <= 1})")

W_true = 2.0**-k
# round 2: consistent set = {p*, junk1}; correct-value mass = p* only
loss2 = log2((W_true + 2**-3) / W_true)
# junk1 now inconsistent, dropped. round 3: consistent set = {p*, junk2}
loss3 = log2((W_true + 2**-4) / W_true)
total_loss_bits = loss2 + loss3
claimed_bound_bits = k  # min over submitted models of (loss + |model|) = 0 + 10 bits
print(f"loss at round 2 = log2(1+2^{k-3}) = {loss2:.4f} bits")
print(f"loss at round 3 = log2(1+2^{k-4}) = {loss3:.4f} bits")
print(f"TOTAL online mixture log-loss = {total_loss_bits:.4f} bits")
print(f"G1's claimed bound            = {claimed_bound_bits} bits")
print(f"G1 VIOLATED with 2 adaptive poly submissions: {total_loss_bits > claimed_bound_bits}")

# scaling of the attack: S junk pieces of length ~log2(S)+1 (prefix-free feasible)
for S in [4, 16, 256]:
    ell = int(log2(S)) + 1          # S codewords of length ell exist iff S <= 2^ell
    per = log2(1 + 2**(k - ell))
    print(f"  S={S:4d} junk pieces of length {ell:2d}: excess ~ {S*per:8.1f} bits "
          f"(claimed bound stays {k})")

print()
print("=" * 72)
print("PART 2: G1 repair — entry-scaled weights (new q enters with 2^-|q| * W_t)")
print("=" * 72)
# Same attack. Junk enters scaled by current surviving mass, so relative mass
# is 2^-|q| regardless of how depleted the normalizer is.
loss2_s = log2(1 + 2**-3)
loss3_s = log2(1 + 2**-4)
overhead = sum(log2(1 + 2**-l) for l in [10, 3, 4])   # total entry inflation
print(f"attack losses now: {loss2_s:.4f} + {loss3_s:.4f} = {loss2_s+loss3_s:.4f} bits")
print(f"repaired bound: |p*| + sum ln(1+2^-|q|) = {k} + {overhead:.4f} bits; "
      f"holds: {loss2_s+loss3_s <= k + overhead}")
print("(general: sum over ALL submissions ln(1+2^-|q|) <= sum 2^-|q| <= 1 nat by Kraft)")

print()
print("=" * 72)
print("PART 3: G2 one-pass patch closure — claimed constant 2^D-1 is violated")
print("=" * 72)
# Language constants: Delta(v) = c_L + |code(x*)| + |code(v)|
cL, cx = 4, 6
codes = {"v0": 2, "v": 2, "w": 2}          # prefix-free value codes, Kraft 3/4 <= 1
Delta = {u: cL + cx + codes[u] for u in codes}
sigma = sum(2.0**-Delta[u] for u in codes)
print(f"Delta = {Delta}, sigma = sum 2^-Delta(v') = {sigma:.6e}")

# adversarial exhibit: ALL submitted mass on v0
A = {"v0": 1.0, "v": 0.0, "w": 0.0}
Atot = sum(A.values())
B = {u: A[u] + (2.0**-Delta[u]) * Atot for u in codes}   # one patch pass
odds = B["v0"] / B["v"]
claimed = 2.0**Delta["v"] - 1
corrected = (1 + sigma) * 2.0**Delta["v"] - 1
print(f"one-pass odds(v0:v)      = {odds:.3f}")
print(f"claimed bound 2^D(v)-1   = {claimed:.3f}   VIOLATED: {odds > claimed}")
print(f"corrected (1+s)2^D(v)-1  = {corrected:.3f}   holds:   {odds <= corrected}")

# random-A stress test of the corrected one-pass bound, unequal code lengths
random.seed(0)
codes2 = {"v0": 1, "v": 3, "w": 4}
D2 = {u: cL + cx + codes2[u] for u in codes2}
s2 = sum(2.0**-D2[u] for u in codes2)
ok = True
for _ in range(20000):
    A2 = {u: random.random() * random.choice([1, 1e-6, 1e6]) for u in codes2}
    T2 = sum(A2.values())
    B2 = {u: A2[u] + (2.0**-D2[u]) * T2 for u in codes2}
    Btot = sum(B2.values())
    for a, b in product(codes2, repeat=2):
        if a != b and B2[a] / B2[b] > (1 + s2) * 2.0**D2[b] - 1 + 1e-9:
            ok = False
print(f"random stress (20000 draws, all ordered pairs): corrected bound holds: {ok}")

print()
print("=" * 72)
print("PART 4: G2 analytic (infinite same-x* tower) closure — claimed constant EXACT")
print("=" * 72)
# Family of host q: base 2^-|q|; level-j towers ending in v carry
# 2^-|q| sigma^(j-1) 2^-Delta(v) (last-clause-wins). Geometric sums give
#   B_v = A_v + A*2^-Delta(v)/(1-sigma),  B = A/(1-sigma)
#   P(v) = (1-sigma)A_v/A + 2^-Delta(v)   >= 2^-Delta(v)   (exact ceiling)
P = {u: (1 - sigma) * A[u] / Atot + 2.0**-Delta[u] for u in codes}
print(f"sum_v P(v) = {sum(P.values()):.12f} (should be 1)")
odds_analytic = P["v0"] / P["v"]
print(f"analytic odds(v0:v) = {odds_analytic:.3f} <= 2^D(v)-1 = {claimed:.3f}: "
      f"{odds_analytic <= claimed}")
# verify the analytic closure against brute-force truncated towers
depth_mass = {u: 0.0 for u in codes}
tot = 0.0
for u in codes:            # value of the base host times its share of A
    base = A[u]
    depth_mass[u] += base
    tot += base
level = {u: Atot * 2.0**-Delta[u] for u in codes}   # level-1 towers by final value
for _ in range(200):
    for u in codes:
        depth_mass[u] += level[u]
        tot += level[u]
    newlevel = {u: sum(level.values()) * 2.0**-Delta[u] for u in codes}
    level = newlevel
brute = {u: depth_mass[u] / tot for u in codes}
print("brute-force truncated towers vs closed form:",
      all(abs(brute[u] - P[u]) < 1e-12 for u in codes))

print()
print("=" * 72)
print("PART 5: G2 'prediction elsewhere unaffected' (pre-conditioning) check")
print("=" * 72)
# two hosts with different values at x' != x*; patch pass at x* multiplies each
# host family by the same (1+sigma) [one-pass] or 1/(1-sigma) [analytic]
m1, m2 = 0.37, 0.11     # masses of hosts h1 (says a at x'), h2 (says b at x')
for mult, name in [(1 + sigma, "one-pass"), (1 / (1 - sigma), "analytic")]:
    r_before = m1 / m2
    r_after = (m1 * mult) / (m2 * mult)
    print(f"{name}: ratio at x' before {r_before:.6f} after {r_after:.6f} "
          f"unchanged: {abs(r_before - r_after) < 1e-15}")

print()
print("=" * 72)
print("PART 6: G3 licensing/patching clash — patch rivals block any s >= Delta_min")
print("=" * 72)
p_len, s = 30, 13
Dmin = cL + cx + min(codes[u] for u in codes)  # cheapest wrong-value patch clause
patch_rival_len = p_len + Dmin
print(f"|p|={p_len}, slack s={s}, Delta_min={Dmin}: patch(p,x*,v') has length "
      f"{patch_rival_len} <= |p|+s = {p_len+s}: {patch_rival_len <= p_len+s}")
print("=> for s >= Delta_min the verifier's own G2 patches (or any participant's")
print("   1-clause patch submission / bounty claim) are disagreeing rivals in C_sub;")
print("   licensing as written never fires. Repair: rivals must be width-j-irreducible.")

print()
print("=" * 72)
print("PART 7: G3(a) length-gap does NOT imply true-posterior mass-gap")
print("=" * 72)
# p: length 20 says v; no consistent disagreeing program of length <= 30;
# but 2^44 consistent length-45 programs all say truth y* (Kraft mass 2^44*2^-45=1/2).
mass_v = 2.0**-20            # at least p itself
mass_truth_long = 2**44 * 2.0**-45
print(f"mass(v) >= 2^-20 = {mass_v:.2e}; mass(y*) from length-45 cohort = {mass_truth_long}")
print(f"true posterior odds(y*:v) >= {mass_truth_long/ (1):.2f} / tiny -> favors TRUTH")
print("=> licensed-false with no short rival, yet the true bounded-class posterior is")
print("   confidently RIGHT. The draft's 'nothing lost vs gold standard' inference fails.")
print("   (What DOES follow: shortest consistent program <= |p| says v, so MDL point")
print("   prediction is also wrong — salvage is 'nothing lost vs MDL', not vs Bayes.)")

print()
print("=" * 72)
print("PART 8: repeated-grading blowup of materialized C_sub")
print("=" * 72)
# worst case: every host wrong at every graded point -> each grading keeps the
# truth-patched clone of every member alive alongside nothing else? Each grading:
# survivors = {q consistent} + {patch(q,x*,y*) for all q}; if all hosts wrong,
# survivors = clones only (|C| stays), if all right |C| stays; mixed data doubles:
# hosts right at x*_i survive AND their truthful clones survive (distinct syntax).
C = 1
for g in range(1, 11):
    C = 2 * C          # right hosts + truthful clones both persist
print(f"after 10 gradings, materialized survivors per original host ~ 2^10 = {C}")
print("=> exponential in #graded points unless towers are kept implicitly")
print("   (closed-form per-host multiplier) or epsilon-pruned with error accounting.")
