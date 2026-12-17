from itertools import product,combinations
import math
from random import Random
from collections import defaultdict
rng=Random(2307)
def trial():
 d=5; m=rng.randint(2,6)
 widths=[rng.randint(2,3) for _ in range(d)]
 weights=[[rng.randint(1,14) for _ in range(w)] for w in widths]
 P={x:math.prod(row[c]/sum(row) for row,c in zip(weights,x)) for x in product(*(range(w) for w in widths))}
 X=list(P); f={x:rng.randrange(m) for x in X}
 menu=[]
 for _ in range(rng.randrange(2,20)):
  x=rng.choice(X); S=rng.sample(range(d),rng.randint(0,4)); a=rng.randrange(m)
  C={y for y in X if all(y[j]==x[j] for j in S)}
  E={y for y in C if f[y]!=a}
  if E: menu.append((len(S),C,E,sum(P[y] for y in E)/sum(P[y] for y in C)))
 D={u for _,C,_,_ in menu for u in C}; F={u for _,_,E,_ in menu for u in E}
 rhs=sum(P[u] for u in D)+sum(P[u] for u in F)
 for t in [.003,.04,.1,.5,.75,.999,1]:
  lhs=sum(P[x]*max(t**k*h**(t-1) for k,C,E,h in menu if x in E) for x in F)
  assert lhs <=rhs+1e-10
for _ in range(2000): trial()
print('14,000 independent-law menu scores checked.')
for k,r,t,c in [(1,1000,.1416,9),(2,10000,.2117,10),(3,10000,.313,7),(3,100000,.2541,11),(5,10**6,.3509,10)]:
 tau=c/r;b=tau*(math.e*math.log(1/tau)/k)**k
 eta=(1-t)/(r+1-t)
 U=t**(-k)*eta**(1-t)*math.exp(r*math.log1p(-eta))
 V=U/(1-b)+math.exp(r*math.log1p(-tau))
 print(k,r,t,tau,b,U,V)
