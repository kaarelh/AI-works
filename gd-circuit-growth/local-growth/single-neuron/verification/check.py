"""Finite tests of identities in the projected single-neuron flow."""
from math import comb, factorial
import numpy as np
from scipy.special import roots_hermitenorm, eval_hermitenorm

G, w = roots_hermitenorm(320)
w /= np.sqrt(2*np.pi)


def close(x, y, tol=2e-9):
    np.testing.assert_allclose(x, y, atol=tol, rtol=tol)


def moments(k, s, r):
    l = k//2
    h = np.arange(0, k+1)
    S = 2*h-k
    Y = (-1.)**(l+k-h)
    weights = np.array([comb(k, j)/2**k for j in h])
    # Conditional averages of a fixed j-bit product at each level.
    P = np.array([[sum((-1)**(j-i)*comb(j, i)*comb(k-j, b-i)
                      for i in range(j+1) if 0 <= b-i <= k-j)
                   /comb(k, b) for b in h] for j in h])
    close((P*weights)@P.T, np.diag([1/comb(k, j) for j in h]))
    F = np.tanh(s*S[:, None]+r*G)
    EY = weights*Y
    T = EY@(F@w)
    Ts = (EY*S)@((1-F**2)@w)
    Tr = EY@((1-F**2)@(G*w))
    R = F-T*Y[:, None]
    for j in range(k-1):
        for a in range(k-1-j):
            b = P[j, :, None]*eval_hermitenorm(a, G)/np.sqrt(factorial(a))
            R -= b*comb(k, j)*(weights@((b*F)@w))
    N = weights@(R**2@w)
    Ns = 2*(weights*S)@(((1-F**2)*R)@w)
    Nr = 2*weights@(((1-F**2)*R)@(G*w))
    close(r*Nr, weights@(R**2@((G*G-1)*w)))
    close(r*Ns, (weights*S)@(R**2@(G*w)))
    close(r*Tr, EY@(F@((G*G-1)*w)))
    if k == 3:
        rem = F-(F@w)[:, None]-((1-F**2)@w)[:, None]*r*G
        close(N, weights@(rem**2@w)+r*r*Ts*Ts/3)
    return np.array([T, N]), np.array([Ts, Ns]), np.array([Tr, Nr])


print("Finite quadrature tests with independent fair bits and Gaussian noise")
for k in (3, 5, 7):
    for s, r in ((.4, .3), (.8, 1.), (2., .9)):
        x, ds, dr = moments(k, s, r)
        h = 1.e-5
        close(ds, (moments(k, s+h, r)[0]-moments(k, s-h, r)[0])/(2*h))
        close(dr, (moments(k, s, r+h)[0]-moments(k, s, r-h)[0])/(2*h))
        assert ds[0] > 0 and dr[0] < 0
        if k == 3:
            assert dr[1]*x[0]-2*dr[0]*x[1] > 0
    print(f"k={k}: moments, derivatives and Gaussian integration by parts passed.")
for l in range(1, 9):
    k = 2*l+1
    for j in range(l+1):
        product = 1
        for i in range(l+1):
            if i != j:
                product *= (k-2*j)**2-(k-2*i)**2
        assert product*(k-2*j) == (-1)**j*4**l*factorial(j)*factorial(k-j)
print("Exact divided-difference denominators passed for odd k from 3 to 17.")
for b in np.arange(.01, 1., .01):
    for c in np.arange(.01, 1., .01):
        p, q = np.sqrt(b*c), b+c
        v = np.sqrt(1-p*p)
        g = (2-q)*p*p/(2*v*v)
        a1 = (2-q)*(1+v)/(2*v*v)-(q-b*b-c*c)/(2-q)
        a2_lower = g*g/(2*(1-v))
        assert a1 >= -(1-v)/2 and a2_lower >= (1-v)/8
print("Covariance derivative coefficient bounds passed on a 99 by 99 grid.")
