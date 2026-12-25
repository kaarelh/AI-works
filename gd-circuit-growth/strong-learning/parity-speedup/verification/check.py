"""Finite checks for the parity training and linear response calculations."""
import itertools
import math
from fractions import Fraction

import numpy as np
from numpy.polynomial.hermite_e import hermegauss

rng = np.random.default_rng(12)
for k in range(3, 12, 2):
    idx = np.arange((k+1)//2)
    zs = 2*idx+1
    coeff = np.array([(-1)**i * int(z) * math.comb(k, (k+int(z))//2)
                      for i, z in enumerate(zs)])
    nodes = zs**2
    assert np.all(coeff @ (nodes[:,None]**idx[None,:-1]) == 0)
    for a in (0.2, 0.5, 1, 3):
        assert coeff @ np.exp(-a*nodes) > 0
    rows = np.array(list(itertools.product((-1,1), repeat=k)))
    unit_margin = rows.sum(axis=1) == 1
    assert np.linalg.matrix_rank(rows[unit_margin]) == k
    assert np.all(rows[unit_margin].prod(axis=1)*(-1)**((k-1)//2) == 1)
    # Gaussian smoothing in the compact portion of a symmetric trajectory.
    g, w = hermegauss(100)
    w /= np.sqrt(2*np.pi)
    for p in (0.8, 2, 4):
        raw = p*zs[:,None]+g[None,:]
        ph = np.tanh(raw)
        assert coeff @ ((1-ph**2)@w) > 0
        assert (coeff/zs) @ ((-2*ph*(1-ph**2))@w) < 0
print("Odd degrees 3 through 11 pass the signed moment, span and smoothing checks.")

def data(D, k):
    x = np.array(list(itertools.product((-1.,1.), repeat=D)))
    f = (-1)**((k-1)//2)*x[:,:k].prod(axis=1)
    masks = np.array(list(itertools.product((0,1), repeat=D)))
    basis = np.column_stack([x[:,np.where(mask)[0]].prod(axis=1) for mask in masks])
    return x, f, basis

def row(theta, x, f):
    z, w = theta[0], theta[1:]
    m = np.tanh(x@w)
    g = 1-m*m
    J = np.column_stack([m, z*g[:,None]*x])
    B = np.zeros((len(theta),len(theta)))
    B[0,1:] = B[1:,0] = (f*g)@x/len(f)
    B[1:,1:] = x.T @ ((-2*z*f*m*g)[:,None]*x)/len(f)
    return z*m, J, B

for D, k in ((5,3),(6,5)):
    x, f, basis = data(D,k)
    theta = rng.normal(size=D+1)/np.sqrt(D)
    lam = D**((k-2)/2)
    alpha = 0.001
    eta = alpha/(lam*np.sqrt(D))
    q, J, B = row(theta, x, f)
    sig = f-lam*np.sqrt(D)*q
    physical = theta+eta*(J.T@sig)/len(f)
    # Differentiate in standardized coordinates, then switch back.
    def value(std):
        score = lam*std[0]*np.tanh(x@std[1:]/np.sqrt(D))
        return 0.5*np.mean((f-score)**2)
    std = theta*np.sqrt(D)
    eps = 1.e-5
    grad = np.array([(value(std+eps*e)-value(std-eps*e))/(2*eps)
                     for e in np.eye(D+1)])
    normalized = (std-(alpha/lam**2)*grad)/np.sqrt(D)
    assert np.allclose(physical,normalized,atol=5.e-10,rtol=0)

    s = np.array([0.08,0.06,0.12,0.03])
    def run(theta, e):
        for t,h in enumerate(s):
            J = row(theta,x,f)[1]
            theta = theta+J.T@(h*f-(e if t==0 else 0))/len(f)
        return row(theta,x,f)[0]
    resp = np.zeros((len(x),len(x)))
    for signs in x:
        t = theta*np.r_[signs[:k].prod(), signs]
        init = t.copy()
        J0 = row(t,x,f)[1]
        jac = np.eye(D+1)
        for a,h in enumerate(s):
            q,J,B = row(t,x,f)
            if a>0:
                jac = (np.eye(D+1)+h*B)@jac
            t += h*(J.T@f)/len(f)
        K = row(t,x,f)[1]@jac@J0.T/len(f)
        e = rng.normal(size=len(f))
        fd = (run(init,-eps*e)-run(init,eps*e))/(2*eps)
        assert np.allclose(fd,K@e,atol=1.e-8,rtol=0)
        resp += K/len(x)
    Walsh = basis.T@resp@basis/len(x)
    assert np.max(np.abs(Walsh-np.diag(np.diag(Walsh)))) < 1.e-12
print("Gradient scaling, response sign, matrix order and Walsh diagonality pass in dimensions 5 and 6.")

for k in range(3,102,2):
    low_log = Fraction(k-3,2)-Fraction(4,k-1)
    for j in range(1,k,2):
        r = Fraction(k-j,k-1)
        d_exp = Fraction(j+1,2)-Fraction(k-1,2)
        log_exp = Fraction(j+1,2)-2*r-low_log
        assert d_exp<=0
        if d_exp == 0:
            assert log_exp==1
print("Weighted lag exponent gives at most one logarithm through degree 101.")
