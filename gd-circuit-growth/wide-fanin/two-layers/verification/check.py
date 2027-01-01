"""Numerical checks of the matrix-flow identities and the asymptotic constants."""
import numpy as np
from scipy.integrate import quad, solve_ivp

rng = np.random.default_rng(62190)


def regression(q):
    c = quad(lambda x: (1 - np.tanh(np.sqrt(q) * x)**2)
             * np.exp(-x*x/2) / np.sqrt(2*np.pi), -10., 10.,
             epsabs=2e-13, epsrel=2e-13)[0]
    return c, 1 - c - q*c*c


c1, s1 = regression(1.)
c2, s2 = regression(1 - c1)
alpha = s1/c1**2
alpha_star = alpha + s2/(4*c1**2*c2**2)
assert s1 > 0 and s2 > 0

d, m = 5, 25
M = m/d
W = rng.normal(size=(m, d))/np.sqrt(d)
V = rng.normal(size=(m, m))/np.sqrt(m)
a = rng.normal(size=m)/np.sqrt(m)
u = rng.normal(size=d)
u *= .8/np.linalg.norm(u)
R1 = rng.normal(size=W.shape)/np.sqrt(m*d)
R2 = rng.normal(size=V.shape)/m
b = rng.normal(size=m)/np.sqrt(m)


def loss(W, V, a):
    v = c2*V.T@a
    r = c1*W.T@v-u
    return (r@r+s1*(v@v)+s2*(a@a))/2


def along(x):
    return loss(W+x*R1, V+x*R2, a+x*b)


def close(x, y, tol=2.e-10):
    assert np.allclose(x, y, rtol=tol, atol=tol)


v = c2*V.T@a
r = c1*W.T@v-u
w = c1*W@r+s1*v
y = c2*V@w+s2*a
dW = -c1*np.outer(v, r)
dV = -c2*np.outer(a, w)
da = -y
close(np.imag(along(1.e-20j))/1.e-20, -(np.sum(dW*R1)+np.sum(dV*R2)+da@b))
vp = c2*(V.T@b+R2.T@a)
rp = c1*(W.T@vp+R1.T@v)
hess = rp@rp+s1*(vp@vp)+s2*(b@b)+2*c1*vp@R1@r+2*c2*b@R2@w
dx = .01
close((-along(2*dx)+16*along(dx)-30*along(0.)+16*along(-dx)
       -along(-2*dx))/(12*dx**2), hess, 2.e-8)
close(dV@V.T+V@dV.T-np.outer(da, a)-np.outer(a, da), 2*s2*np.outer(a, a))
close(dV.T@V+V.T@dV-dW@W.T-W@dW.T, -2*s1*np.outer(v, v))
close(dW.T@W+W.T@dW, -2*np.outer(r, r)-np.outer(r, u)-np.outer(u, r))
close(a@da, -2*loss(W, V, a)-u@r)
print("Gradient, Hessian and four balance identities passed.")

B = W/np.sqrt(M)
A = np.sqrt(M)*a
p = np.sqrt(M)*v
R = M*r
q = np.sqrt(M)*w
Y = np.sqrt(M)*y
D = M*c1**2*B@B.T+s1*np.eye(m)
Ju = np.linalg.solve(B.T@B+alpha/M*np.eye(d), u)
p0 = B@Ju/c1
L = 2*M*loss(W, V, a)
E = L-alpha*u@Ju
close(q, D@(p-p0))
close(E, A@Y-p0@q)
close(E, (p-p0)@D@(p-p0)+s2*A@A)

K = s2*np.eye(m)+s1*c2**2*V@V.T
Z = c2**2*V.T@np.linalg.solve(K, V)
D = B.T@Z@B
Ju = np.linalg.solve(D+np.eye(d)/(M*c1**2), u)
As = c2/c1*np.linalg.solve(K, V@B@Ju)
ps = c2*V.T@As
Rs = M*(c1*B.T@ps-u)
close(ps, Z@B@Ju/c1)
close(Rs, -Ju/c1**2)
close(K@As+c1*c2*V@B@Rs, np.zeros(m))
close(2*M*loss(W, V, As/np.sqrt(M)), u@Ju/c1**2)
print("Excess loss and frozen-second-layer minimizer identities passed.")


# lambda = 4 sin^2(theta) removes the endpoint singularity.
nodes, weights = np.polynomial.legendre.leggauss(200)
theta = (nodes+1)*np.pi/4
weights = weights*np.cos(theta)**2
lam = 4*np.sin(theta)**2
z = c2**2*lam/(s2+c2**2*s1*lam)
close(np.sum(weights), 1.)
close(weights@lam, 1.)


def dstar(g):
    return weights@(z*np.exp(2*g*z))


print("Tanh, s=1. Leading coefficient of M times excess squared error")
print("mu           all        fixed W      fixed V       V lower bound")
for mu in (0.25, np.sqrt(2/np.pi), 1.):
    g = solve_ivp(lambda t, g: [mu**2/(c1*dstar(g[0]))**2],
                  (0., 1.), [0.], rtol=1.e-12, atol=1.e-14).y[0, -1]
    exact = mu**2/(c1**2*dstar(g))
    low = alpha_star*mu**2/np.sqrt(1+4*alpha_star*mu**2)
    full = alpha*mu**2/np.sqrt(1+4*alpha*mu**2)
    fixed = alpha*mu**2
    assert full < low < exact and full < fixed
    print(f"{mu:.7f}  {full:.8f}  {fixed:.8f}   {exact:.8f}    {low:.8f}")
