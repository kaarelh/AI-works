"""Finite checks for the full-channel tanh calculation.  Python 3 + NumPy."""
import itertools
import numpy as np

rng = np.random.default_rng(115107)
q, L, m = 3, 2, 2
d = q**L
x = np.array(list(itertools.product((-1., 1.), repeat=d)))
teacher = np.array([[1., -1., -1.], [-1., 1., -1.]])
b = teacher / 2
y = x
hidden = []
for gate in teacher:
    y = np.sign(y.reshape(len(x), -1, q) @ gate)
    hidden.append(y)
y = y.ravel()
mu = y @ x / len(x)
np.testing.assert_array_equal(mu, np.kron(b[1], b[0]))

W = [rng.normal(size=(q, m, k)) / (q*k)**.5 for k in (1, m)]
a = rng.normal(size=m)


def evaluate(xx, w, aa, s=1., t=1., linear=False, residual=None):
    states = [s*xx[..., None]]
    for wl in w:
        sub = states[-1].reshape(len(xx), -1, q, wl.shape[2])
        z = np.einsum('bsji,joi->bso', sub, wl)
        states.append(z if linear else np.tanh(z))
    pred = (t/m) * (states[-1][:, 0, :] @ aa)
    r = y - pred if residual is None else residual
    d_a = (t/m) * np.mean(r[:, None] * states[-1][:, 0, :], axis=0)
    g = (t/m) * r[:, None, None] * aa
    out = []
    for wl, h, prev in zip(w[::-1], states[:0:-1], states[-2::-1]):
        if not linear:
            g = g*(1.-h*h)
        out.append(np.einsum('bso,bsji->joi', g, prev.reshape(len(xx), -1, q, wl.shape[2]))/len(xx))
        g = np.einsum('bso,joi->bsji', g, wl).reshape(prev.shape)
    return pred, out[::-1], d_a, states[1:]


# Product representation and independent coordinate finite differences.
pred, grad, da, _ = evaluate(x, W, a, t=m, linear=True, residual=y)
M = [np.einsum('j,joi->oi', bj, wl) for bj, wl in zip(b, W)]
np.testing.assert_allclose(y @ pred / len(x), (a @ M[1] @ M[0]).item(), atol=1e-14)
for l in range(L):
    left = M[1].T @ a if l == 0 else a
    right = np.ones(1) if l == 0 else M[0][:, 0]
    np.testing.assert_allclose(grad[l], np.einsum('j,o,i->joi', b[l], left, right), atol=1e-14)
print('Linear correlation and both rank-one gradient identities verified.')

s = 1/d
base, ng, na, _ = evaluate(x,W,a,s)
for w, gw in zip(W+[a], ng+[na]):
    for i in np.ndindex(w.shape):
        old = w[i]
        def loss(change):
            w[i] = old+change
            f = evaluate(x,W,a,s)[0]
            return np.mean((y-f)**2)/2
        diff = (loss(-1e-5)-loss(1e-5))/2e-5
        w[i]=old
        np.testing.assert_allclose(gw[i], diff, atol=3e-10)
print('All nonlinear derivatives verified by centered finite differences.')

# The projection identity averaged over level signs and permutations.
def grad_matrix(w, aa):
    columns = []
    for u in np.eye(d):
        _, g, _, _ = evaluate(u[None, :], w, aa, linear=True, t=m, residual=np.ones(1))
        columns.append(np.concatenate([g0.ravel() for g0 in g]))
    return np.array(columns).T


A = grad_matrix(W,a)
P = np.linalg.pinv(A) @ A
signs = list(itertools.product((-1., 1.), repeat=q))
perms = list(itertools.permutations(range(q)))
Ts = [np.diag(ss) @ np.eye(q)[list(pp)] for ss in signs for pp in perms]
projections = []
for t1,t2 in itertools.product(Ts, repeat=2):
    T = np.kron(t2,t1)
    projections.append(T.T @ P @ T)
np.testing.assert_allclose(np.mean(projections,axis=0), np.eye(d)*np.linalg.matrix_rank(A)/d, atol=1e-12)
print('Mean row-space projection verified over all 2304 signed level permutations.')

# Direct simultaneous training. The scales are chosen for this small example.
s, t = d**(-3.), 1.
w0, a0 = [wl.copy() for wl in W], a.copy()
step = m*d**11
for k in range(3):
    pred, grad, da, h = evaluate(x, w0, a0, s=s, t=t)
    print('step', k, 'MSE', 'below 1e-12' if np.mean((y-pred)**2) < 1e-12 else '%.4g'%np.mean((y-pred)**2))
    if k > 0:
        for states, target in zip(h,hidden):
            for j in range(m):
                assert abs(np.mean(states[:,:,j]*target)) > 1.-1e-10
    w0 = [p+step*g for p,g in zip(w0,grad)]
    a0 += step*da
    step = m
assert np.max(abs(y-pred)) < 1e-6
print('One full-batch step learned both levels up to signs. The second recovered all 512 labels.')
