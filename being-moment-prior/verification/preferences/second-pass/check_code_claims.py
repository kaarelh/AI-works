"""Second-pass look at the changed parts of code/local_guys.py: does each function
test what its docstring and its line of results/local_guys.out say?

This script imports the author's module (read-only, no bytecode written), wraps two
of its functions to record what they see, reruns the checks with the seed of main(),
and tests a little more than the module asserts.

Run:  python3 check_code_claims.py > check_code_claims.out
"""
import sys
import itertools
import random
from fractions import Fraction as Fr

sys.dont_write_bytecode = True
sys.path.insert(0, "../../../code")
import local_guys as L  # noqa: E402

seen = []
orig_pump, orig_stable = L.pump, L.stable_policies


def pump(S, rng=None):
    out = orig_pump(S, rng)
    seen.append({"S": S, "oseq": out[2], "wseq": out[1], "rho": out[3], "theta": out[6]})
    return out


def stable(S, util, obs_subset=None):
    """The module's utility tables are closures over the loop variables of
    check_theorem_C_necessity, so everything that needs them is computed here, while
    they are current."""
    out = orig_stable(S, util, obs_subset)
    d = seen[-1]
    d["stable"] = out
    # Proposition D, three bullets, for EVERY stable policy pi* against the policy pi' that
    # differs from it only in that nobody on the cycle trades (the module checks one pair).
    d["n_pairs"] = 0
    for pi in out:
        pi2 = dict(pi)
        pi2.update({o: 0 for o in d["oseq"]})
        for o in d["oseq"]:
            assert L.E_policy(S, util, o, pi2[o], pi2) > L.E_policy(S, util, o, pi[o], pi)
        worse = [w for w in S.worlds if L.world_utility(S, util, w, pi) < L.world_utility(S, util, w, pi2)]
        better = [w for w in S.worlds if L.world_utility(S, util, w, pi) > L.world_utility(S, util, w, pi2)]
        assert sorted(worse, key=str) == sorted(set(d["wseq"]), key=str) and not better and len(worse) >= 2
        d["n_pairs"] += 1
    return out


L.pump, L.stable_policies = pump, stable
rng = random.Random(20261206)
L.check_theorem_C_sufficiency(rng, 60)            # same order of calls as main()
done = L.check_theorem_C_necessity(rng, 60)
L.pump, L.stable_policies = orig_pump, orig_stable

print("check_theorem_C_necessity: %d structures accepted, %d calls recorded" % (done, len(seen)))
ks = sorted({len(d["oseq"]) for d in seen})
print("  cycle lengths k that occur:", {k: sum(1 for d in seen if len(d["oseq"]) == k) for k in ks})
multi = sum(1 for d in seen if any(len([i for i in d["S"].by_world[w] if d["S"].ob(i) == o]) > 1
                                   for w in d["wseq"][:-1] for o in d["oseq"]))
outside = sum(1 for d in seen if any(o in d["oseq"] and w not in d["wseq"] for (o, w) in d["S"].m()))
extra_obs = sum(1 for d in seen if set(d["S"].obs) - set(d["oseq"]))
print("  structures where a cycle observation occurs several times in a cycle world:", multi)
print("  structures where a cycle observation also occurs outside the cycle:", outside)
print("  structures with an observation that is not on the cycle:", extra_obs)
assert all(d["rho"] > 1 and all(0 < t < 1 for t in d["theta"]) for d in seen)

# The docstring says: "the stable policies are exactly those in which every self of the
# cycle trades".  The module asserts one inclusion and one member of the other.  Check equality.
exact = 0
for d in seen:
    S = d["S"]
    want = [dict(zip(S.obs, acts)) for acts in itertools.product(L.ACTIONS, repeat=len(S.obs))
            if all(dict(zip(S.obs, acts))[o] == 1 for o in d["oseq"])]
    got = d["stable"]
    assert sorted(map(lambda p: sorted(p.items()), got)) == sorted(map(lambda p: sorted(p.items()), want))
    exact += 1
print("  stable policies == all policies in which every cycle self trades:", exact, "of", len(seen))

print("  Proposition D's three bullets hold for all", sum(d["n_pairs"] for d in seen),
      "stable policies of these environments")

# partial_past: the structure of Proposition G(b); the returned product equals (s' + sigma_new)/s'
for s1, s2, s3 in ((Fr(1, 2), Fr(1, 8), Fr(1, 16)), (Fr(1, 3), Fr(1, 5), Fr(1, 7)), (Fr(1, 9), Fr(2, 9), Fr(1, 9))):
    got = L.partial_past(s1, s2, s3)
    assert got == (s2 + s3) / s2
    assert L.partial_past(s1, s2, s3, Fr(2, 7), Fr(3, 11)) == got          # the world prior cancels
print("partial_past: product = (sigma2 + sigma3)/sigma2 for three choices of sigma and two world priors")

# all_obs_coherent / check_proposition_F: Bell numbers of assignments enumerated
bell = {4: 15, 5: 52, 6: 203}
for sizes in ((3, 2), (3, 2, 1), (2, 2), (2, 2, 1), (3, 1), (3, 1, 1)):
    n_inst = sum(sizes)
    assert sum(1 for _ in L.partitions(list(range(n_inst)))) == bell[n_inst]
print("check_proposition_F: partitions() enumerates all 15 / 52 / 203 assignments for 4 / 5 / 6 instances")

# lookahead_range: its grid has 25 values of N2; compare with the scan in check_lookahead.out
lo, hi, lo20, hi20 = L.lookahead_range()
print("lookahead_range (grid of 25 values of N2): %.4g .. %.4g; at 20 bits %.4g .. %.4g" % (lo, hi, lo20, hi20))
