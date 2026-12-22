"""Discrete search for sensitive inputs beyond the random interpolation probes."""
from attack import *
def rate(wt,X):
    A,W,v=wt
    Y=np.tanh(X@A[:-1]+A[-1]);states=[Y]
    for U in W:
        Y=np.tanh(Y@U);states.append(Y)
    z=Y@v
    d=np.broadcast_to(v,Y.shape)
    gain=1+N*np.sum(d*d,axis=1)
    for j in reversed(range(len(W))):
        d=(d*(1-states[j+1]**2))@W[j].T
        gain+=N*np.sum(d*d,axis=1)
    return z,np.sqrt(gain)
def search(k,generations=64):
    rng=np.random.default_rng(93122+k[0])
    wt=load_model(k)
    p=np.load('stress/'+model_name(k)+'.npz')['X'][-64:-32]/8.
    Y=p
    for t in range(generations):
        sel=Y[rng.integers(0,len(Y),size=256)]
        num=rng.choice([1,2,4,8,16],len(sel))
        mutate=rng.random(sel.shape)<num[:,None]/64
        direction=rng.choice([-1,1],size=sel.shape)/8.
        stack=np.vstack((Y,np.clip(sel+mutate*direction,-1.,1.)))
        Y=np.unique(stack,axis=0)
        z,gain=rate(wt,Y)
        mask=np.abs(z)<.245
        Y=Y[mask][np.argsort(-gain[mask])[:24]]
    j,x,eta,out=candidate(wt,Y)
    rec=verify(wt,x,eta,out)
    print(model_name(k),rec['c_upper'],rec['at_fixed_fail'],flush=True)
    return dict(model=model_name(k),hash=model_id(wt),**rec)
if __name__=='__main__':
    with ProcessPoolExecutor(max_workers=2) as pool:
        vals=list(pool.map(search,[k for k in KEYS if k[1]==64]))
    pathlib.Path('results/optimized.json').write_text(json.dumps(vals,indent=2)+'\n')
