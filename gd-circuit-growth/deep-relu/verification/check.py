"""Illustration only. Plant XOR and its complement at m=4, below log(m)>=64.

Run with python check.py. NumPy stores Decimal arrays so that the very small
early-layer updates are resolvable. The nominal circuits, detector choices and
readout signs are prescribed. Seed 740 was selected to show two initial sign
errors. This run does not estimate initialization probability or test error.
The assertions require a normal Python launch without -O.
"""
from decimal import Decimal as D, getcontext
from itertools import product

import numpy as np

getcontext().prec = 70
rng = np.random.default_rng(740)
m, W, d, H = 4, 9, 2, 6
eta, tol = D(1) / 256, D("1e-54")
P = 16 * (d + W + 2)
X = np.array([[a, 1-a, b, 1-b] for a,b in product(range(2), repeat=2)], object)
Y = np.array([-1, 1, 1, -1], object)
S = np.array([1, -1, -1, -1], object)
widths = [2*d] + [m*W]*(H-1) + [m, m]
roots = [D(n).sqrt() for n in widths]


def norm(x):
    return sum((a*a for a in x.flat), D(0)).sqrt()


def noise(shape, radius):
    return np.vectorize(D.from_float, otypes=[object])(rng.uniform(-1,1,shape))*radius


def zeros(shape):
    return np.full(shape, D(0), dtype=object)


def nominal_layers():
    # Rows contain raw bias, then raw weights. Unused rows are constant zero.
    layers = [zeros((o, i+1)) for i,o in zip(widths, widths[1:])]
    for matrix in layers[:-1]:
        matrix[:,0] = -1

    # XOR via NAND layers. A unary gate is a copy. Each nominal wire has
    # value and complement rails. The two groups differ at the last NOR.
    stages = [[(0,1), (0,), (1,)], [(1,0), (2,0)], [(0,1)]]
    for t, gates in enumerate(stages):
        odd, even = {}, {}
        for j, inputs in enumerate(gates):
            i = 3*j
            a = 2*inputs[0]
            if len(inputs) == 2:
                b = 2*inputs[1]
                odd.update({i: [a+1,b+1], i+1: [a], i+2: [b]})
                even.update({2*j: [i], 2*j+1: [i+1,i+2]})
            else:
                odd.update({i: [a], i+1: [a+1]})
                even.update({2*j: [i], 2*j+1: [i+1]})
        for k, rows in [(2*t,odd), (2*t+1,even)]:
            for g in range(2):
                for i, selected in rows.items():
                    if k == H-1 and i != 1-g:
                        continue
                    row = g if k == H-1 else g*W+i
                    layers[k][row,0] = 1
                    for j in selected:
                        layers[k][row,1+j+(g*W if k else 0)] = -2*roots[k]
    for j, g in enumerate([0,1,0,1]):
        layers[-1][j,1+g] = -4*m
    return layers


nominal = nominal_layers()
initial = [A + noise(A.shape,D(1)/(m*P)**2) for A in nominal[:-1]]
U = nominal[-1]
w = U + noise(U.shape,D(1)/(8*D(m+1).sqrt())) / roots[-1]
w[:,0] += D(1)/roots[-1]
initial += [w, (S+noise(m,D(1)/8))/roots[-1]]


def forward(params):
    h = X
    inputs, hidden = [], []
    for A, root in zip(params[:-1], roots):
        z = np.column_stack((np.ones(4, dtype=object), h/root))
        h = np.maximum(z @ A.T, D(0))
        inputs.append(z)
        hidden.append(h)
    return inputs, hidden, h @ params[-1]


_, bits, _ = forward(nominal + [S])
np.testing.assert_array_equal(bits[H-1][:,:2], np.column_stack((Y<0,Y>0)))
expected = [h>0 for h in bits[:H]] + [(bits[H-1] @ U[:,1:].T)==0]
good = np.all(expected[-1] == (Y[:,None]==S), axis=0)
r = D(int((good & (S>0)).sum())*int((good & (S<0)).sum())) / m**2
assert r > 0


def energy(params):
    return (norm(params[-1])**2 + norm(params[-2]-U)**2)/2


def update_direction(params, cache, coeff):
    # Full matrices, including all off-group entries. No masks are frozen.
    inputs, hidden, _ = cache
    p = (hidden[-1]>0)*params[-1]
    grad = [None]*(H+1) + [coeff @ hidden[-1]]
    for k in reversed(range(H+1)):
        grad[k] = (p * coeff[:,None]).T @ inputs[k]
        if k:
            active = hidden[k-1]>0
            A = params[k][:,1:]
            prev = (p @ A)*active/roots[k]
            # Independent check of cancellation and layerwise contraction.
            residual = (p @ (A-nominal[k][:,1:]))*active/roots[k]
            assert norm(residual-prev) < tol
            for i in range(4):
                bound = energy(params)/roots[-1] if k == H else norm(p[i])/16
                assert norm(prev[i]) <= bound+tol
            p = prev
    return grad


def check_derivatives():
    # Central differences of actual mean hinge loss in a dense random
    # direction for every raw layer (including biases) and the readout.
    cache = forward(initial)
    G = update_direction(initial,cache,Y*(Y*cache[2]<1)/D(4))
    errors = []
    for j, g in enumerate(G):
        direction = noise(g.shape,D(1))
        step = D("1e-8")
        losses = []
        for sign in [-1,1]:
            test = initial.copy()
            test[j] = test[j] + sign*step*direction
            margins = Y*forward(test)[2]
            losses.append(sum(np.maximum(1-margins, D(0)))/D(4))
        actual = (losses[0]-losses[1])/(2*step)
        predicted = (direction*g).sum()
        errors.append(abs(actual-predicted)/abs(actual))
    print(f"max relative directional derivative error ({len(G)} blocks): {max(errors):.3E}")
    assert max(errors)<D("1e-15")


def train(online):
    params = initial.copy()
    bound = np.full(m,D(1)/(2*roots[-1]),object)
    mass, peak, weighted, error = (D(0),)*4
    updates = 0
    path, max_energy = [D(0)]*H, energy(initial)
    for t in range(4000):
        cache = forward(params)
        _, hidden, scores = cache
        for actual, mask in zip(hidden,expected):
            assert np.array_equal(actual>0,mask)
        for actual, mask in zip(hidden[:H],expected):
            assert np.all(abs(actual[mask]-1)<=D("0.25"))
        peak = max(peak,*(norm(A-B) for A,B in zip(params[:H],nominal)))
        assert peak <= D(1)/16
        margins = Y*scores
        if min(margins)>=1:
            break
        weights = np.array([int(i == t%4) for i in range(4)],object) if online else np.full(4,D(1)/4,object)
        weights = weights*(margins<1)
        q = sum(weights,D(0))
        if not q:
            continue
        G = update_direction(params,cache,weights*Y)
        path = [total+eta*norm(g) for total,g in zip(path,G)]
        # All raw updates use the same pre-step parameters.
        next_params = [p+eta*g for p,g in zip(params,G)]
        e, en = energy(params), energy(next_params)
        max_energy = max(max_energy,en)
        exact = e+2*eta*(weights @ margins)+eta**2*(norm(G[-1])**2+norm(G[-2])**2)/2
        error = max(error,abs(en-exact))
        assert error < tol
        assert en <= (1+5*eta**2*q)*e + 2*eta*q + tol
        weighted += q
        mass += eta*q
        assert en <= (4+2*mass)*(5*eta*mass).exp()
        assert r*mass.exp() <= (8*en)**2
        bound *= 1+eta*(weights @ expected[-1])
        v = next_params[-2]-U
        for i in np.where(good)[0]:
            assert S[i]*next_params[-1][i] >= bound[i]
            assert v[i,0]-2*norm(np.minimum(v[i,1:],D(0))) >= bound[i]
        params = next_params
        updates += 1
    else:
        raise AssertionError("unit margin not reached")
    motion = [norm(A-B) for A,B in zip(params,initial)]
    assert all(s>0 for s in motion)
    off_group = norm((params[H-1]-initial[H-1])[0,1+W:])
    assert off_group>0 and max(path)<=3*mass*max_energy/roots[-1]
    assert np.array_equal(np.sign(scores),Y) and min(margins)>=1
    print("cyclic online" if online else "uniform full batch")
    print(f"  updates={updates}, summed violation weights={weighted}, predictions={list(np.sign(scores))}")
    print("  final margins:", " ".join(f"{x:.6f}" for x in margins))
    print("  raw motion, lower layers, detectors, readout:", " ".join(f"{x:.3E}" for x in motion))
    print(f"  max lower displacement from nominal={peak:.6E}, max energy identity error={error:.3E}")
    print(f"  layer H cross-group motion at row 0={off_group:.6E}")
    print(f"  energy {energy(initial):.6f} -> {energy(params):.6f}, masks unchanged")


if __name__ == "__main__":
    print("XOR illustration only, m=4 below the theorem threshold. Planted discrete choices. Noise seed 740 selected for two initial errors.")
    print("Initial margins:", " ".join(f"{x:.6f}" for x in Y*forward(initial)[2]), "r =",r)
    check_derivatives()
    train(True)
    train(False)
