"""Numeric sanity of Theorems 1 and 7 and of 'dice you choose'."""
import numpy as np
from scipy.stats import binom
for e,n in ((.01,10**4),(.001,10**6),(.02,10**4),(.05,100)):
    k=np.arange(n+1); p=.5; q=min(.5*np.exp(e),1-.5*np.exp(-e)); tv=.5*np.abs(binom.pmf(k,n,p)-binom.pmf(k,n,q)).sum(); print("Thm1 eps",e,"n",n,"TV %.4f bound %.4f ratio %.3f"%(tv,e/2*n**.5,tv/(e/2*n**.5)))
# Thm 7: two Bernoulli laws at h2 just above 4 kappa; best test from N hidden-dice tokens
lam=dl=.1
for n in (10**3,10**4,10**5):
    kap=np.log(1/(1-lam))/n
    for base in (.5,.01):
        f=lambda q: 1-np.sqrt(base*q)-np.sqrt((1-base)*(1-q)); lo,hi=base,1-1e-12
        for _ in range(200):
            m=(lo+hi)/2; lo,hi=(m,hi) if f(m)<4*kap else (lo,m)
        q=hi; tv=lambda N: .5*np.abs(binom.pmf(np.arange(N+1),N,base)-binom.pmf(np.arange(N+1),N,q)).sum(); a,b=1,20*n
        while a<b: 
            m=(a+b)//2; a,b=(a,m) if tv(m)>=1-2*dl else (m+1,b)
        print("Thm7 n",n,"base",base,"q",round(q,5),"| bound",round((1-2*dl)**2*n/(8*np.log(1/(1-lam))),1),"| questions really needed to reach TV 0.8:",a,"= %.2f n"%(a/n))
# dice you choose: questions to get log p to within eps, for a rare token
def read(C,dig_abs):
    lo,hi,q=0.,1.,0
    while hi-lo>dig_abs: m=(lo+hi)/2; q+=1; lo,hi=(m,hi) if C>m else (lo,m)
    return q
for p in (.3,1e-3,1e-9): print("dice: token chance",p,"questions per running sum for 3 digits of its log-probability",read(.2+p,p*1e-3/2),"; for 3 decimals of the sum only",read(.2+p,1e-3))
