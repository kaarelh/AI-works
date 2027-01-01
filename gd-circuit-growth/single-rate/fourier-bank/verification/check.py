"""Check finite identities in the circuit test and the two query examples.

Requires NumPy. The tensor variances below are illustrative positive constants.
All expectations over signs use full cubes. This does not train a network.
"""
from itertools import combinations, product
from math import comb, pi
import numpy as np

rng = np.random.default_rng(96018)


def cube(d):
    return np.array(list(product((-1, 1), repeat=d)), dtype=float)


def match(actual, expected):
    np.testing.assert_allclose(actual, expected, rtol=1e-10, atol=1e-10)


def gates():
    d, J = 6, 2
    x = cube(d)
    n = len(x)
    levels = np.array([i.bit_count() for i in range(n)])
    chi = np.column_stack([np.prod(x[:, [i for i in range(d) if key >> i & 1]], axis=1)
                           for key in range(n)])
    f = rng.choice([-1., 1.], n)
    hat = chi.T @ f / n
    projected = chi @ (hat * (levels <= 2*J))
    dot = x @ x.T / d
    mask = .6 + .2 * dot + .1 * dot**2
    tensor = [np.ones((n, 1))]
    for _ in range(J):
        tensor.append((tensor[-1][:, :, None]*x[:, None, :]).reshape(n, -1)/np.sqrt(d))
    for i, mat in enumerate(tensor):
        match(mat @ mat.T, dot**i)

    # Independent Gaussian components of the gate. The last variance represents
    # powers above J, which are averaged out in the Hermite coefficients.
    Q = np.array([.8, .2, .09, .04])
    kap = [.43, .26, .11]
    indices = [(b, i, j) for b, i, j in product(range(J+1), repeat=3) if b+i+2*j <= J]
    normal, wt = np.polynomial.hermite.hermgauss(64)
    normal, wt = np.sqrt(2)*normal, wt/np.sqrt(pi)

    def hermite(t):
        return np.array([np.ones_like(t), t, (t*t-1)/np.sqrt(2)])

    def draw():
        z0 = rng.normal()*np.sqrt(Q[0])
        z1, z2 = (hermite(tensor[a] @ rng.normal(size=d**a)) for a in (1, 2))
        D = [np.sqrt(kap[a])*(m @ rng.normal(size=d**a)) for a, m in enumerate(tensor)]
        sigma = np.sqrt(sum(Q[1:]))
        co = hermite(normal) @ (wt / np.cosh(z0+sigma*normal)**2)
        V = np.zeros(n)
        for b, i, j in indices:
            # Rotate the scalar Gaussian integral into the sum direction.
            c = co[i+j] * np.sqrt(comb(i+j, i)) * (np.sqrt(Q[1])/sigma)**i * (np.sqrt(Q[2])/sigma)**j
            V += D[b]*c*z1[i]*z2[j]
        match((chi.T @ V / n)[levels > J], 0.)
        p = mask @ (projected * V) / n
        match(p, mask @ (f * V) / n)
        match((chi.T @ p / n)[levels > J], 0.)
        return p

    bank = []
    for count in (0, 1, 2)*8:
        values = np.ones(n)
        p = np.ones(n)
        for _ in range(count):
            score = draw()
            values *= np.where(score >= 0., 1., -1.)
            p *= score
        match(values, np.sign(p))
        match((chi.T @ p / n)[levels > J*J], 0.)
        bank.append(values)
    print("Checked tensor covariances, degree cutoffs and 24 gate factorizations on a 6-bit cube")

    signs = np.column_stack(bank)
    features = signs / np.sqrt(len(bank))
    kernel = features @ features.T
    for power in range(3):
        assert np.linalg.eigvalsh(kernel**power).min() >= -1e-10
    match(np.diag(kernel), 1.)
    for T in (.125, 1., 15., 1e3):
        w = np.linalg.solve(features.T @ features / n + np.eye(len(bank)) / T,
                            features.T @ f / n)
        primal = np.mean((f-features @ w)**2) + w @ w / T
        g = np.linalg.solve(np.eye(n)+T*kernel/n, f)
        dual = (f @ g / n)**2 / (g @ g / n + T*np.linalg.norm(g @ features / n)**2)
        match(primal, f @ g / n)
        match(primal, dual)
    print("Checked kernel positivity and equality of primal, resolvent and dual costs at 4 deadlines")


def queries():
    s, d = 3, 9
    x = cube(d)
    n = len(x)
    count = x[:, :s].sum(axis=1)
    event = abs(count) == 1
    mean_abs = np.mean(abs(count))/np.sqrt(s)
    prob = event.mean()
    hidden = list(combinations(range(s, d), s))
    hard = []
    for S in hidden:
        p = np.prod(x[:, S], axis=1)
        z = x[:, S].sum(axis=1)/np.sqrt(s)
        hard.append(p*~event)
        for b in (-1, 1):
            f = np.where(event, np.sign(count*z), b*p)
            match(f.mean(), 0.)
            pair = (f*x[:, 0]) @ x[:, s:] / n
            expected = np.array([int(j in S) for j in range(s, d)])*prob*mean_abs/s**1.5
            match(pair, expected)
            assert tuple(np.flatnonzero(pair > .001)+s) == S
            match(f @ p / n, b*(1-prob))
    h = np.column_stack(hard)
    match(h.T @ h / n, (1-prob)*np.eye(len(hidden)))
    print("Checked exact two-round recovery of all 40 hidden parities with hints and orthogonality of their hard terms")

    for s in (3, 5):
        # Factor the correlation calculation over three independent blocks.
        x = cube(s)
        maj = np.sign(x.sum(axis=1))
        m1 = np.mean(maj*x[:, 0])
        m3 = np.mean(maj*x[:, 0]*x[:, 1]*x[:, 2])
        match(m3, -m1/(s-2))
        outer = cube(3)
        label = np.sign(outer.sum(axis=1))
        match(label, (outer.sum(axis=1)-np.prod(outer, axis=1))/2)
        blocks = np.repeat(np.arange(3), s)
        counts = np.zeros((3*s, 3*s), int)
        for triple in combinations(range(3*s), 3):
            occupied = len(set(blocks[list(triple)]))
            co = {1: m3/2, 2: 0., 3: -m1**3/2}[occupied]
            if co:
                for i, j in combinations(triple, 2):
                    counts[i, j] += 1
        for i, j in combinations(range(3*s), 2):
            assert counts[i, j] == (s-2 if blocks[i] == blocks[j] else s)
    print("Checked one-round triple-count grouping for majorities of three blocks of sizes 3 and 5")


if __name__ == '__main__':
    gates()
    queries()
