"""Check the Boolean hierarchy, the lift kernel and the simultaneous updates."""
import itertools
import numpy as np
rng=np.random.default_rng(9207)
k=3
blocks=3
x=np.array(list(itertools.product([-1,1],repeat=blocks*k)))
w=x.reshape(len(x),blocks,k)
s=w.sum(2)
f=np.ones(len(x),dtype=int)
for j in reversed(range(blocks)):
    f=np.where(abs(s[:,j])==1,s[:,j],w[:,j].prod(1)*f)
parts=np.zeros(len(x),dtype=int)
for j in range(blocks+1):
    true=np.unique(s[:,:j],axis=0,return_inverse=True)[1].ravel()
    assert len(np.unique(np.stack([parts,true],axis=1),axis=0))==len(np.unique(true))==len(np.unique(parts))
    avg=np.bincount(parts,weights=f)/np.bincount(parts)
    risk=np.mean((f-avg[parts])**2)
    assert risk==(0. if j==blocks else .25**j)
    print(f'Round {j}: {len(avg)} parts, risk {risk:.6f}')
    scores=x@np.array([x[parts==i].T@f[parts==i] for i in range(len(avg))]).T
    parts=np.unique(np.c_[parts,scores],axis=0,return_inverse=True)[1].ravel()

# Check the conditional projection of every balanced switch and the kernel identity.
a=np.array(list(itertools.product([-1,1],repeat=4)))
Z=(a[:,0]*a[:,1]+a[:,1]*a[:,2]+a[:,2]*a[:,3]-a[:,3]*a[:,0])//2
assert abs(Z).min()==1 and abs(Z).max()==1 and Z.sum()==0
d=8
X=np.array(list(itertools.product([-1,1],repeat=d)))
v=np.tile(Z,16)
u=np.repeat(Z,16)
features=np.array([X[:,i]*X[:,j] for i,j in itertools.combinations(range(d),2)]).T
K=(1+2*(X@X.T/d)**2)/3
assert np.allclose(K,(1+2/d)/3+2*(d-1)/(3*d)*(features@features.T)/features.shape[1])
for z in [v,u,v*u]:
    proj=features@(features.T@z)/len(z)
    assert np.allclose(proj,0 if z is not v and z is not u else z)
print('All 256 inputs of a pair of switches: projection and square kernel OK')

sizes=[9,19,31]
M=sizes[-1]
mats=[rng.normal(size=(m,1+(sizes[j-1] if j else 0)+(0 if j==2 else 9))) for j,m in enumerate(sizes)]
a=rng.normal(size=M)
def forward():
    hs=[]
    for j,A in enumerate(mats):
        terms=[np.ones((len(x),1))]
        if j: terms.append(hs[-1]/np.sqrt(sizes[j-1]))
        if j<2: terms.append(x/3)
        y=np.column_stack(terms)@A.T
        hs.append(np.maximum(y,y/2))
    res=f-hs[-1]@a/M
    return hs,res,.5*np.mean(res**2)
hs,e,_=forward()
g=e[:,None]*a
for j in reversed(range(3)):
    k=g*np.where(hs[j]<0,.5,1.)
    terms=[np.ones((len(x),1))]
    if j: terms.append(hs[j-1]/np.sqrt(sizes[j-1]))
    if j<2: terms.append(x/3)
    update=k.T@np.column_stack(terms)/len(x)
    A=mats[j]
    v=rng.normal(size=A.shape)
    old=A.copy()
    A[:]=old+v*1.e-7
    plus=forward()[2]
    A[:]=old-v*1.e-7
    minus=forward()[2]
    A[:]=old
    assert abs(np.sqrt(M*sizes[j])*(minus-plus)/2.e-7-np.sum(update*v))<2.e-6
    if j: g=k@A[:,1:1+sizes[j-1]]/np.sqrt(sizes[j])
print('Feature update agrees with all three directional derivatives at unequal widths.')
