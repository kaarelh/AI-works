"""Exact computations for small votes, noise profiles and conditional scores."""
import itertools
import math
import numpy as np


def cube(d):
    return np.array(list(itertools.product([-1,1],repeat=d)))


def levels(f):
    """All sums of Fourier terms, multiplied by the number of inputs."""
    n=len(f)
    d=n.bit_length()-1
    def hadamard(g):
        g=g.copy()
        for i in range(d):
            u=g.reshape((-1,2,2**i))
            lo,hi=u[:,0].copy(),u[:,1].copy()
            u[:,0]=lo+hi
            u[:,1]=lo-hi
        return g
    F=hadamard(f)
    wt=np.array([j.bit_count() for j in range(n)])
    return np.array([hadamard(F*(wt==i)) for i in range(d+1)]).T

# Check tie coefficient recurrence including signs.
for k in range(2,14,2):
    x=cube(k)
    M=(x.sum(1)==0)
    a=math.comb(k,k//2)
    for r in range(1,k//2+1):
        a=-a*(2*r-1)//(k-2*r+1)
        assert M @ x[:,:2*r].prod(1)==a
print('All even tie coefficients for k=2,4,...,12 OK')

# Switches are homogeneous, every configuration permits a flip.
a=cube(4)
gate=(a[:,0]*a[:,1]+a[:,1]*a[:,2]+a[:,2]*a[:,3]-a[:,3]*a[:,0])//2
Z=gate[np.arange(16**4)[:,None]//(16**np.arange(4))%16]
T=(Z.sum(1)==0).astype(int)
F=levels(T)
assert np.all(F[:,[j for j in range(17) if j not in (0,4,8)]]==0)
assert np.array_equal(F[:,4],-math.comb(4,2)*2**12*(Z.sum(1)**2-4)//6)
for c in np.unique(F[:,4]):
    assert len(np.unique(Z[F[:,4]==c].prod(1)))==1
print('65,536 switch inputs: degrees 0,4,8 only, degree 4 separates absolute sums')

# Joint selector on nonhomogeneous odd gates. Decode selected tie and both products.
a=cube(3)
maj=np.sign(a.sum(1)).astype(int)
vote=maj[np.arange(8**4)[:,None]//(8**np.arange(4))%8]
S=vote.reshape(len(vote),2,2).sum(2)
P=vote.prod(1)
A=np.r_[S[:,0]==0,S[:,1]==0].astype(int)
polys=levels(A)
for v in np.unique(polys,axis=0):
    mask=(polys==v).all(1)
    assert np.ptp(np.tile(P,2)[mask])==0 and np.ptp(A[mask])==0
print('8,192 majority inputs with selector: tie profiles recover both tie and product')

# Two groups, k=2 signed raw votes. Test each conditional split and Fourier tail.
x=cube(10)
z=x.reshape(len(x),2,5)
s=z[:,:,:4].reshape(-1,2,2,2).sum(3)
selected=(z[:,:,4]==1).astype(int)
s1=np.take_along_axis(s,selected[:,:,None],axis=2)[:,:,0]
s2=s.sum(2)-s1
A=(s1==0).astype(int)
Q=(1-A)*z[:,:,:4].prod(2)
Y=A[:,0]+Q[:,0]*(A[:,1]+Q[:,1])
parts=np.zeros(len(x),dtype=int)
for i,partial in enumerate([A[:,0],A[:,0]+Q[:,0]*A[:,1]]):
    profile=[]
    for part in np.unique(parts):
        mask=(parts==part)
        assert np.max(abs(levels(mask*(Y-partial))[:,:2]))==0
        profile.append(levels(mask*(1+partial)))
    new=np.unique(np.column_stack([parts]+profile),axis=0,return_inverse=True)[1].ravel()
    expected=np.unique(np.c_[parts,abs(s1[:,i]),abs(s2[:,i])],axis=0,return_inverse=True)[1].ravel()
    count=len(np.unique(new))
    assert count==len(np.unique(expected))==len(np.unique(np.c_[expected,new],axis=0))
    print(f'Round {i+1}: all 1,024 inputs split into precisely the {count} expected parts')
    parts=new
