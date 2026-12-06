"""Second-pass check of what the new clause in the definition "coherent on the instance
reading" (a c with sum_w c(w) sup|U_w| finite) does to the table of Section 4 and to
Proposition G(a).

Example A (Section 4, first row, instance column: "coherent iff the counts factorise;
then c = P/k").  Worlds w_1, w_2, ...; observation o_j occurs twice in w_j and once in
w_(j+1).  P(w_j) = 2^-j and sup|U_w| = 1, so sum_w P(w) sup|U_w| is finite, as Section 4
assumes.  The counts factorise with k(w_j) proportional to 2^-j, the graph G is connected,
so c = P/k is fixed up to ONE factor, and it is constant: its sum over the worlds diverges.
The rule's weights are mu(i) = P(w)/N_o(w).

Example B (no observation twice in a world, so "the two readings are the same").
Observation o_j occurs once in w_j and once in w_(j+1); every weight is 1 and sup|U_w| = 1.
The standing assumptions of Section 3.1 hold (each observation occurs in two worlds).
m_o(w) = 1 = lam(o) c(w) with c = 1, unique up to one factor: coherent on the policy
reading, and the sum of c over the worlds diverges.

Both are checked here on truncations to J worlds; the divergence is that the partial
sums of c are J times c(w_1).

Run:  python3 check_instance_definition.py > check_instance_definition.out
"""
from fractions import Fraction as Fr

from sp_lib import St, policy_coherent, instance_coherent, factorise

print("Example A: FNC rule, counts 2 and 1 along a chain, P(w_j) = 2^-j")
for J in (4, 8, 16, 32):
    P = {j: Fr(1, 2 ** j) for j in range(1, J + 1)}
    layout = []                                   # (world, obs)
    for j in range(1, J):
        layout += [(j, j), (j, j), (j + 1, j)]    # o_j twice in w_j, once in w_(j+1)
    No = {}
    for w, o in layout:
        No[(o, w)] = No.get((o, w), 0) + 1
    f = factorise({key: Fr(v) for key, v in No.items()})
    assert f is not None                          # the counts factorise
    k = f[0]
    assert all(k[j] == Fr(1, 2 ** (j - 1)) for j in range(1, J + 1))
    S = St([(w, o, P[w] / No[(o, w)]) for w, o in layout])
    g = instance_coherent(S)
    assert g is not None
    c = g[0]
    assert len({c[w] for w in c}) == 1            # c = P/k is constant along the chain
    assert all(c[w] / c[1] == (P[w] / k[w]) / (P[1] / k[1]) for w in c)
    assert sum(P.values()) < 1
    print("  J = %2d worlds: counts factorise, k(w_j) = 2^-(j-1); mu = lam*c per instance with c constant;"
          " sum of P = %s < 1, sum of c = %d * c(w_1)" % (J, 1 - Fr(1, 2 ** J), J))
print("  -> for infinitely many worlds the only c (up to one factor) has an infinite sum: by the new")
print("     definition this agent is not coherent on the instance reading, although the counts factorise.")

print()
print("Example B: one instance per (world, observation), a chain, all weights 1")
for J in (4, 8, 16, 32):
    inst = []
    for j in range(1, J):
        inst += [(j, j, Fr(1)), (j + 1, j, Fr(1))]
    S = St(inst)
    assert max(S.counts().values()) == 1          # no observation twice in a world
    f, g = policy_coherent(S), instance_coherent(S)
    assert f is not None and g is not None and f[0] == g[0]
    assert len(set(f[0].values())) == 1
    print("  J = %2d worlds: m_o(w) = lam(o) c(w) with c constant; sum of c = %d * c(w_1)" % (J, J))
print("  -> coherent on the policy reading; on the instance reading only if the definition's clause")
print("     'sum_w c(w) sup|U_w| finite' is dropped, although the two readings are the same here.")
