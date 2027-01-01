"""Independent finite checks for the constrained and full matrix flows."""
import numpy as np
from numpy.linalg import norm, solve
from scipy.integrate import solve_ivp
from scipy.special import roots_hermitenorm

rng = np.random.default_rng(31824)
x, weights = roots_hermitenorm(256)
weights /= sum(weights)
q = C = 1.
alphas = []
for j in range(3):
    new = weights @ np.tanh(x*np.sqrt(q))**2
    c = 1-new
    C *= c
    alphas.append((new-c*c*q)/C**2)
    q = new
a1,a2,a3 = alphas
m,d = 6,3
def rand(*s):
    return rng.standard_normal(s)/np.sqrt(m)
def eq(a,b,tol=1.e-8):
    assert norm(a-b) <= tol*(1+norm(a)+norm(b)), (a,b)
P,V,U,A = rand(m,d),rand(m,m),rand(m,m),rand(m)
u = np.array([.6,0.,0.])
I = np.eye(m)
M = 13.
def key(V,U):
    return a3*I+U@(a2*I+a1*V@V.T)@U.T

def full(P,V,U,A):
    K = key(V,U)
    S = U@V@P
    q = M*(S.T@A-u)
    r2 = U.T@A
    r1 = V.T@r2
    Y1 = -P@q-a1*r1
    Y2 = V@Y1-a2*r2
    return (q@q/M+A@K@A)/2, (np.outer(r1,q),-np.outer(r2,Y1),
                                  -np.outer(A,Y2), K@A+S@q)

def profile(P,V,U):
    S = U@V@P
    W = solve(key(V,U),S)
    q = -solve(S.T@W+np.eye(d)/M,u)
    value,grad = full(P,V,U,-W@q)
    eq(value,-u@q/2)
    eq(grad[-1],np.zeros(m))
    return value, grad[:-1]

p = P[:,0]/norm(P[:,0])
def unit(V,U):
    h = U@V@p
    Z = solve(key(V,U),h)
    phi = 1/(h@Z)
    Z *= phi
    r2 = U.T@Z
    y1 = phi*p-a1*V.T@r2
    y2 = V@y1-a2*r2
    return phi/2, (-np.outer(r2,y1),-np.outer(Z,y2))

def derivatives(fn,args):
    value,grad = fn(*args)
    for i,mat in enumerate(args):
        for trial in range(8):
            direction = rand(*mat.shape)
            def disp(t):
                edit = list(args)
                edit[i] = mat+t*direction
                return fn(*edit)[0]
            step = 2.e-5
            eq((disp(step)-disp(-step))/(2*step),np.sum(direction*grad[i]),2.e-7)
derivatives(full,[P,V,U,A])
derivatives(profile,[P,V,U])
derivatives(unit,[V,U])
print("Directional derivatives of full, profiled and unit energies agree.")
print("tanh penalties", *(f"{a:.9f}" for a in alphas))

# Integrate in log(1+sigma) using only the normalized equations.
l0 = norm(V@p)**2
b0 = V@p/np.sqrt(l0)
D0 = V@(I-np.outer(p,p))
def unpack(state):
    lam,s = state[:2]
    b = state[2:2+m]
    D,U = state[2+m:].reshape(2,m,m)
    G = a2*I+a1*D@D.T
    z = solve(a3*I+U@G@U.T,U@b)
    J = 1/(z@U@b)
    z *= J
    w = U.T@z
    y = J*b-G@w
    return lam,s,b,D,U,w,y,z,J
def rhs(logtime,state):
    lam,s,b,D,U,w,y,z,J = unpack(state)
    return np.exp(logtime)*np.r_[2*J,lam,J/lam*(w-b),
                                (-a1*np.outer(w,w)@D).ravel(),np.outer(z,y).ravel()]
init = np.r_[l0,0.,b0,D0.ravel(),U.ravel()]
times = np.log1p(np.array([0.,1.e2,1.e3,1.e4,1.e5]))
result = solve_ivp(rhs,(0,times[-1]),init,t_eval=times,rtol=1.e-10,atol=1.e-12,
                   method='Radau')
assert result.success
print("Ratios to predicted late-time values, including the third term of the loss")
print("   sigma     lambda         nu       J-a2    third term")
for logtime,state in zip(times,result.y.T):
    lam,s,b,D,U,w,y,z,J = unpack(state)
    nu = norm(U@b)**2
    eq(norm(b),1.,1.e-6)
    eq(D@p,np.zeros(m),1.e-6)
    V = D+np.sqrt(lam)*np.outer(b,p)
    half,(dV,dU) = unit(V,U)
    eq(2*half,a1+J/lam,1.e-6)
    eq(-dU*lam,np.outer(z,y),1.e-6)
    eq(-dV@p*lam**1.5,J*w,1.e-6)
    deriv = rhs(logtime,state)*np.exp(-logtime)
    estimated = (unpack(state+1.e-5*deriv)[-1]-unpack(state-1.e-5*deriv)[-1])/2.e-5
    expected = -2*(a1**2*(w@w)*norm(D.T@w)**2+(z@z)*(y@y)+J**2/lam*norm(w-b)**2)
    eq(estimated,expected,1.e-6)
    if s>0:
        sig = np.expm1(logtime)
        ratios = [lam/(2*np.sqrt(a2*s)),nu/(2*np.sqrt(a3*sig)),
                  (J-a2)*2*np.sqrt(sig/a3),
                  (2*half-a1-np.sqrt(a2/s)/2)*12*a2**.25*s**.75/np.sqrt(a3)]
        print(f"{sig:8.0f}", *(f"{v:10.4f}" for v in ratios))
print("Normalized equations, clock derivatives and constrained values agree.")
