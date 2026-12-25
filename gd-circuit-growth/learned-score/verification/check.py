"""Exact checks of the two examples, including the reweighting argument."""
from collections import defaultdict
from itertools import product
from math import comb, prod


def check(d):
    # The degree-one example omits bit zero. The other uses about half the bits.
    I = ((1 << d)-2, (1 << (2 * ((d+2)//4)))-1)
    moments = [[0]*d for _ in I]
    center = 0
    mass = squared = 0
    # Integer Walsh transform of each Hamming level at each degree.
    shell = defaultdict(int)
    for x in product([-1, 1], repeat=d):
        z = sum(x)
        center += abs(z) == 1
        p = z*z-1
        mass += p
        squared += p*p
        for j, mask in enumerate(I):
            chi = prod(bit for i, bit in enumerate(x) if mask & (1 << i))
            f = z if abs(z) == 1 else chi
            for i, bit in enumerate(x):
                moments[j][i] += bit*f
            assert p*f == p*chi
            if j == 0:
                pred = z if abs(z) == 1 else x[0] * (-1)**((d-z)//2)
                assert f == pred
        chi = 1
        for k in range(d+1):
            shell[z, k] += chi
            if k < d:
                chi *= x[k]
    assert all(d*a == center for row in moments for a in row)
    assert mass == 2**d*(d-1)
    assert squared <= 4*(d-1)**2*2**d
    # Exact worst case over all h with |h(z)| <= 1, by degree.
    for k in range(d+1):
        worst = sum((z*z-1)*abs(shell[z, k]) for z in range(-d, d+1, 2))
        assert comb(d, k)*worst**2 <= 4*mass**2


if __name__ == '__main__':
    for d in range(3, 16, 2):
        check(d)
    print('Identical first moments, reconstruction and reweighting bounds passed for odd d from 3 to 15.')
