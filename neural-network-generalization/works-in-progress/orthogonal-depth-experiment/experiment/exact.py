"""A posteriori integer certificates for the original binary64 weights on disk.
Run from this directory after sweep.py. Assertions are part of verification.
"""
from sweep import *
from fractions import Fraction as F
from math import isqrt
if not __debug__:raise ValueError("Assertions must be enabled")
DYN=2**27
I64=2**63-1
N=64
def mx(A):
    return max(abs(int(A.min())),abs(int(A.max())))
def checked(A,B):
    assert A.dtype==B.dtype==np.int64 and A.shape[-1]==B.shape[0]
    assert A.shape[-1]*mx(A)*mx(B) <= I64
    return A@B
def rounded(A):
    """Check exact identity of the rounded value modulo +-1/2 by binary scaling."""
    # IEEE-754 binary64 multiplication by 2**27 is exact for |A|<4.
    assert A.dtype==np.float64 and np.isfinite(A).all() and np.all(np.abs(A)<4)
    T=A*DYN
    R=np.rint(T).astype(np.int64)
    # T and R are within factor 2 unless R==0. Subtraction is exact by Sterbenz.
    assert np.all(np.abs(T-R)<=0.5)
    return R

def spectral_num(Q):
    """Integer J with ||W|| <= J/DYN, where |DYN*W_ij - Q_ij| <= 1/2."""
    assert Q.shape==(N,N) and Q.dtype==np.int64
    G=checked(Q,Q.T)
    # Float64 proposes only an integer and a square matrix.
    s=int(np.ceil(np.sqrt(np.linalg.eigvalsh(G)[-1])))+2
    assert s>0 and s*s+mx(G)<I64
    M=s*s*np.eye(N,dtype='int64')-G
    L=np.rint(np.linalg.cholesky(M)).astype(np.int64)
    Y=checked(L,L.T)
    assert mx(M)+mx(Y)<I64
    R=M-Y
    assert mx(R)*N<I64
    delta=int(np.max(np.sum(np.abs(R),axis=1)))
    # G=s^2 I - L L^T - R; R is symmetric.  ||Q||² ≤ s²+delta.
    return isqrt(s*s+delta)+1+(N+1)//2

def make_table():
    """Integer table j/DYE -> tanh(j/DYE) rounded down, with <=2/DYN error."""
    DYE=2**12
    # e^(2/DYE) lower/upper Taylor through order 6 and a geometric tail.
    unit=F(2,DYE)
    terms=[F(1)]
    for j in range(1,8):terms.append(terms[-1]*unit/j)
    lo=sum(terms[:7]);up=lo+terms[7]/(1-unit/8)
    U=2**64
    L=lo*U; H=up*U
    l=L.numerator//L.denominator
    h=-(-H.numerator//H.denominator)
    a=b=U; values=[]
    for _ in range(12*DYE+1):
        z=DYN*(a-U)//(a+U)
        assert z>=0 and (b-U)*DYN<=(z+2)*(b+U)
        values.append(z)
        a=a*l//U; b=-(-b*h//U)
    # Saturate x>=12 to the final knot.
    T=np.array(values,dtype=np.int64)
    assert DYN-2<=int(T[-1])<=DYN and mx(T)<=DYN
    assert int(np.min(np.diff(T)))>=0 and mx(np.diff(T))<=DYN//DYE+2
    return DYE,T
DYE,TABLE=make_table()

def tanhq(X):
    """X denominator DYN². Returns tanh reference denominator DYN."""
    assert X.dtype==np.int64 and mx(X)<=I64
    steps=DYN**2//DYE
    u=np.minimum(np.abs(X),12*DYN**2)
    j=np.minimum(u//steps,12*DYE-1)
    r=u-j*steps
    assert (DYN//DYE+2)*steps+steps//2<=I64
    base=TABLE[j]; upper=TABLE[j+1]
    v=base+((upper-base)*r+steps//2)//steps
    assert mx(v)<=DYN
    # Node error 2/DYN; interpolation error <= 1/(8 DYE²) by |tanh''|<=1;
    # rounding <=1/(2 DYN). Their sum is <=4/DYN.
    assert F(2,DYN)+F(1,8*DYE**2)+F(1,2*DYN)<=F(4,DYN)
    return np.sign(X)*v

def reference_logits(wt,X):
    assert X.dtype==np.float64 and X.shape[1]==64 and np.all(np.abs(X)<=1.)
    a,mats,v=wt;pixels=8*X
    assert np.array_equal(pixels,np.rint(pixels)) and a.shape==(65,N)
    raw=np.column_stack((pixels,np.full(len(X),8))).astype(np.int64)
    x=checked(raw,rounded(a))
    assert DYN%8==0 and mx(x)*(DYN//8)<=I64
    x=tanhq(x*(DYN//8))
    for mat in mats:x=tanhq(checked(x,rounded(mat)))
    return checked(x,rounded(v))

def sqrt_floor(q,units):
    assert q>=0
    return F(isqrt(q.numerator*units**2//q.denominator),units)
def certify(wt,X=None,Y=None):
    a,mats,v=wt
    assert v.shape==(N,)
    H=len(mats)+1
    norms=[spectral_num(rounded(m)) for m in mats]
    gain2=s=F(1)
    for j in reversed(norms):
        gain2*=F(j,DYN)**2
        s+=gain2
    Ev=N*sum(F(float(x))**2 for x in v)
    L2=1+Ev*s
    c2=(1+H*Ev)/(256*L2)
    res=dict(c_cert=float(sqrt_floor(c2,10**40)),at_primary=c2>=F(3,100*H)**2,at_fixed=c2>=F(1,1000)**2,operator_numerators=norms)
    # Squared gain for iid shifts, including final scalar output noise.
    noise2=1+Ev*(s-gain2)
    s2=1/(256*noise2)
    res.update(sigma_cert=float(sqrt_floor(s2,10**40)),at_noise=s2>=F(15,10000*H)**2)
    # The integer reference network corresponds to an allowed disturbance
    # on the unmodified floating-point network. Every entry error is <=
    # (65/2 + 4)/DYN <= 37/DYN, readout <=32/DYN.
    if X is not None:
        q=reference_logits(wt,X)
        eps2=L2*(H+1)*F(37,DYN)**2
        eps=sqrt_floor(eps2,10**9)+F(1,10**9)
        assert eps**2>=eps2
        assert np.all((Y==1)|(Y==-1))
        signed=q*Y.astype(np.int64)
        lower=F(int(signed.min()),DYN**2)-eps
        res.update(min_train_lower=float(lower),train_cert=lower>F(1,2),abs_error_upper=float(eps))
        # RMS a at every hidden preactivation and scalar output jitter <= a.
        # Gain <= 1 + sqrt(E_v) * sum_j g_j. Use a strict lower bound.
        cur=s1=F(1)
        for j in reversed(norms):
            cur*=F(j,DYN)
            s1+=cur
        pre_L=1+(sqrt_floor(Ev,10**9)+F(1,10**9))*s1
        a_limit=(lower-F(1,2))/pre_L
        res.update(a_limit_lower=float(a_limit),
              at_preact=a_limit*sqrt_floor(F(H**3),10**9)>F(5,1000))
    return res
def check_one(k):
    seed,h,orth=k
    wt=load_model(k)
    X,Y,V,T=data(seed)
    # Spectral product allows useful clean-score estimates for orthogonal
    # initialization and the shallower Gaussian networks.
    train_check=orth or h<=16
    res=certify(wt,X if train_check else None,Y if train_check else None)
    return dict(model=model_name(k),hash=model_id(wt),**res)
def run(deep=False):
    if deep:
        from deep import DEEP_KEYS
        keys=DEEP_KEYS
        prefix='results/deep-'
    else:
        keys=KEYS
        prefix='results/'
    with ProcessPoolExecutor(max_workers=2) as pool:out=list(pool.map(check_one,keys))
    stats=json.load(open(prefix+'train.json'))
    assert all(r['hash']==t['hash'] for r,t in zip(out,stats,strict=True))
    pathlib.Path(prefix+'certified.json').write_text(json.dumps(out,indent=2)+'\n')
    for H in sorted(set(k[1] for k in keys)):
        for orth in [True,False]:
            a=[r for r,k in zip(out,keys) if k[1:]==(H,orth)]
            if not a:continue
            print(H,orth,sum(r['at_noise'] for r in a),np.quantile([H*r['sigma_cert'] for r in a],[0,.5,1]),sum(r.get('train_cert',False) for r in a),sum(r['at_primary'] for r in a),sum(r['at_fixed'] for r in a),np.quantile([H*r['c_cert'] for r in a],[0,.5,1]),flush=True)
if __name__=='__main__':run()
