"""Second-pass finding N1.  The rewritten last bullet of item 4 of "Answers in brief"
(and of item 3 of the README) says, for BOTH readings:

    "the places of w where he observes o together weigh lam(o)*c(w) for a lam that
     cancels out, and inside these the weight is spread freely on the first reading
     and evenly on the second."

On the second (instance) reading Theorem E asks that EACH place weigh lam(o)*c(w),
so together they weigh lam(o)*c(w)*N_o(w).  A total of lam(o)*c(w) spread evenly is
the first row of the Sleeping Beauty table, which the note itself marks "not coherent"
on the instance reading.  This script checks that, in exact arithmetic.

Run:  python3 check_place_sentence.py > check_place_sentence.out
"""
from fractions import Fraction as Fr
import random

from sp_lib import St, policy_coherent, instance_coherent, instance_coherent_with, V_c, C_o

half = Fr(1, 2)
print("1. Sleeping Beauty, total lam(o)*c(w) per (o, w), spread evenly")
c = {"H": half, "T": half}
lam = {"sun": Fr(1), "wake": Fr(1)}
S = St([("H", "sun", half), ("H", "wake", half),
        ("T", "sun", half), ("T", "wake", half / 2), ("T", "wake", half / 2)])
m = S.m()
assert all(m[(o, w)] == lam[o] * c[w] for (o, w) in m)          # the sentence's condition
assert all(len({S.mu(i) for i in S.ids(w=w, o=o)}) == 1 for (o, w) in m)   # spread evenly
print("   the sentence's condition holds with c = (1/2, 1/2), lam = 1:  True")
print("   coherent on the policy reading:  ", policy_coherent(S) is not None)
print("   coherent on the instance reading, any c and lam:", instance_coherent(S) is not None)
print("   mu = lam*c per instance with the c of the sentence:", instance_coherent_with(S, c))

# Theorem E(b)'s environment for this agent and V_c, c = (1/2, 1/2).
# i0 = the waking instance in H, i1 = the first waking instance in T.
# If i1 does action 1, U_T is higher by u1; if i0 does action 1, U_H is lower by u0.
u1, u0 = Fr(1), Fr(3, 4)
util = {
    "H": lambda acts: -u0 if acts[1] == 1 else Fr(0),      # instances of H: (sun, wake)
    "T": lambda acts: u1 if acts[1] == 1 else Fr(0),       # instances of T: (sun, wake, wake)
}
vals = []
for p in [Fr(j, 8) for j in range(9)]:
    beta = {"sun": {0: Fr(1), 1: Fr(0)}, "wake": {0: 1 - p, 1: p}}
    vals.append(V_c(S, util, c, beta))
slope = c["T"] * u1 - c["H"] * u0
assert all(vals[j + 1] - vals[j] == slope / 8 for j in range(8)) and slope > 0
best = {"sun": {0: Fr(1), 1: Fr(0)}, "wake": {0: Fr(0), 1: Fr(1)}}
gain = C_o(S, util, "wake", 0, best) - C_o(S, util, "wake", None, best)
print("   environment: V_c(beta) = const + (%s) * P(action 1 on waking); maximiser: always 1" % slope)
print("   at the maximiser, a waking instance's own estimate of the gain from deviating:", gain)
assert gain == Fr(1, 8) > 0
print("   -> the best policy of sum_w c(w) U_w is one that an instance wants to leave.")

# What Theorem E asks for instead: each waking place has weight lam*c(w) (the SIA row).
S2 = St([("H", "sun", half), ("H", "wake", half),
         ("T", "sun", half), ("T", "wake", half), ("T", "wake", half)])
gain2 = C_o(S2, util, "wake", 0, best) - C_o(S2, util, "wake", None, best)
print("   with each waking place at weight lam*c(w) instead (total lam*c(w)*N_o(w)): gain =", gain2,
      "; instance-coherent with c:", instance_coherent_with(S2, c))
assert gain2 <= 0 and instance_coherent_with(S2, c)

print()
print("2. Random structures: total lam(o)*c(w) per (o, w), spread evenly inside it")
rng = random.Random(61206)
n_tot = n_same_c = n_any_c = n_counts_const = 0
for _ in range(3000):
    nw, no = rng.randint(2, 3), rng.randint(1, 3)
    cells = {}
    for w in range(nw):
        for o in range(no):
            k = rng.choice([0, 1, 1, 2, 3])
            if k:
                cells[(o, w)] = k
    if len({w for _, w in cells}) < nw or not cells:
        continue
    cc = {w: Fr(rng.randint(1, 6), rng.randint(1, 3)) for w in range(nw)}
    ll = {o: Fr(rng.randint(1, 6), rng.randint(1, 3)) for o in range(no)}
    S = St([(w, o, ll[o] * cc[w] / k) for (o, w), k in cells.items() for _ in range(k)])
    assert policy_coherent(S) is not None
    same = instance_coherent_with(S, cc)
    const = all(len({k for (o2, w), k in cells.items() if o2 == o}) <= 1 for o in range(no))
    assert same == const       # with the same c: exactly when N_o(w) does not depend on w
    n_tot += 1
    n_same_c += same
    n_any_c += instance_coherent(S) is not None
    n_counts_const += const
print("   structures:", n_tot)
print("   coherent on the policy reading: all")
print("   mu(i) = lam'(o)*c(w) with the same c:", n_same_c,
      "(exactly those where N_o(w) is the same in all worlds of W_o:", n_counts_const, ")")
print("   coherent on the instance reading with some other c:", n_any_c - n_same_c)
