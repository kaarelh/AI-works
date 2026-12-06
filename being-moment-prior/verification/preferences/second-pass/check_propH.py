"""Second-pass checks of Proposition H (Section 6 of preferences.md).

Setting: each instance i has a local outcome; here a local outcome is a number and
u_i is a function of it.  An environment gives the local outcome of every instance
as a function of the actions of the instances in its world.  The selfish local agent
has weights mu on instances and, on the policy reading, values action a on observing
o at  E_o(a; pi) = sum_i mu(i | o) u_i(y_i)  over the instances with observation o.

Part 1.  The new proof of H(b): the two environments of the proof, exact.
Part 2.  The new statement of H(b) needs a local utility that is not constant.
Part 3.  "Every measure is coherent where his choice affects only being-moments with
         his observation" is a statement about the policy reading.  On the instance
         reading (my extension of Section 3.3 to this agent: an instance changes its
         own action only and cares about its own local outcome) it fails for every mu.

Run:  python3 check_propH.py > check_propH.out
"""
from fractions import Fraction as Fr
import itertools
import random

ACTIONS = (0, 1)


def E_o(inst, u, env, o, a, pi):
    """inst: list of (world, obs, mu).  env(acts) -> tuple of local outcomes, acts the
    tuple of actions of all instances.  u[i](y) the local utility."""
    pi2 = dict(pi)
    pi2[o] = a
    acts = tuple(pi2[ob] for _, ob, _ in inst)
    y = env(acts)
    ids = [i for i, t in enumerate(inst) if t[1] == o]
    tot = sum(inst[i][2] for i in ids)
    return sum(inst[i][2] / tot * u[i](y[i]) for i in ids), y


rng = random.Random(7)

# ---- Part 1 -------------------------------------------------------------------
n1 = 0
for _ in range(500):
    mu_i, mu_j = Fr(rng.randint(1, 9), rng.randint(1, 5)), Fr(rng.randint(1, 9), rng.randint(1, 5))
    extra = rng.randint(0, 2)                       # further instances with either observation
    inst = [("w", "o", mu_i), ("w", "o2", mu_j)] + [
        ("w", rng.choice(["o", "o2", "o3"]), Fr(rng.randint(1, 9), rng.randint(1, 5))) for _ in range(extra)]
    u = [lambda y: y] * len(inst)                   # u_i(y) = y
    hi, lo = Fr(rng.randint(1, 5)), Fr(rng.randint(-5, 0))     # y_j > y'_j
    base = tuple(Fr(rng.randint(-3, 3)) for _ in inst)
    y_hi = base[:1] + (hi,) + base[2:]
    y_lo = base[:1] + (lo,) + base[2:]
    env1 = lambda acts: y_hi if acts[0] == 1 else y_lo        # the action of i decides
    env2 = lambda acts: y_hi if acts[1] == 1 else y_lo        # the action of j decides
    obs = sorted({t[1] for t in inst})
    for acts in itertools.product(ACTIONS, repeat=len(obs)):
        pi = dict(zip(obs, acts))
        e1, out1 = E_o(inst, u, env1, "o", 1, pi)
        e0, out0 = E_o(inst, u, env1, "o", 0, pi)
        assert (out1, out0) == (y_hi, y_lo) and e1 == e0     # self o is indifferent between y, y'
        e1, out1 = E_o(inst, u, env2, "o2", 1, pi)
        e0, out0 = E_o(inst, u, env2, "o2", 0, pi)
        assert (out1, out0) == (y_hi, y_lo) and e1 > e0      # self o2 strictly prefers y
        n1 += 1
print("Part 1. Proof of H(b): in", n1, "cases (weights, extra instances, policies) the self o is")
print("        indifferent between y and y' in environment 1 and the self o' strictly prefers y in")
print("        environment 2.  A relation that agrees with both would need y ~ y' and not y' >= y.")

# ---- Part 2 -------------------------------------------------------------------
# One world, two instances with different observations, every u_i constant.
inst = [("w", "o", Fr(1, 3)), ("w", "o2", Fr(2, 3))]
u = [lambda y: Fr(5), lambda y: Fr(-2)]
n2 = 0
for _ in range(300):
    table = {acts: (Fr(rng.randint(-5, 5)), Fr(rng.randint(-5, 5))) for acts in itertools.product(ACTIONS, repeat=2)}
    env = lambda acts: table[acts]
    for acts in itertools.product(ACTIONS, repeat=2):
        pi = dict(zip(("o", "o2"), acts))
        for o in ("o", "o2"):
            assert E_o(inst, u, env, o, 1, pi)[0] == E_o(inst, u, env, o, 0, pi)[0]
            n2 += 1
print("Part 2. With constant u_i (which the hypotheses of Proposition H allow) every self is indifferent")
print("        in every environment (%d cases, spillovers included), so the relation 'all multiverses" % n2)
print("        are equally good' agrees with him.  H(b) as stated needs: some u_j is not constant.")

# ---- Part 3 -------------------------------------------------------------------
# One world, two instances i, j with the SAME observation (so no spillover between
# observations is possible).  Local outcomes: y_i = 1 if j does action 1, else 0;
# y_j = -eps if j does action 1, else 0.  u = identity.
# V_mu(beta) = (mu_i - eps*mu_j) * p,  p = P(action 1).
def local_expect(k, dist_i, dist_j, eps):
    """E[u_k(y_k)] when i, j draw from dist_i, dist_j."""
    tot = Fr(0)
    for ai in ACTIONS:
        for aj in ACTIONS:
            y = (Fr(int(aj == 1)), -eps * int(aj == 1))
            tot += dist_i[ai] * dist_j[aj] * y[k]
    return tot


n3 = 0
for _ in range(500):
    mu = (Fr(rng.randint(1, 9), rng.randint(1, 5)), Fr(rng.randint(1, 9), rng.randint(1, 5)))
    eps = mu[0] / mu[1] / 2                       # so that mu_i - eps*mu_j > 0
    V = lambda p: sum(mu[k] * local_expect(k, {0: 1 - p, 1: p}, {0: 1 - p, 1: p}, eps) for k in (0, 1))
    grid = [Fr(t, 6) for t in range(7)]
    assert all(V(grid[t + 1]) > V(grid[t]) for t in range(6))             # V_mu increasing in p: best is p = 1
    assert V(Fr(1)) - V(Fr(0)) == mu[0] - eps * mu[1]                     # and affine
    beta = {0: Fr(0), 1: Fr(1)}                                           # the maximiser
    dev = {0: Fr(1), 1: Fr(0)}                                            # deviate to action 0
    tot = mu[0] + mu[1]
    C_dev = mu[0] / tot * local_expect(0, dev, beta, eps) + mu[1] / tot * local_expect(1, beta, dev, eps)
    C_stay = mu[0] / tot * local_expect(0, beta, beta, eps) + mu[1] / tot * local_expect(1, beta, beta, eps)
    assert C_dev - C_stay == mu[1] / tot * eps > 0
    # on the policy reading the same agent does agree with V_mu here (Proposition H(a))
    E1 = mu[0] / tot * 1 + mu[1] / tot * (-eps)
    E0 = Fr(0)
    assert (E1 - E0) * tot == V(Fr(1)) - V(Fr(0))
    n3 += 1
print("Part 3. One world, two instances with one observation, %d random weightings mu:" % n3)
print("        the policy that is best for V_mu (always action 1) is one an instance wants to leave,")
print("        by his own estimate, although no choice affects a being-moment with another observation.")
print("        On the policy reading the same agent ranks the two actions as V_mu does (H(a)).")
