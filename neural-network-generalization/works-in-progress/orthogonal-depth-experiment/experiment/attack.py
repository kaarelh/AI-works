"""Finite counterexample to an overly large simultaneous disturbance radius."""
from exact import *

def candidate(wt,probes):
    A,W,v=wt
    h=len(W)+1
    n=len(v)
    Z=np.tanh(probes@A[:-1]+A[-1]);states=[Z]
    for U in W:
        Z=np.tanh(Z@U);states.append(Z)
    z=Z@v
    assert np.max(np.abs(z))<.25
    g=[np.broadcast_to(v,Z.shape).copy()]
    for j in reversed(range(h-1)):
        g.append((g[-1]*(1.-states[j+1]**2))@W[j].T)
    g=np.array(g[::-1])
    dual2=1+n*(g*g).sum(axis=(0,2))
    Ev=n*(v@v)
    j=np.argmax(dual2)
    # Choose a finite disturbance along the clean gradient. Verify separately.
    for factor in [1.02,1.1,1.25,1.5,2.]:
        eta_out=factor*(1/16)/dual2[j]
        eta=n*eta_out*g[:,j,:]
        x=probes[j]
        Y=np.tanh(x@A[:-1]+A[-1])+eta[0]
        for m,shift in zip(W,eta[1:]):
            Y=np.tanh(Y@m)+shift
        raw=Y@v+eta_out
        if np.abs(np.clip(raw,-.5,.5)-z[j])>1/16+1.e-6:
            return j,x,eta,eta_out
    raise ValueError("No finite violation at tested scales.")

def brief(k):
    wt=load_model(k)
    X=np.load('stress/'+model_name(k)+'.npz')['X'][-64:-32]/8
    j,x,eta,out=candidate(wt,X)
    v=wt[-1]
    c=np.sqrt((1+k[1]*N*v@v)*((eta*eta).sum()/N+out*out))
    return c
# All matrix entries and witnesses are dyadic. Use Python integers only.
P=2**200
P4=P**4
T=150
def units(x):
    def convert(q):
        a,b=float(q).as_integer_ratio()
        assert P%b==0
        return a*(P//b)
    return np.frompyfunc(convert,1,1)(x)

def tanh_num(x):
    """Integer reference, denominator P, within 2/P of tanh(x/P²)."""
    assert isinstance(x,int) and abs(x)<=2**10*P*P
    # |tanh(u)-u| <= |u|³/3.  Start at u=(x/P²)/2**150.
    # Rounding at denominator P² throughout, doubling map is 2-Lipschitz.
    # Error before final rounding < 2**(30-300) + 2*2**150/P² < 1/P.
    d=abs(x)>>T
    for _ in range(T):
        d=(2*P4*d)//(P4+d*d)
    return (d//P)*(1 if x>=0 else -1)

def evaluate(intwt,x,eta,scalar):
    A,W,v=intwt
    n=len(v)
    f=np.frompyfunc(tanh_num,1,1)
    H=f(x@A[:-1]+P*A[-1])+eta[0]
    for m,shift in zip(W,eta[1:],strict=True):
        H=f(H@m)+shift
    out=H@v+P*scalar
    assert isinstance(out,int)
    return F(out,P**2)

def verify(wt,x,eta,scalar):
    A,W,v=wt
    H=len(W)+1
    assert x.shape==(64,) and eta.shape==(H,N) and v.shape==(N,)
    assert np.max(np.abs(x))<=1 and np.array_equal(8*x,np.rint(8*x))
    iw=tuple(units(m) for m in wt)
    ix=units(x)
    ih=units(eta)
    iv=units(np.array(scalar))
    assert isinstance(iv,int)
    z=evaluate(iw,ix,0*ih,0)
    shifted=evaluate(iw,ix,ih,iv)
    scale=sum(int(q)**2 for q in iw[-1])
    Ev=F(N*scale,P**2)
    gain2=acc=F(1)
    for mat in reversed(W):
        gain2*=F(spectral_num(rounded(mat)),DYN)**2
        acc+=gain2
    eps2=(1+Ev*acc)*H*F(2,P)**2
    # Since clipping is one-Lipschitz, the true change exceeds 1/16
    # if the interval widths added to 1/16 still fit below our difference.
    clip=lambda t:max(-F(1,2),min(F(1,2),t))
    gap=abs(clip(shifted)-clip(z))-F(1,16)
    assert gap>0 and gap**2>4*eps2
    c2=(1+H*Ev)*F(sum(int(q)**2 for q in ih.flat)+N*iv**2,N*P**2)
    cub=sqrt_floor(c2,10**12)+F(1,10**12)
    assert cub**2>=c2
    return dict(c_upper=float(cub),at_fixed_fail=c2<=F(1,1000)**2,
                z_reference=float(z),perturbed_reference=float(shifted),index_input=(x*8).astype(int).tolist())
def run_one(k):
    wt=load_model(k)
    probes=np.load('stress/'+model_name(k)+'.npz')['X'][-64:-32]/8.
    j,x,eta,scalar=candidate(wt,probes)
    res=verify(wt,x,eta,scalar)
    print(model_name(k),j,res['c_upper'],res['at_fixed_fail'],flush=True)
    return dict(model=model_name(k),hash=model_id(wt),index=int(j),**res)
if __name__=='__main__':
    with ProcessPoolExecutor(max_workers=2) as pool:out=list(pool.map(run_one,KEYS))
    pathlib.Path('results/counterexamples.json').write_text(json.dumps(out,indent=2)+'\n')
