"""Exact degree profiles of majorities, plus the first parameter update."""
import math
import numpy as np


def check_triples(k):
    # Integer keys proportional to F1, F3, F5. Each assignment of
    # counts for the four possible triple sums describes a whole orbit.
    keys = {}
    shared = {}
    for a in range(k + 1):
        for b in range(k - a + 1):
            for c in range(k - a - b + 1):
                d = k - a - b - c
                T = 3*a + b - c - 3*d
                P = a - b + c - d
                U = a + d
                powers = [0,T,k+8*U,7*T+6*P,k+80*U,61*T+60*P]
                e = [1]
                for j in range(1, 6):
                    s = sum((-1)**(i+1)*powers[i]*e[j-i] for i in range(1,j+1))
                    assert s % j == 0
                    e.append(s//j)
                p1 = T
                p3 = -4*(k-2)*P-e[3]
                p5 = 4*(k-4)*(P*e[2]-T*(4*U-k)+2*T+3*P)+3*e[5]
                key = p1, p3, p5
                assert key not in keys
                keys[key] = (T, P, U)
                shared.setdefault((p1, p3), set()).add(T > P)
    assert len(keys) == math.comb(k+3, 3)
    print(f"k={k:2d} orbits={len(keys):5d} full triples distinct; "
          f"opposite-label ties through degree 3={sum(len(s)==2 for s in shared.values())}")


def check_kernel():
    # Compare block polynomials to exact Fourier expansion on the raw cube.
    d = 8
    x = 1.-2*((np.arange(2**d)[:,None] >> np.arange(d)) & 1)
    blocks = np.stack((x[:,:3].prod(1), np.sign(x[:,3:6].sum(1)), x[:,6:].prod(1)), 1)
    y = np.sign(blocks.sum(1))
    v = 1.37
    u = (v+x@x.T/d)/(1+v)
    K = (1+v)*(np.sqrt(np.maximum(0, 1-u*u))+u*(np.pi-np.arccos(u)))/(2*np.pi)
    score = (1+K)@y/len(y)
    gap = abs(score[y>0,None] - score[y<0]).min()
    assert gap > 1e-8
    basis = (-1.)**(((x<0).astype(int)@(x<0).astype(int).T))
    coeff = y@basis/len(y)
    for z in (.2, .7, 1.):
        raw = basis@(coeff*z**((x<0).sum(1)))
        a, b, c = z**3 * blocks[:,0], (z*x[:,3:6].sum(1)-z**3*x[:,3:6].prod(1))/2, z**2*blocks[:,2]
        assert np.allclose(raw, (a+b+c-a*b*c)/2)
    print(f"Mixed eight-bit gate example, kernel score gap={gap:.8f}")


def check_step():
    rng = np.random.default_rng(433)
    n,m,d = 9,6,4
    x = rng.choice([-1., 1.], (n,d))
    y = rng.choice([-1., 1.], n)
    shapes = [(m,d),(m,),(m,m),(m,),(m,)]
    params = [rng.normal(size=s) for s in shapes]
    direction = [rng.normal(size=s) for s in shapes]
    def objective(t):
        W, beta, B, a, c = [p+t*h for p,h in zip(params,direction)]
        h = np.maximum(x@W.T+beta,0)
        H = np.maximum(a+h@B.T/m,0)
        e = y-H@c/m
        k = e[:,None]*(H>0)*c
        dh = (k@B/m)*(h>0)
        # Effective increments with normalized rate one.
        inc = [dh.T@x/n,dh.mean(0), k.T@h/(m*n),k.mean(0), H.T@e/n]
        directional = -sum(np.sum(i*j) for i,j in zip(inc,direction))/m
        return .5*np.mean(e*e), directional
    assert abs((objective(1e-6)[0]-objective(-1e-6)[0])/2e-6-objective(0)[1]) < 1e-8
    print("Simultaneous effective update passed.")


for k in (1,3,5,9,15,21,33,41,55):
    check_triples(k)
check_kernel()
check_step()
