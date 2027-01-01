"""Check the second-order clock by integrating the uncorrected one-row dynamics."""
import numpy as np
from scipy.integrate import solve_ivp

b=0.8
e=np.r_[np.ones(3),0,0]/np.sqrt(3)
h=np.r_[0,0,0,1,1]/np.sqrt(2)
lam=1/(3*np.sqrt(3))
B=np.zeros((5,5))
B[:3,:3]=np.ones((3,3))-np.eye(3)
B[3,4]=B[4,3]=b
C=2*B@np.linalg.inv(3*np.eye(5)-B)
theory=h@C@h
assert abs(theory-2*b/(3-b))<1e-13
clock=1/(12*lam**2)

# Integrate in log(s/s0), normalizing the starting longitudinal coordinate to 1.
def flow(t,y):
    a,u,v,p,q=y[:-1]
    Q=a*(u*v+b*p*q)
    grad=np.array([u*v+b*p*q,a*v,a*u,b*a*q,b*a*p])
    speed=Q*(grad@e)
    return np.r_[np.exp(t)*Q*grad/speed,np.exp(t)/speed]

for s in (20,40,80,160):
    sol=solve_ivp(flow,(0,10),np.r_[e+h/s,0.],rtol=2e-13,atol=1e-14,method="DOP853")
    assert sol.success
    effect=s*s*((clock/sol.y[-1,-1])**.5-1)
    print(f"s={s}: shift={effect:.7f}, prediction={theory:.7f}")
assert abs(effect-theory)<1e-4
a=np.array([b,-b])
odds=np.prod(1-2*a/(3-a))**(-.5)
assert abs(odds-np.sqrt((1-b*b/9)/(1-b*b)))<1e-12
print(f"Group odds at b=0.8: {odds:.7f}")
