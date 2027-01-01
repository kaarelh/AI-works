"""Descend in normalized coordinates, merging all final depths at each layer."""
from flint import arb as R, arb_mat as M, ctx
ctx.prec=150
def box(lo,hi):
    lo,hi=R(str(lo)),R(str(hi))
    return lo.union(hi)
st={}
for i,s in enumerate(open('forward.txt'),2):
    st[i]=[R(v)+R(0,'1e-21') for v in s.split()]
delta={}
terms={}
for i,s in enumerate(open('moments.txt'),2):
    vs=s.split()
    a=[box(u,v)+R(0,'1e-20') for u,v in zip(vs[::2],vs[1::2])]
    assert len(a)==25 and all(abs(x)<10 for x in a)
    delta[i]=a[0]
    terms[i]=a[1:]
q,t,r,b,c,m=st[17]
d=delta[17]
print('tail',d.sqrt(),b/d.sqrt(),((1+r+q-2*c-d)/d).sqrt(),((t-q)/d).sqrt())
assert d.sqrt()<R('.0025') and b/d.sqrt()<R('.2')
assert ((1+r+q-2*c-d)/d).sqrt()<R('.35') and ((t-q)/d).sqrt()<R('.35')
assert t>R('1.4638') and t<R('1.4639')
def sym(z):
    a,b,c,d,e,f=z
    return M([[a,b,c],[b,d,e],[c,e,f]])
def update(p,i):
    rho,U,L,E,K=p
    z=terms[i]
    d,d0=delta[i],delta[i-1]
    b,b0=st[i][3],st[i-1][3]
    # m converts to raw means. n converts the output back to normalized means.
    mat=M(3,3,z[1:10])
    v=M([[rho],[U],[L]])
    m=M([[1,0,0],[0,b,0],[0,-b,b]])
    n=M([[1,0,0],[0,1/b0,0],[0,1/b0,1/b0]])
    a=(n*mat*m)*v
    er=M([z[1:4]])
    f=m.transpose()*(sym(z[10:16])-er.transpose()*er)*m
    g=m.transpose()*sym(z[16:22])*m
    A,B=z[22:]
    y=((v.transpose()*f*v)[0,0]+d*(A*E+B*K))/d0
    w=((v.transpose()*g*v)[0,0]+d*(A*K+B*E))/d0
    return [a[j,0] for j in range(3)]+[y,w]
rows={l:[] for l in range(2,17)}
for H in range(3,19):
    if H<=17:
        p=[R(i) for i in [1,0,0,0,0]]
    else:
        p=[box(.98,1.02),box(.39,.9),box(-.28,-.11),box(0,.7),box(.18,1.1)]
    for i in range(min(H,17),2,-1):
        p=update(p,i)
        rows[i-1].append(p)
def hull(ps):
    t=ps[0]
    for p in ps[1:]:
        t=[a.union(b) for a,b in zip(t,p)]
    return t
def fmt(z):
    a,b=z.lower().str(25,radius=False),z.upper().str(25,radius=False)
    assert z>R(a)-R('1e-20') and z<R(b)+R('1e-20')
    return a+' '+b
print("rho, U, Lambda, E, K at every nonfinal layer")
with open('states.txt','w') as o:
    for i,row in rows.items():
        z=hull(row)
        print(i,*['[%.4f,%.4f]'%(float(x.lower()),float(x.upper())) for x in z])
        print(*map(fmt,[delta[i]]+z),file=o)
