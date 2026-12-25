"""Finite checks. Python 3 and NumPy only."""
import os
for key in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS"):
    os.environ[key] = "1"
from itertools import product
import numpy as np


def cube(d):
    return np.asarray(list(product((-1., 1.), repeat=d)))


def majority(x):
    return np.sign(np.sum(x, axis=-1))


def pattern_test():
    u = np.array([[1,1,1],[-1,1,1],[1,-1,1],[1,1,-1]],float)
    Q = u @ u.T
    assert np.allclose(Q,[[3,1,1,1],[1,3,-1,-1],[1,-1,3,-1],[1,-1,-1,3]])
    rng = np.random.default_rng(65)
    E = rng.uniform(-1e-5,1e-5,Q.shape)
    h = np.zeros(4)
    worst = 1.
    for _ in range(30000):
        z = (Q+E)@h
        h += .005*(1-np.tanh(z)**2)
        worst = min(worst,h[1:].min()/h[1:].max())
        assert worst >= .9 and h[0] <= 2*h[1:].max()
    print("accumulated coefficients with perturbed majority Gram", np.round(h,6))
    print("minimum close-vote ratio %.8f" % worst)


class Tree:
    def __init__(self, m, tau, zeta, seed):
        self.m = m
        self.tau = tau
        self.zeta = zeta
        rng = np.random.default_rng(seed)
        self.lower = [rng.normal(size=(m,3))*tau/np.sqrt(3*m) for _ in range(3)]
        self.top = rng.normal(size=(m,3*m))*zeta/np.sqrt(3*m)
        self.a = rng.normal(size=m)*zeta/np.sqrt(m)
        self.b2 = self.a.copy()*np.sqrt(m)/zeta
        self.b1 = np.sqrt(3)/zeta*(self.b2 @ self.top)
        self.x = cube(9)
        self.points = cube(3)
        self.masks = np.array([[1,1,1],[1,-1,1],[-1,1,-1]])
        self.idx = [((x+1)/2 @ np.array([4,2,1])).astype(int)
                    for x in np.split(self.x,3,axis=1)]
        self.bits = np.array([majority(self.points*self.masks[i]) for i in range(3)])
        self.y = majority(np.array([self.bits[i][idx] for i,idx in enumerate(self.idx)]).T)

    def forward(self):
        self.H = [np.tanh(np.sqrt(self.m)*self.points @ W.T) for W in self.lower]
        self.R = np.hstack([H[idx] for H, idx in zip(self.H,self.idx)])
        self.h = np.tanh(self.R @ self.top.T)
        self.pred = self.h @ self.a / np.sqrt(self.m)
        return .5*np.mean((self.pred-self.y)**2)

    def directions(self):
        r = (self.y-self.pred)/np.sqrt(self.m)/len(self.x)
        d = np.outer(r,self.a)*(1-self.h*self.h)
        dtop = d.T @ self.R
        back = (d @ self.top)*(1-self.R*self.R)
        lower = [v.T @ (np.sqrt(self.m)*self.points[idx])
                 for v, idx in zip(np.split(back,3,axis=1),self.idx)]
        return lower+[dtop,r @ self.h]

    def params(self):
        return self.lower+[self.top,self.a]

    def report(self, step):
        lower = np.hstack([b[:,None]*np.sign(B)[None,:] for b,B in
                           zip(self.bits,np.split(self.b1,3))])
        low_err = np.sqrt(np.mean((np.hstack(self.H)-lower)**2))
        high_err = np.sqrt(np.mean((self.h-np.outer(self.y,np.sign(self.b2)))**2))
        print("step %5d  MSE %.7f  signs wrong %3d  channel RMS (%.5f, %.5f)" %
              (step, np.mean((self.pred-self.y)**2), np.sum(self.pred*self.y<=0),
               low_err,high_err))


def check_gradients():
    net = Tree(7,.4,.6,721)
    net.forward()
    direct = net.directions()
    rng = np.random.default_rng(51)
    errors = []
    for W,D in zip(net.params(),direct):
        v = rng.normal(size=W.shape)
        v /= np.linalg.norm(v)
        a = 1e-5
        W += a*v
        left = net.forward()
        W -= 2*a*v
        right = net.forward()
        W += a*v
        errors.append(abs((left-right)/(2*a)+np.sum(v*D)))
    print("maximum directional discrepancy %.4g" % max(errors))
    assert max(errors)<1e-7


def train():
    eta = .1
    net = Tree(16,.35,.22,55)
    T1, T2 = 15., 45.
    steps = (int(np.ceil(T1*2*np.sqrt(3)/(eta*net.zeta**2))),
             int(np.ceil(T2/(eta*net.zeta))), 40)
    print("nine-bit cube, m=16, hidden gains .35 .22, rate .1")
    old = net.forward()
    step = 0
    net.report(step)
    min_drop = np.inf
    for phase,count in enumerate(steps):
        for _ in range(count):
            for i,(W,D) in enumerate(zip(net.params(),net.directions())):
                rate = eta if max(0,i-2)==phase else 1e-12
                W += rate*D
            step += 1
            new = net.forward()
            min_drop = min(min_drop,old-new)
            old = new
        net.report(step)
    print("minimum decrease of half squared loss %.5g" % min_drop)
    assert min_drop > 0 and np.all(net.pred*net.y>0)


if __name__ == '__main__':
    pattern_test()
    check_gradients()
    train()
