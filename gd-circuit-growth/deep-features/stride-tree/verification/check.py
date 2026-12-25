"""Finite calculations and a small training experiment. Requires only NumPy."""
import math
from itertools import product
import numpy as np

rng = np.random.default_rng(41672)


def cube(d):
    return np.array(list(product([-1., 1.], repeat=d)))


def signs(x):
    return np.where(x >= 0., 1., -1.)


def teacher(x, flips):
    for f in flips:
        x = signs(x.reshape(len(x), -1, 3) @ f)
    return x[:, 0]


def channels(weights, x, linear=False, store=False):
    """The first index of each activation is the channel, the second the example."""
    m = len(weights)
    z = np.broadcast_to(x[None, :, :] / np.sqrt(x.shape[1]), (m,) + x.shape)
    states = []
    for row in weights.transpose(1, 0, 2):
        incoming = z.reshape(m, len(x), -1, 3)
        z = np.einsum('mbpj,mj->mbp', incoming, row)
        if not linear:
            z = np.tanh(z)
        if store:
            states.append((incoming, z))
    return z[:, :, 0], states


def backward(weights, states, multiplier, linear):
    m = len(weights)
    jac = np.zeros_like(weights)
    error = np.broadcast_to(multiplier, (m, len(multiplier)))[:, :, None]
    for level in reversed(range(len(states))):
        incoming, z = states[level]
        if not linear:
            error = error * (1.-z**2)
        jac[:, level, :] = np.einsum('mbpj,mbp->mj', incoming, error) / len(multiplier)
        if level:
            error = (error[:, :, :, None] * weights[:, None, None, level, :])
            error = error.reshape(m, len(multiplier), -1)
    return jac


def sample_gradient(weights, x, y):
    scores, states = channels(weights, x, store=True)
    return backward(weights, states, y-scores.mean(axis=0), False) / len(weights)


def verify():
    x = cube(9)
    flips = np.array([[-1, 1, 1], [1, -1, 1]])
    y = teacher(x, flips)
    w = rng.standard_normal((7, 2, 3))/math.sqrt(3.)
    direction = rng.standard_normal(w.shape)
    g = sample_gradient(w, x, y)
    step = 1.e-5
    outputs = [channels(w+e*step*direction,x)[0].mean(axis=0) for e in (1,-1)]
    loss = [((p-y)**2).mean()/2 for p in outputs]
    assert np.isclose((loss[1]-loss[0])/(2*step), np.sum(g*direction), atol=1.e-10)
    # The tree groups triples contiguously, so the fastest input index is level 1.
    b = flips/2
    assert np.allclose(x.T @ y / len(x), np.kron(b[1], b[0]))
    _, states = channels(w,x,linear=True,store=True)
    raw = backward(w,states,y,True)
    expected = b[None,:,:] * ((w*b).sum(axis=-1)[:,::-1,None]) / 3.
    assert np.allclose(expected,raw)
    print('All 512 two-level inputs: squared-loss directional derivative and tensor identities pass')
    for depth in [2,3,4,5]:
        u = rng.standard_normal((64,depth,3))
        f = rng.choice([-1,1],size=(depth,3))
        c = np.sum(u*f,axis=-1)
        orientation = np.sign(c.prod(axis=1,keepdims=True)/c)
        assert np.all(np.prod(orientation,axis=1) == np.sign(c.prod(axis=1))**(depth-1))
    print('Orientation identity passes at depths 2 to 5')
    lam = 1. + math.log(2./math.sqrt(3.))
    mu = 1. - np.euler_gamma/2 - math.log(6.)/2
    alpha = 2*lam/math.log(3.)
    assert lam+2*mu < math.log(3.)
    assert alpha-1 < 4./3 < 2.-math.log(5./3)/math.log(3.)
    assert math.log(3.)+lam-mu < 3.*math.log(3.)
    print(f'lambda {lam:.8f}, mu {mu:.8f}, critical exponent {alpha:.8f}')


def empirical():
    # A single small, fixed network. This is illustrative, not a finite-size bound.
    d = 27
    m = math.ceil(d**(4./3))
    w = rng.standard_normal((m, 3, 3))/math.sqrt(3.)
    f = rng.choice([-1.,1.],size=(3,3))
    train = rng.choice([-1.,1.], size=(8192, d))
    test = rng.choice([-1.,1.], size=(2048, d))
    ytrain, ytest = teacher(train, f), teacher(test, f)
    delta = np.zeros_like(w)
    print('One step, d=27, width', m, '(test MSE on 2048 fresh inputs)')
    for start in range(0,len(train),64):
        n = start+64
        delta += 64*sample_gradient(w,train[start:n],ytrain[start:n])
        if n in (64, 512, 2048, 8192):
            newweights = w + m*d**3*delta/n
            score = np.concatenate([channels(newweights, a)[0].mean(axis=0)
                                    for a in np.array_split(test,16)])
            print(f'n = {n:4d}, test MSE {((score-ytest)**2).mean():.6f}')


def window():
    # For ternary majority, -log |V_1| is Exp(1), so the sum is Gamma(L,1).
    print('Signal fraction in the leading linear calculation vs CLT, offsets -1,0,1')
    for depth in (9, 121, 1681):
        z = (rng.gamma(depth, 1., size=100000) - depth) / np.sqrt(depth)
        print(f'{depth:4d}',*[f'{(z<=u).mean():.4f}' for u in (-1,0,1)])
    print(' CLT',*[f'{math.erfc(-u/math.sqrt(2))/2:.4f}' for u in (-1,0,1)])


if __name__ == '__main__':
    verify()
    empirical()
    window()
