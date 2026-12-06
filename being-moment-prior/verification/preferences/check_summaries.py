"""Concrete examples behind the OVERCLAIM findings of the referee report.

1. 'A multiversal preference is a prior and a utility exactly when it is separable':
   (i)  the lexicographic order on three worlds is a weak order in which every set of worlds
        is separable (checked here by brute force on a grid; on R^3 it has no real-valued
        representation at all -- Debreu's classical example -- so it is not a sum);
   (ii) with two essential worlds, V = x1 + x2 + min(x1,x2) is continuous and every set of
        worlds is separable, but the Thomsen condition fails, so it is not additive.
2. 'His prior on places inside a world is free' (Section 6) / 'the place part carries nothing':
   on the policy reading the split of a world's weight BETWEEN observation classes is not free.
3. Sleeping Beauty, SIA weights, policy reading: the pair of bets of Proposition D, in numbers.
4. 'Where he is coherent, the pointer weight cancels' (Section 5): with stopping pointers and an
   agent who observes nothing (one observation), he is coherent and c = Lambda * S, the pointer mass.
"""
from fractions import Fraction as Fr
from itertools import product, combinations

from reflib import Structure, policy_coherent, cycle_product


def separable_everywhere(n, levels, weakly_prefers):
    pts = list(product(levels, repeat=n))
    for r in range(1, n):
        for S in combinations(range(n), r):
            rest = [i for i in range(n) if i not in S]
            for xs in product(levels, repeat=len(S)):
                for ys in product(levels, repeat=len(S)):
                    verdicts = set()
                    for z in product(levels, repeat=len(rest)):
                        x = [None] * n; y = [None] * n
                        for i, v in zip(S, xs): x[i] = v
                        for i, v in zip(S, ys): y[i] = v
                        for i, v in zip(rest, z): x[i] = v; y[i] = v
                        verdicts.add(weakly_prefers(tuple(x), tuple(y)))
                    if len(verdicts) > 1:
                        return False
    return True


def main():
    # 1 (i)
    lex = lambda x, y: x >= y            # tuple comparison is lexicographic
    assert separable_everywhere(3, [0, 1, 2, 3], lex)
    print('1(i)  lexicographic order on 3 worlds: every set of worlds separable (grid {0..3}^3, brute force).')
    print('      On R^3 it is a weak order with three essential worlds and no utility representation.')
    # 1 (ii)
    V = lambda x: x[0] + x[1] + min(x[0], x[1])
    pref = lambda x, y: V(x) >= V(y)
    levels = [Fr(k, 2) for k in range(0, 9)]
    assert separable_everywhere(2, levels, pref)
    # Thomsen: (a,y)~(b,x) and (b,z)~(c,y)  =>  (a,z)~(c,x)
    found = None
    for a, b, c in product(levels, repeat=3):
        for x, y, z in product(levels, repeat=3):
            if V((a, y)) == V((b, x)) and V((b, z)) == V((c, y)) and V((a, z)) != V((c, x)):
                found = (a, b, c, x, y, z)
                break
        if found:
            break
    assert found
    a, b, c, x, y, z = found
    print('1(ii) V = x1 + x2 + min(x1,x2): every set of worlds separable (grid), but Thomsen fails:')
    print('      (a,y)~(b,x), (b,z)~(c,y), yet V(a,z) = %s != V(c,x) = %s   with a,b,c,x,y,z = %s'
          % (V((a, z)), V((c, x)), ', '.join(str(v) for v in found)))

    # 2
    S = Structure(2, [(0, 'o', Fr(1, 2)), (0, 'op', Fr(1, 2)), (1, 'o', Fr(1, 4)), (1, 'op', Fr(3, 4))])
    assert policy_coherent(S) is None
    print('2     two worlds of weight 1 each, places split (1/2,1/2) and (1/4,3/4) between the observation')
    print('      classes o, o\': cycle product = %s, not coherent on the policy reading.'
          % cycle_product(S, (0, 1), ('o', 'op')))
    print('      So the prior on places inside a world is free only WITHIN an observation class.')

    # 3 Sleeping Beauty, SIA, policy reading
    S = Structure(2, [(0, 'sun', Fr(1, 2)), (0, 'wake', Fr(1, 2)),
                      (1, 'sun', Fr(1, 2)), (1, 'wake', Fr(1, 2)), (1, 'wake', Fr(1, 2))])
    eps = Fr(1); th1, th2 = Fr(3, 4), Fr(2, 3)
    r1 = S.m('sun', 0) / S.m('sun', 1); r2 = S.m('wake', 1) / S.m('wake', 0)
    a1 = eps; b1 = th1 * r1 * a1; a2 = b1; b2 = th2 * r2 * a2
    assert b2 == a1
    post_sun = S.posterior('sun'); post_wake = S.posterior('wake')
    phi = Fr(1, 100)
    gain_sun = post_sun[0] * (a1 - phi) - post_sun[1] * (b1 + phi)
    gain_wake = post_wake[1] * (a2 - phi) - post_wake[0] * (b2 + phi)
    assert gain_sun > 0 and gain_wake > 0
    print('3     Sleeping Beauty, SIA weights, policy reading.  Sunday bet: +%s in H, -%s in T (fee %s each side);'
          % (a1, b1, phi))
    print('      waking bet: +%s in T, -%s in H.  Sunday self gains %s, waking self gains %s in expectation;'
          % (a2, b2, gain_sun, gain_wake))
    print('      both accepted: H changes by %s, T by %s.' % (a1 - phi - b2 - phi, a2 - phi - b1 - phi))

    # 4 stopping pointers, coarse observation: coherent, and the pointer weight does not cancel
    out = []
    for sig2 in (Fr(1, 10), Fr(1, 2)):
        sigma = {'D': Fr(1, 4), 'DD': sig2}
        Lam = Fr(1, 2)
        S4 = Structure(2, [(0, 'same', Lam * sigma['D']),
                           (1, 'same', Lam * sigma['D']), (1, 'same', Lam * sigma['DD'])])
        pc = policy_coherent(S4)
        assert pc is not None
        out.append(pc[0][0] / pc[0][1])
    print('4     stopping pointers, worlds D and DD (Lambda 1/2 each), the agent observes nothing:')
    print('      coherent on the policy reading; c(D)/c(DD) = %s when sigma(DD) = 1/10 and %s when sigma(DD) = 1/2'
          % (out[0], out[1]))
    print('      (c = Lambda * S: the pointer weight does not cancel).')


if __name__ == '__main__':
    main()
