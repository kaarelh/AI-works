"""Tests of the finite algebra in the scalar probe criterion. Python 3 + NumPy."""
import math
import itertools
import numpy as np

rng = np.random.default_rng(17304)


def ip(a, b):
    return a @ b / len(a)


def remove(v, basis):
    out = v.copy()
    for q in basis:
        out -= ip(q, v) * q
    return out


def normalize(v):
    return v / np.sqrt(ip(v, v))


class Probes:
    def __init__(self, m):
        self.m = m
        self.hist = []
        self.A = np.zeros((m, m))

    def side(self, reverse):
        return [u for r, u, z, v in self.hist if r == reverse]

    def answer(self, q, reverse):
        same = self.side(reverse)
        direction = remove(q, same)
        if len(same) < self.m and np.linalg.norm(direction) > 1e-9:
            u = normalize(direction)
            z = rng.normal(size=self.m)
            v = z.copy()
            for rev, u0, z0, v0 in self.hist:
                if rev != reverse:
                    v += (ip(u, z0) - ip(z, u0)) * u0
            unexplored = remove(z, self.side(not reverse))
            term = np.outer(unexplored, u) / self.m
            self.A += term.T if reverse else term
            self.hist.append((reverse, u, z, v))
            for rev, u0, _, v0 in self.hist:
                assert np.allclose((self.A.T if rev else self.A) @ u0, v0)
        answer = np.zeros_like(q)
        for rev, u, z, v in self.hist:
            if reverse == rev:
                answer += ip(q, u) * v
        return answer

    def complete(self):
        I = np.eye(self.m)
        P = [I - sum(np.outer(u, u) / self.m for u in self.side(rev))
             for rev in [False, True]]
        R = rng.normal(size=(self.m, self.m)) / np.sqrt(self.m)
        A = self.A + P[1] @ R @ P[0]
        for rev, u, z, v in self.hist:
            assert np.allclose((A.T if rev else A) @ u, v)
        return A


def check_replay():
    H, T, d = 3, 4, 5
    X = rng.choice([-1, 1], size=(3, d))
    X[2] = X[0]
    y = np.array([-1, 1, -1])
    eta = .13
    for m in (5, 42):
        W0 = rng.normal(size=(m, d)) / np.sqrt(d)
        b0 = rng.normal(size=(H, m))
        a0 = rng.normal(size=m)
        probes = [Probes(m) for _ in range(H-1)]

        def run(direct):
            W, b, a = W0.copy(), b0.copy(), a0.copy()
            D = np.zeros((H-1, m, m))
            trace = []
            for step in range(T+1):
                rows = []
                for x, target in zip(X, y):
                    h = [np.tanh(W @ x + b[0])]
                    for j, P in enumerate(probes):
                        val = direct[j] @ h[j] if direct else P.answer(h[j], False)
                        h.append(np.tanh(val + D[j] @ h[j] + b[j+1]))
                    r = target - ip(a, h[-1])
                    trace.append(r)
                    if step == T:
                        continue
                    p = [a * (1 - h[-1]**2)]
                    for j in reversed(range(H-1)):
                        val = direct[j].T @ p[0] if direct else probes[j].answer(p[0], True)
                        p.insert(0, (val + D[j].T @ p[0]) * (1 - h[j]**2))
                    rows.append((x, r, h, p))
                for x, r, h, p in rows:
                    s = eta * r / len(X)
                    a += s*h[-1]
                    W += s*np.outer(p[0], x)
                    b += s*np.asarray(p)
                    for j in range(H-1):
                        D[j] += s*np.outer(p[j+1], h[j]) / m
            return np.asarray(trace)

        trajectory = run([])
        replay = run([p.complete() for p in probes])
        assert np.max(abs(trajectory - replay)) < 1e-8
        print("Adaptive replay, 3 layers, 4 steps, dependent inputs, width", m, "pass")


def check_chain():
    # Binary analog of a Gaussian column, two steps, m=3.
    # The second probe can depend on the whole first column, including other rows.
    paths = list(itertools.product([-1, 1], repeat=6))
    condition = [r for r in paths if r[0]*r[5] + r[1]*r[3] + r[2]*r[4] >= 1]
    def charge(recs):
        total = 0.0
        for h in set(a for a, b in recs):
            block = [b for a, b in recs if a == h]
            for b in (-1, 1):
                c = block.count(b)
                if c:
                    total += c/len(recs) * math.log(2*c/len(block))
        return total
    initial, nextrow = [], []
    for r in condition:
        for i in range(3):
            initial.append((None, r[i]))
            nextrow.append(((r[i], r[(i+1) % 3]), r[i+3]))
    d = charge(initial) + charge(nextrow)
    assert 0 < d <= -math.log(len(condition)/len(paths))/3 + 1e-13
    print("Conditioning and one-row entropy inequality on a discrete example: pass")


def check_dual():
    # Finite analog. Compute nested log partition by direct optimization over
    # the two free probe choices and the corresponding entropic tilts.
    x = np.array([-1., .5, 1.])
    u = np.array([-1., 1.])
    z = np.array([-2., 0., 1.])
    a, b = np.array([.5, .4, .1]), np.array([.25, .5, .25])
    F = (x[:, None, None] + u[None, :, None] * z[None, None, :])**2
    G = np.exp(.41 * F) @ b
    nested = np.log(a @ G.max(axis=1))
    best = -np.inf
    for choices in itertools.product(range(len(u)), repeat=len(x)):
        H = .41 * F[np.arange(len(x)), choices]
        p = np.exp(H) * a[:, None] * b
        p /= p.sum()
        obj = np.sum(p * (H - np.log(p / a[:, None] / b)))
        best = max(obj, best)
    assert abs(best - nested) < 1e-12
    print("Nested log partition and optimal tilted law on a finite grid: pass")


if __name__ == "__main__":
    check_replay()
    check_chain()
    check_dual()
