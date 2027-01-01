"""Counterexamples to the proof of Prop 5 outside its conditions. (a) SwiGLU neuron without bias, RMSNorm, d=2; (b) LayerNorm/RMSNorm with eps: state inside the hull."""
import numpy as np
from scipy.optimize import minimize
from scipy.special import erf
silu=lambda z: z/(1+np.exp(-np.clip(z,-700,700))); gelu=lambda z: z*(1+erf(z/2**.5))/2
def best(f,dim,X,x0,tries=300,seed=0):
    r=np.random.default_rng(seed); b=0
    for _ in range(tries):
        w=r.normal(size=dim)*10**r.uniform(-1,2); o=minimize(lambda w: -np.log(abs(f(w,x0[None]))[0]+1e-300)+np.log(np.abs(f(w,X)).max()+1e-300),w,method="Nelder-Mead",options=dict(maxiter=600)); b=max(b,np.exp(min(-o.fun,600)))
    return b
th=np.arange(8)*np.pi/4; X=2**.5*np.c_[np.cos(th),np.sin(th)]; x0=2**.5*np.array([np.cos(.4),np.sin(.4)])
sw=lambda w,x: silu(x@w[:2])*(x@w[2:4]); ge=lambda w,x: gelu(x@w[:2]+w[2])
print("8 asked states on the circle, s0 between two of them. Largest |output at s0| / largest |output at asked states|: SwiGLU without bias %.3g ; GELU with bias %.3g"%(best(sw,4,X,x0,60),best(ge,3,X,x0,60)))
nrm=lambda x: x/np.sqrt((x**2).mean(1,keepdims=True)+1e-5); d8=np.c_[np.cos(th),np.sin(th)]; A=nrm(9e-3*d8); b0=nrm(3e-3*d8[:1])[0]; print("eps case: 8 asked states with radii %.3f, s0 on the ray of one of them with radius %.3f (1 = the sphere) | GELU with bias: best ratio %.3g"%(np.linalg.norm(A[0])/2**.5,np.linalg.norm(b0)/2**.5,best(ge,3,A,b0,60)))
