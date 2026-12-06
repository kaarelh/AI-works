"""Second-pass checks of Proposition F with its new hypotheses, of the sharpness
remark after it, and of the examples after Theorem E.

Run:  python3 check_propF_examples.py > check_propF_examples.out
"""
from fractions import Fraction as Fr
import random

from sp_lib import St, policy_coherent, instance_coherent, set_partitions, V_c, C_o

rng = random.Random(99)


def for_every_obs(sizes, mu):
    """(coherent on the policy reading for every obs, same on the instance reading)."""
    world_of = [w for w, n in enumerate(sizes) for _ in range(n)]
    pol = ins = True
    for part in set_partitions(list(range(len(world_of)))):
        ob = {i: j for j, cell in enumerate(part) for i in cell}
        S = St([(world_of[i], ob[i], mu[i]) for i in range(len(world_of))])
        pol = pol and policy_coherent(S) is not None
        ins = ins and instance_coherent(S) is not None
    return pol, ins


def weights(sizes, kind):
    world_of = [w for w, n in enumerate(sizes) for _ in range(n)]
    cw = [Fr(rng.randint(1, 9), rng.randint(1, 4)) for _ in sizes]
    if kind == "const":
        return [cw[w] for w in world_of]
    if kind == "one unequal pair":          # constant except for one instance of the first world with >= 2
        mu = [cw[w] for w in world_of]
        w0 = next(w for w, n in enumerate(sizes) if n >= 2)
        mu[world_of.index(w0)] += Fr(1, 7)
        return mu
    return [Fr(rng.randint(1, 9), rng.randint(1, 4)) + Fr(i, 101) for i, _ in enumerate(world_of)]


print("Proposition F.  All assignments of observations enumerated; 6 random weightings of each kind.")
print("  sizes        policy reading, coherent for every obs:      instance reading:")
print("               const   one-unequal   generic                const   one-unequal   generic")
groups = {
    "every world has at most two places": [(2, 2), (2, 2, 2), (2, 1, 2), (2, 2, 1, 1)],
    "one world has several places, the others one": [(3, 1), (3, 1, 1), (4, 1), (4, 1, 1)],
    "one world has three places and another two (hypothesis of F(b))": [(3, 2), (3, 2, 1), (3, 3), (4, 2), (3, 2, 2)],
}
for label, sizes_list in groups.items():
    print(" ", label)
    for sizes in sizes_list:
        row = {}
        for kind in ("const", "one unequal pair", "generic"):
            res = {for_every_obs(sizes, weights(sizes, kind)) for _ in range(6)}
            assert len(res) == 1
            row[kind] = res.pop()
        print("   %-12s %-7s %-13s %-22s %-7s %-13s %s" % (
            sizes, row["const"][0], row["one unequal pair"][0], row["generic"][0],
            row["const"][1], row["one unequal pair"][1], row["generic"][1]))
        # F(a): instance reading coherent for every obs exactly when constant on each world
        assert row["const"][1] and not row["one unequal pair"][1] and not row["generic"][1]
        if label.startswith("every world has at most two"):
            assert row["const"][0]                      # the sharpness remark after Proposition F
        if label.startswith("one world has several"):
            assert row["const"][0] and row["one unequal pair"][0] and row["generic"][0]
        if label.startswith("one world has three"):
            assert not (row["const"][0] or row["one unequal pair"][0] or row["generic"][0])   # F(b)

# the three assignments used in the proof of F(b) are enough: for any mu one of them fails
n = 0
for _ in range(2000):
    mu = {k: Fr(rng.randint(1, 9), rng.randint(1, 4)) for k in ("i1", "i2", "i3", "j1", "j2")}
    if rng.random() < 0.5:                 # also weights that are constant on each world
        mu["i2"] = mu["i3"] = mu["i1"]
        mu["j2"] = mu["j1"]

    def struct(classes):
        ob = {}
        for name in mu:
            ob[name] = next((ci for ci, cl in enumerate(classes) if name in cl), "own-" + name)
        return St([("w" if name[0] == "i" else "v", ob[name], mu[name]) for name in mu])
    A = [struct([{"i1", "j1"}, {"i2", "j2"}]), struct([{"i1", "j2"}, {"i2", "j1"}]),
         struct([{"i1", "j1"}, {"i3", "j2"}]), struct([{"i1", "j2"}, {"i3", "j1"}]),
         struct([{"i1", "i2", "j1"}, {"i3", "j2"}])]
    assert not all(policy_coherent(S) is not None for S in A)
    n += 1
print("  proof of F(b): for", n, "random weightings (half of them constant on each world) at least one of")
print("  the assignments named in the proof is not coherent on the policy reading.")

print()
print("Examples after Theorem E (one world, two instances with one observation, equal weights)")
S = St([("w", "o", Fr(1)), ("w", "o", Fr(1))])
c = {"w": Fr(1)}
EXIT, CONT = 0, 1
driver = {"w": lambda acts: Fr(0) if acts[0] == EXIT else (Fr(4) if acts[1] == EXIT else Fr(1))}
best_p, best_v = None, None
for t in range(0, 301):
    p = Fr(t, 300)
    v = V_c(S, driver, c, {"o": {EXIT: 1 - p, CONT: p}})
    assert v == 4 * p - 3 * p * p
    if best_v is None or v > best_v:
        best_p, best_v = p, v
print("  driver: V(p) = 4p - 3p^2 on a grid of 301 values of p = P(continue); largest at p = %s, V = %s" % (best_p, best_v))
for p in (Fr(2, 3), Fr(1), Fr(0)):
    beta = {"o": {EXIT: 1 - p, CONT: p}}
    gains = [C_o(S, driver, "o", a, beta) - C_o(S, driver, "o", None, beta) for a in (EXIT, CONT)]
    print("  driver: p = %-4s V = %-4s gain from deviating to exit, to continue: %s, %s -> %s"
          % (p, V_c(S, driver, c, beta), gains[0], gains[1], "stable" if max(gains) <= 0 else "not stable"))
coord = {"w": lambda acts: Fr(int(acts[0] == acts[1]))}
vals = {p: V_c(S, coord, c, {"o": {0: 1 - p, 1: p}}) for p in [Fr(t, 100) for t in range(101)]}
p = Fr(1, 2)
beta = {"o": {0: 1 - p, 1: p}}
gains = [C_o(S, coord, "o", a, beta) - C_o(S, coord, "o", None, beta) for a in (0, 1)]
print("  coordination: p = 1/2 has V = %s, the smallest on a grid of 101 values: %s; gains %s, %s -> %s"
      % (vals[p], vals[p] == min(vals.values()), gains[0], gains[1], "stable" if max(gains) <= 0 else "not stable"))
