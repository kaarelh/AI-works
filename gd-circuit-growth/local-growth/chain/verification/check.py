"""One-step moments for the signed decision list."""
from fractions import Fraction as F
from itertools import product

for q in (5,7,10):
    p=F(2*(q+1),2**q)
    states=0
    s=[0]*7
    for b,c,*x in product((-1,1),repeat=2+q):
        z=sum(x)
        E=abs(z)>=q-2
        t=1 if z>0 else -1
        a=(1 if b+c+t>0 else -1) if E else 0
        u=0 if E else -b*c
        vals=(a*b,a*c,a*x[0],u,u*b*c,a*u,a*a+u*u)
        s=[i+j for i,j in zip(s,vals)]
        states+=1
    coeff=[F(i,states) for i in s]
    assert coeff==[p/2,p/2,F(q-1,2**q),0,p-1,0,1]
    print(f"q={q} stop={p} core={coeff[0]} auxiliary={coeff[2]} continuation pair={coeff[4]}")
