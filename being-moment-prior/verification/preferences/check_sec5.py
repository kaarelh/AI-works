"""Referee check of Section 5 of preferences.md.

1. Proposition G(a) on a toy model: random tau_h(n) of the form alpha(h) b(h<n>) and not of
   that form; observation = whole visible past.  Coherence from Theorem C(b) directly.
2. Proposition G(b), policy reading: toy histories, random 'stopping' weights sigma that depend
   on the being-moment (the prefix) only; the cycle product equals (s' + sigma(new))/s'.
   Instance reading: the two stated conditions.
3. mu-bar: coherent with c = Lambda/S, and c DOES depend on the pointer weights.
4. 'How large the disagreement is with look-ahead pointers': the four-mode pointer language of
   the first note's Section 8, re-implemented here from the description in note.md
   (Elias gamma/delta/omega code lengths; modes forward / uniform / backward / doublings to the
   end; mode weights a, a 2^-pen, a 2^-pen, a 2^-pen with sum 1).  My implementation is first
   validated against the first note's Table D, then used for the cycle
   h1, rank 1, h2, rank N1, h1  with N1 = 2.34e11 and N2 = 10^12 .. 10^24.
"""
import random
from fractions import Fraction as Fr
from math import log10

from reflib import Structure, policy_coherent, instance_coherent, cycle_product

rng = random.Random(55)


# ------------------------------------------------------------------ 1, 2, 3: toy histories
def being_moments(h):
    """prefixes of the string h that end in 'D' (the diamond)."""
    return [h[:i + 1] for i, ch in enumerate(h) if ch == 'D']


def toy_G():
    # worlds: a finite set of histories over {0,1,D}; Lambda random; sigma random function of the prefix
    alphabet = '01D'
    n_a = n_b = 0
    for trial in range(300):
        hs = set()
        while len(hs) < rng.randint(2, 4):
            base = ''.join(rng.choice('D0D1D') for _ in range(rng.randint(1, 3)))
            hs.add(base + ''.join(rng.choice(alphabet) for _ in range(rng.randint(0, 3))))
        hs = [h for h in hs if 'D' in h]
        if len(hs) < 2:
            continue
        Lam = {h: Fr(rng.randint(1, 9), 20) for h in hs}
        sigma = {}
        for h in hs:
            for x in being_moments(h):
                sigma.setdefault(x, Fr(rng.randint(1, 9), 100))
        S_mass = {h: sum(sigma[x] for x in being_moments(h)) for h in hs}
        N = {h: len(being_moments(h)) for h in hs}
        widx = {h: i for i, h in enumerate(hs)}
        variants = {
            'stopping': lambda h, x: sigma[x],
            'mubar': lambda h, x: sigma[x] / S_mass[h],
            'SIA': lambda h, x: Fr(1),
            'SSA': lambda h, x: Fr(1, N[h]),
        }
        claimed_c = {
            'stopping': lambda h: Lam[h],
            'mubar': lambda h: Lam[h] / S_mass[h],
            'SIA': lambda h: Lam[h],
            'SSA': lambda h: Lam[h] / N[h],
        }
        for name, tau in variants.items():
            inst = [(widx[h], x, Lam[h] * tau(h, x)) for h in hs for x in being_moments(h)]
            S = Structure(len(hs), inst)
            pc = policy_coherent(S)
            ic = instance_coherent(S)
            assert pc is not None and ic is not None, name
            c = pc[0]
            for comp in pc[2]:
                ws = sorted(comp)
                r = c[ws[0]] / claimed_c[name](hs[ws[0]])
                assert all(c[w] / claimed_c[name](hs[w]) == r for w in ws), name
        n_a += 1
        # a 'look-ahead' weight: arbitrary function of (h, n): generally not coherent
        inst = [(widx[h], x, Lam[h] * Fr(rng.randint(1, 9), 100)) for h in hs for x in being_moments(h)]
        S = Structure(len(hs), inst)
        tab_ok = policy_coherent(S) is not None
        # compare with the criterion tau_h(n) = alpha(h) b(x): it is the same factorisation, nothing to add
        n_b += (not tab_ok)
    print('G(a), toy histories: %d random families; stopping, mu-bar, SIA, SSA coherent with'
          ' c = Lambda, Lambda/S, Lambda, Lambda/N (up to a factor per component)' % n_a)
    print('   arbitrary weights tau_h(n) (a stand-in for look-ahead): not coherent in %d of %d' % (n_b, n_a))

    # 3. mu-bar: c = Lambda/S depends on the pointer weights (so the pointer is not idle there)
    hs = ['D', 'DD']
    Lam = {'D': Fr(1, 2), 'DD': Fr(1, 2)}
    out = []
    for sig2 in (Fr(1, 10), Fr(1, 2)):
        sigma = {'D': Fr(1, 4), 'DD': sig2}
        S_mass = {'D': sigma['D'], 'DD': sigma['D'] + sigma['DD']}
        inst = [(0, 'D', Lam['D'] * sigma['D'] / S_mass['D']),
                (1, 'D', Lam['DD'] * sigma['D'] / S_mass['DD']),
                (1, 'DD', Lam['DD'] * sigma['DD'] / S_mass['DD'])]
        S = Structure(2, inst)
        pc = policy_coherent(S)
        assert pc is not None
        out.append(pc[0][0] / pc[0][1])
        post = S.posterior('D')
        out.append(post[0])
    print('mu-bar, worlds D and DD with Lambda = 1/2 each, sigma(D) = 1/4:')
    print('   sigma(DD) = 1/10: c(D)/c(DD) = %s, first being\'s probability of the short world = %s' % (out[0], out[1]))
    print('   sigma(DD) = 1/2 : c(D)/c(DD) = %s, first being\'s probability of the short world = %s' % (out[2], out[3]))
    print('   -> coherent, but c = Lambda/S changes with the pointer weight: the pointer is not idle.')

    # 2. G(b) policy reading
    n = 0
    for trial in range(300):
        # x: a finite history containing being-moments with observations o and o'
        k = rng.randint(2, 5)
        x = ''.join(rng.choice(['D', '0D', '1D']) for _ in range(k))
        bms = being_moments(x)
        obs_of = {bm: rng.choice(['o', 'op']) for bm in bms}
        if set(obs_of.values()) != {'o', 'op'}:
            continue
        h = x + rng.choice(['', '0', '01'])          # no being-moment after x
        hp = x + rng.choice(['D', '0D', '11D0'])     # exactly one more
        new = being_moments(hp)[-1]
        obs_of[new] = 'op'
        sigma = {bm: Fr(rng.randint(1, 9), 100) for bm in list(bms) + [new]}
        Lam = {h: Fr(rng.randint(1, 9), 20), hp: Fr(rng.randint(1, 9), 20)}
        inst = [(0, obs_of[bm], Lam[h] * sigma[bm]) for bm in being_moments(h)] + \
               [(1, obs_of[bm], Lam[hp] * sigma[bm]) for bm in being_moments(hp)]
        S = Structure(2, inst)
        sp = sum(sigma[bm] for bm in bms if obs_of[bm] == 'op')
        prod = cycle_product(S, (0, 1), ('o', 'op'))
        assert prod == (sp + sigma[new]) / sp and prod > 1
        assert policy_coherent(S) is None
        n += 1
    print('G(b) policy reading: %d random cases, cycle product = (s\' + sigma(new))/s\' > 1, not coherent' % n)
    # instance reading: same observation, different pointer weights in one world
    S = Structure(2, [(0, 'o', Fr(1, 2) * Fr(1, 10)), (0, 'o', Fr(1, 2) * Fr(1, 20)), (1, 'o', Fr(1, 2) * Fr(1, 10))])
    assert instance_coherent(S) is None
    print('G(b) instance reading: two being-moments of one world with the same observation and'
          ' different sigma: not coherent (checked on an example)')


# ------------------------------------------------------------------ 4: the four-mode language
def ilog2(n):
    return n.bit_length() - 1


def len_gamma(n):
    return 2 * ilog2(n) + 1


def len_delta(n):
    k = ilog2(n)
    return k + 2 * ilog2(k + 1) + 1


def len_omega(n):
    if n == 1:
        return 1
    k = ilog2(n)
    return (k + 1) + len_omega(k)


CODES = {'gamma': len_gamma, 'delta': len_delta, 'omega': len_omega}


def ceil_log2(N):
    return (N - 1).bit_length()


def weight_closed(code, pen, n, N):
    """weight of rank n in a clock world of N beings with a visible end (first note, Section 8)."""
    L = CODES[code]
    a = Fr(1) / (1 + 3 * Fr(1, 2 ** pen))
    forward = Fr(1, 2 ** L(n))
    uniform = Fr(1, 2 ** ceil_log2(N))
    backward = Fr(1, 2 ** L(N - n + 1))
    d = ilog2(N) - ilog2(n)
    doubl = Fr(1, 2 ** (L(d + 1) + ilog2(n)))
    return a * (forward + Fr(1, 2 ** pen) * (uniform + backward + doubl))


def validate_table_D():
    n = 117 * 10 ** 9
    table = {   # first note, Table D (closed rows): N2 = 10n, 10^3 n, 10^6 n, n^2, 10^40, 10^80
        ('omega', 1): [8.0, 44, 512, 769, 1025, 1230],
        ('omega', 5): [7.5, 31, 86, 91, 94, 96],
        ('omega', 10): [2.9, 3.8, 4.0, 4.0, 4.0, 4.0],
        ('delta', 1): [4.9, 58, 107, 161, 214, 303],
        ('delta', 5): [4.2, 16, 19, 20, 20, 21],
        ('delta', 10): [1.4, 1.6, 1.6, 1.6, 1.6, 1.6],
    }
    N2s = [10 * n, 1000 * n, 10 ** 6 * n, n * n, 10 ** 40, 10 ** 80]
    worst = 0.0
    for (code, pen), row in table.items():
        for N2, want in zip(N2s, row):
            got = float(weight_closed(code, pen, n, 2 * n) / weight_closed(code, pen, n, N2))
            rel = abs(got - want) / want
            worst = max(worst, rel)
            assert rel < 0.04, (code, pen, N2, got, want)
    print('four-mode language: my implementation reproduces the 36 "closed" entries of the first'
          ' note\'s Table D (largest relative difference %.3f, the table has 2-4 digits)' % worst)
    for code, want_bits in (('gamma', 73), ('delta', 47), ('omega', 49)):
        assert CODES[code](n) == want_bits
    assert (len_gamma(36), len_delta(36), len_omega(36)) == (11, 10, 12)


def lookahead_disagreement():
    N1 = 234 * 10 ** 9
    print('look-ahead disagreement: factor = [tau_h1(N1)/tau_h2(N1)] / [tau_h1(1)/tau_h2(1)]'
          '  = 1 / (cycle product),  N1 = 2.34e11')
    allv = []
    for code in ('omega', 'delta', 'gamma'):
        for pen in (0, 1, 5, 10, 20):
            row = []
            for e in (12, 15, 18, 21, 24):
                N2 = 10 ** e
                f = (weight_closed(code, pen, N1, N1) / weight_closed(code, pen, N1, N2)) / \
                    (weight_closed(code, pen, 1, N1) / weight_closed(code, pen, 1, N2))
                row.append(float(f))
                if code != 'gamma' and pen in (1, 5, 10, 20):
                    allv.append(float(f))
            print('   %-5s pen=%-2d  N2=1e12..1e24: ' % (code, pen) + '  '.join('%.3g' % v for v in row))
    print('   range over omega/delta, pen in {1,5,10,20}, N2 in {1e12,1e15,1e18,1e21,1e24}: %.3g .. %.3g'
          % (min(allv), max(allv)))
    # finer scan of N2 for the extremes
    lo, hi = None, None
    for code in ('omega', 'delta'):
        for pen in (1, 5, 10, 20):
            for e10 in range(120, 241):
                N2 = int(round(10 ** (e10 / 10)))
                f = float((weight_closed(code, pen, N1, N1) / weight_closed(code, pen, N1, N2)) /
                          (weight_closed(code, pen, 1, N1) / weight_closed(code, pen, 1, N2)))
                if lo is None or f < lo[0]:
                    lo = (f, code, pen, e10 / 10)
                if hi is None or f > hi[0]:
                    hi = (f, code, pen, e10 / 10)
    print('   finer scan (N2 = 10^12.0, 10^12.1, ..., 10^24.0): min %.3g at %s pen=%d N2=1e%.1f;'
          ' max %.3g at %s pen=%d N2=1e%.1f' % (lo + hi))


if __name__ == '__main__':
    toy_G()
    validate_table_D()
    lookahead_disagreement()
