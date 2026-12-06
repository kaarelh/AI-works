"""Second-pass checks of the new bullet in Section 5 of preferences.md,
"In the other coherent cases the pointer reweights worlds", and of the matching
phrase in Section 8.

Toy families: a world is a finite list of being-moments; a being-moment is the
history up to it, written as a tuple of labels, so two worlds share a being-moment
exactly when they share that prefix.  A stopping pointer weight sigma is a function
of the being-moment only (the same in every world that contains it).

Part 1.  mu-bar, whole past observed: c = Lambda / S.
Part 2.  Stopping pointers, nothing observed: coherent on the policy reading with
         c = Lambda * S, and c is unique up to one factor.
Part 3.  The heading generalises too far: a coarser observation can be coherent with
         c = Lambda, the pointer cancelling as it does when the whole past is seen.

Run:  python3 check_sec5_bullet.py > check_sec5_bullet.out
"""
from fractions import Fraction as Fr
import random

from sp_lib import St, policy_coherent, instance_coherent


def random_family(rng):
    """Worlds as paths in a random labelled tree; returns {world name: list of being-moments}."""
    worlds = {}
    n = rng.randint(2, 5)
    while len(worlds) < n:
        length = rng.randint(1, 4)
        path = tuple(rng.randint(0, 1) for _ in range(length))
        worlds[path] = [path[:k] for k in range(1, length + 1)]
    return worlds


def ratios(c, worlds):
    ws = sorted(worlds)
    return [c[w] / c[ws[0]] for w in ws]


rng = random.Random(20261206)
n1 = n2 = 0
for _ in range(400):
    worlds = random_family(rng)
    Lam = {w: Fr(rng.randint(1, 9), 40) for w in worlds}
    sig = {}
    for w, bms in worlds.items():
        for x in bms:
            sig.setdefault(x, Fr(rng.randint(1, 9), 100))        # sums stay below 1
    Smass = {w: sum(sig[x] for x in bms) for w, bms in worlds.items()}
    assert all(s <= 1 for s in Smass.values())

    # Part 1: mu-bar, obs = the being-moment itself
    S1 = St([(w, x, Lam[w] * sig[x] / Smass[w]) for w, bms in worlds.items() for x in bms])
    f = policy_coherent(S1)
    assert f is not None and instance_coherent(S1) is not None
    target = {w: Lam[w] / Smass[w] for w in worlds}
    # c is fixed up to a factor on each component of G; compare ratios along shared being-moments
    for w in worlds:
        for v in worlds:
            if set(worlds[w]) & set(worlds[v]):
                assert f[0][w] / f[0][v] == target[w] / target[v]
    n1 += 1

    # Part 2: stopping pointers, one observation for everybody
    S2 = St([(w, "nothing", Lam[w] * sig[x]) for w, bms in worlds.items() for x in bms])
    f = policy_coherent(S2)
    assert f is not None
    target = {w: Lam[w] * Smass[w] for w in worlds}
    assert ratios(f[0], worlds) == ratios(target, worlds)          # one component: c = Lambda*S up to one factor
    n2 += 1
print("Part 1. mu-bar, whole past observed: coherent on both readings with c = Lambda/S in", n1, "families")
print("Part 2. stopping pointers, nothing observed: coherent on the policy reading, c = Lambda*S,")
print("        unique up to one factor, in", n2, "families")

# the first referee's two-world example
for s2 in (Fr(1, 10), Fr(1, 2)):
    S = St([("h1", "o", Fr(1, 2) * Fr(1, 4)), ("h2", "o", Fr(1, 2) * Fr(1, 4)), ("h2", "o", Fr(1, 2) * s2)])
    c = policy_coherent(S)[0]
    print("        worlds <> and <><>, Lambda = 1/2 each, sigma(<>) = 1/4, sigma(<><>) = %s:  c(<>)/c(<><>) = %s"
          % (s2, c["h1"] / c["h2"]))

# ---- Part 3 -------------------------------------------------------------------
print("Part 3. Two worlds h = (x, y) and h' = (x, y') that share their first being-moment x.")
print("        Observation: 'first' at x, 'later' at y and at y'.  Stopping pointers.")
n3 = 0
for _ in range(300):
    Lh, Lh2 = Fr(rng.randint(1, 9), 20), Fr(rng.randint(1, 9), 20)
    sx = Fr(rng.randint(1, 9), 30)
    sy = Fr(rng.randint(1, 9), 30)
    for sy2 in (sy, sy + Fr(1, 60)):
        S = St([("h", "first", Lh * sx), ("h", "later", Lh * sy),
                ("h2", "first", Lh2 * sx), ("h2", "later", Lh2 * sy2)])
        f = policy_coherent(S)
        assert (f is not None) == (sy == sy2)
        if f is not None:
            assert f[0]["h"] / f[0]["h2"] == Lh / Lh2                     # c = Lambda: the pointer cancels
            Sh, Sh2 = sx + sy, sx + sy2
            assert Sh == Sh2                                              # so Lambda*S and Lambda/S give the same ratio too
        n3 += 1
print("        coherent exactly when sigma(y) = sigma(y'), and then c = Lambda (%d cases)." % n3)

print("        Three worlds, to separate c = Lambda from Lambda*S and Lambda/S:")
# h = (x, y), h' = (x, y'), h'' = (x, y'', z''), observation 'first' at x and 'later' elsewhere.
# Coherent iff sigma(y) = sigma(y') = sigma(y'') + sigma(z'').  Then S(h'') = S(h) but the
# observation classes are coarser than the past.  Take instead a third world with its own
# observation for z'': classes first / later / last.
Lam = {"h": Fr(1, 4), "h2": Fr(1, 5), "h3": Fr(1, 6)}
sx, sy = Fr(1, 10), Fr(1, 20)
S = St([("h", "first", Lam["h"] * sx), ("h", "later", Lam["h"] * sy),
        ("h2", "first", Lam["h2"] * sx), ("h2", "later", Lam["h2"] * sy),
        ("h3", "first", Lam["h3"] * sx), ("h3", "later", Lam["h3"] * sy), ("h3", "last", Lam["h3"] * Fr(1, 7))])
f = policy_coherent(S)
Smass = {"h": sx + sy, "h2": sx + sy, "h3": sx + sy + Fr(1, 7)}
print("        c(h)/c(h3) =", f[0]["h"] / f[0]["h3"], "  Lambda ratio =", Lam["h"] / Lam["h3"],
      "  (Lambda*S) ratio =", Lam["h"] * Smass["h"] / (Lam["h3"] * Smass["h3"]),
      "  (Lambda/S) ratio =", Lam["h"] / Smass["h"] / (Lam["h3"] / Smass["h3"]))
assert f[0]["h"] / f[0]["h3"] == Lam["h"] / Lam["h3"]
print("        -> coherent with a coarser observation, c = Lambda, and the pointer mass of whole worlds does not enter.")
