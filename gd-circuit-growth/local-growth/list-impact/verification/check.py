"""Finite-list spot checks. Requires NumPy and SciPy."""
from itertools import combinations, product
from math import comb
import numpy as np
from scipy.integrate import quad
from scipy.special import roots_hermitenorm

def close(a, b, tol=1e-10):
    np.testing.assert_allclose(a, b, atol=tol, rtol=tol)

# Check the local rule directly on the 256 equally likely blocks.
block = np.array(list(product((-1., 1.), repeat=8)))
def local(s):
    return (s/2)*(abs(s)==2), np.select(
        [(abs(s)==0)|(abs(s)==8), (abs(s)==4)|(abs(s)==6)], [1., -1.])

S = block.sum(axis=1)
A, U = local(S)
close(np.mean(A!=0), 7/16)
close(np.mean(U), 0)
close((A@block)/256, np.full(8, 7/64))
close(-np.mean(U*S*S)/2, 21/8)
close(A*A+U*U, 1.)
P = lambda t: (70+2*np.cos(8*t)-16*np.cos(6*t)-56*np.cos(4*t))/256
B = lambda t: (7/16)*np.sin(2*t)
angles = np.linspace(-np.pi, np.pi, 301)
close(U@np.cos(S[:, None]*angles)/256, P(angles))
close(A@np.sin(S[:, None]*angles)/256, B(angles))
assert np.min(P(angles)-np.sin(angles)**2/32) > -2e-14
print("Enumerated all eight-bit blocks and checked Fourier factors.")

# Two ordinary stages and one terminal stage, compressed by their sums.
bits = np.array([-1.,1.])
sums = np.arange(-8.,9.,2.)
normal, ng = roots_hermitenorm(128)
ng /= ng.sum()
fair = np.array([.5,.5])
mass = np.array([comb(8,j) for j in range(9)])/256
weights = [fair, fair, mass, mass, fair, ng]
x,y,s,t,v,g = np.ix_(bits, bits, sums, sums, bits, normal)
prob = np.prod(np.broadcast_arrays(*np.ix_(*weights)), axis=0)
def mean(f):
    return np.sum(prob*f)

a1,u1 = local(s)
a2,u2 = local(t)
targets = [-x*y*a1, -x*y*u1*a2, -x*y*u1*u2*v]
Y = sum(targets)
close(Y**2,1.)
alpha,h,j,k,r = .47,.19,.010,.000001,.84
phi = np.tanh(alpha*(x+y)+h*s+j*t+k*v+r*g)
H = phi.copy()
for coord in [x,y,s,t,v,g]:
    H -= coord*mean(coord*phi)/mean(coord*coord)
close([mean(H*coord) for coord in [x,y,s,t,v,g]], 0.)
T = np.array([mean(H*q) for q in targets])
def integrand(z):
    density = np.sin(alpha*z)**2*np.exp(-r*r*z*z/2)/np.sinh(np.pi*z/2)
    return density*np.array([
        B(h*z)*np.cos(j*z)**8*np.cos(k*z),
        P(h*z)*B(j*z)*np.cos(k*z),
        P(h*z)*P(j*z)*np.sin(k*z)])
T_integral = [quad(lambda z: integrand(z)[l],0,20,epsabs=1e-16,
                   epsrel=2e-13)[0] for l in range(3)]
close(T,T_integral,2e-12)
assert np.min(T)>0
print("Stage correlations agree between direct expectation and the sine integral.")
print("Stage correlations:", np.array2string(T,precision=8))

# These are illustrative weights, not claimed to be trained weights.
a=.04
F = a*H
for m in [1,2,3]:
    for mask in combinations([1,2,3],m):
        dF = F.copy()
        for l in mask:
            axis=l+1
            dF=np.expand_dims(np.tensordot(weights[axis],dF,
                                            axes=(0,axis)),axis)
        change=2*a*sum(T[min(mask)-1:])-mean((F-dF)**2)
        close(change,mean((dF-Y)**2)-mean((F-Y)**2),2e-14)
        assert change>0
        print("Averaging stages", mask, "increases MSE by %.6g"%change)
print("All spot checks passed.")
