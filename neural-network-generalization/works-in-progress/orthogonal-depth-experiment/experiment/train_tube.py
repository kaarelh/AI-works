"""Exact training-margin verification using successive ellipsoids.
Designed for the retained Gaussian depth-64 checkpoint."""
from exact import *
P=2**17  # Rounded matrices and activation derivatives.
U=2**12  # Covariance denominator.
Q=2**100 # Squared radii.
I=np.eye(N,dtype=np.int64)

def check_prod(A,B):
    assert A.dtype==B.dtype==np.int64 and A.shape[-1]==B.shape[-2]==N
    assert mx(A)*mx(B)*N<I64
    return A@B

def inflate(A):
    # Round from P^2 U to U and add 32/U I for PSD dominance.
    assert A.dtype==np.int64 and mx(A)+P**2<I64
    return (A+P**2//2)//(P**2)+(N//2)*I

def sqr_frob(A):
    assert mx(A)**2*N*N<I64
    return np.sum(A*A,axis=(1,2))

def ceil_frac(t):
    return -(-t.numerator//t.denominator)

G=2**24
def frob_root(q):
    """Upper bound on sqrt(op norm), via fourth root of Frobenius square."""
    return F(isqrt(isqrt(int(q)*G**4//U**2))+1,G)

def sqrt_above(x):
    return sqrt_floor(x,G)+F(1,G)

def fourth_bound(cov):
    # In row convention: cov/U dominates the pushed-forward ellipsoid.
    z=cov.astype(object)
    w=z.diagonal()
    num=int(w@((z*z)@w))
    return F(isqrt(isqrt(num*G**4//U**4))+1,G)

def batch(wt,inputs,y,a,*,total=False,refine=False):
    A,W,v=wt
    m=len(inputs)
    assert np.all(np.abs(inputs)<=1.) and np.array_equal(8*inputs,np.rint(8*inputs))
    assert np.all((y==1)|(y==-1))
    raw=np.column_stack((8*inputs,np.full(m,8))).astype(np.int64)
    t=checked(raw,rounded(A))
    assert DYN%8==0 and mx(t)*(DYN//8)<I64
    h=tanhq(t*(DYN//8))
    S=np.broadcast_to(U*I,(m,N,N))
    eps=F(37,DYN)
    shift=8*(eps if total else a+eps)
    q=[F(ceil_frac(Q*shift**2),Q)]*m
    sw=F(32,P)
    lin=sw+3*(2*eps+F(1,2*P))
    for B in W:
        V=rounded(B)
        assert spectral_num(V)<=3*DYN
        h=tanhq(checked(h,V))
        # Rounded hidden activation derivatives at the reference trajectory.
        unit=DYN**2//P
        d=(DYN**2-h*h+unit//2)//unit
        assert np.all((d>=0)&(d<=P))
        # In the paper, R is the rounded W and Omega dominates R^T S R.
        R=np.rint(B*P).astype(np.int64)
        assert np.all(np.abs(R-B*P)<=.5)
        Omega=inflate(check_prod(check_prod(R.T,S),R))
        mdiag=Omega.diagonal(axis1=1,axis2=2).max(axis=1)
        ceilings=zip(sqr_frob(S),sqr_frob(Omega),mdiag,strict=True)
        for i,(fs,fo,md) in enumerate(ceilings):
            if q[i]>=1:continue
            qi=(8*a+sqrt_above(q[i]))**2 if total else q[i]
            s=frob_root(fs)
            o=frob_root(fo)
            l=sqrt_above(F(int(md),U))
            residual=shift+lin*s*sqrt_above(qi)+F(1,2)*(o+sw*s)*(l+sw*s)*qi
            if refine:
                nonlinear=min(o*l,fourth_bound(Omega[i]))+(2*l+sw*s)*sw*s
                residual=shift+lin*s*sqrt_above(qi)+F(77,200)*nonlinear*qi
            q[i]+=F(ceil_frac(Q*residual**2),Q)
        assert mx(Omega)*P*P<I64
        S=inflate(Omega*d[:,:,None]*d[:,None,:])+U*I
    score=checked(h,rounded(v))*y.astype(np.int64)
    read=sqrt_above(sum(F(float(x))**2 for x in v))
    lower=[]
    for value,qs,fs in zip(score,q,sqr_frob(S),strict=True):
        if qs>=1:lower.append(F(-1000));continue
        if total:qs=(8*a+sqrt_above(qs))**2
        lower.append(F(int(value),DYN**2)-F(32,DYN)-a-read*frob_root(fs)*sqrt_above(qs))
    return lower

def run(a=F(2,1000*512),bs=128,save=True,*,total=False):
    k=(1,64,False)
    wt=load_model(k)
    if total:
        ev=N*sum(F(float(z))**2 for z in wt[2])
        c=F(1,1000)
        a=sqrt_floor(c**2/(1+64*ev),10**13)+F(1,10**13)
        assert (1+64*ev)*a**2>=c**2
        print("Postactivation total budget", float(a))
    X,Y,_,_=data(1)
    vals=[]
    for j in range(0,len(X),bs):
        lo=batch(wt,X[j:j+bs],Y[j:j+bs],a,total=total)
        if total:
            for i,x in enumerate(lo):
                if x<=F(1,2):
                    idx=j+i
                    lo[i]=batch(wt,X[idx:idx+1],Y[idx:idx+1],a,total=True,refine=True)[0]
                    print("Refined",idx,float(lo[i]),flush=True)
        vals+=lo
        print(j,len(lo),float(min(lo)),sum(l<=F(1,2) for l in lo),flush=True)
    print("Certified training margin lower bound",float(min(vals)),flush=True)
    assert min(vals)>F(1,2)
    r=dict(model=model_name(k),hash=model_id(wt),a=float(a),lower_numerators=[int(t*10**9) for t in vals],denominator=10**9)
    if not save:return r
    pathlib.Path('results/train-total.json' if total else 'results/train-tube.json').write_text(json.dumps(r,indent=2)+'\n')
if __name__=='__main__':
    run()
    run(total=True)
