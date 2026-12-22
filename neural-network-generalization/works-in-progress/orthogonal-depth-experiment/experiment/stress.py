"""Stochastic internal noise diagnostics.
Paired random numbers across inputs and scales. Finite-grid diagnostics only.
"""
from sweep import *
BETA=np.array([.0015,.003,.01,.02,.03,.05,.1,.2,.3,.5,1.,3.])
REPS=128
D2=pathlib.Path('stress')
def make_points(k):
    seed,h,orth=k
    wt=load_model(k)
    X,Y,V,T=data(seed)
    z=forward(wt,X); q=forward(wt,V)
    # Select confident images deterministically in pseudorandom split order.
    train=X[np.abs(z)>.5][:64]; held=V[np.abs(q)>.5][:64]
    weak=V[np.argsort(np.abs(q))[:32]]
    assert train.shape==held.shape==(64,64)
    # Discrete boundary search. Each pixel rounds with a fresh random offset
    # per path, held fixed over 13 bisections. Endpoints have opposite scores.
    rng=np.random.default_rng(17000+seed)
    grid=[]
    for target in (0.,.51):
        count=96
        sign=rng.choice([-1,1],count)
        xa=X[rng.choice(np.flatnonzero(z>.60),count)]
        xb=X[rng.choice(np.flatnonzero(z<-.60),count)]
        start=(8*np.where(sign[:,None]>0,xb,xa))
        end=(8*np.where(sign[:,None]>0,xa,xb))
        tau_l=np.zeros(count)
        tau_h=np.ones(count)
        offsets=rng.random(start.shape)
        best=1e9*np.ones(count)
        pts=np.zeros_like(start)
        for _ in range(13):
            t=(tau_l+tau_h)/2
            pixels=np.floor(start+(end-start)*t[:,None]+offsets)/8
            w=forward(wt,pixels)*sign
            low=w<target
            tau_h=np.where(low,tau_h,t)
            tau_l=np.where(low,t,tau_l)
            improve=np.abs(w-target)<best
            if target>.5:
                improve&=w>.5
            pts=np.where(improve[:,None],pixels,pts)
            best=np.where(improve,np.abs(w-target),best)
        assert (best<1.e8).sum()>=32
        grid.append(pts[np.argsort(best)[:32]])
    groups=['train','held','weak','zero','edge']
    pts=np.vstack([train,held,weak]+grid)
    z=forward(wt,pts)
    assert np.all(np.abs(z[-32:])>.5)
    valid={(8*x).astype('i1').tobytes() for x in np.vstack((X,V))}
    assert not any((8*x).astype('i1').tobytes() in valid for x in pts[-64:])
    assert np.all(np.abs(pts)<=1) and np.array_equal(8*pts,np.rint(8*pts))
    return pts,z,groups,np.array([0,64,128,160,192,224])
def local(wt,X):
    """Gradient at the clean network, and directional noises matching next RMS."""
    a,W,v=wt
    n=v.size;h=len(W)+1
    Z=np.tanh(X@a[:-1]+a[-1]);acts=[Z]
    for mat in W:
        Z=np.tanh(Z@mat)
        acts.append(Z)
    G=np.broadcast_to(v,Z.shape).copy()
    var_iso=np.zeros(len(X))
    var_local=var_iso.copy();var_top=var_iso.copy()
    top=[];direct=[]
    for j in reversed(range(len(W))):
        G=G*(1.-acts[j+1]**2)
        tops=np.linalg.svd(W[j])[2][0]*n**.5
        top.append(tops)
        var_top+=(G@tops)**2
        # Move the current hidden state along its clean gradient; scale so
        # the next preactivation shift has RMS one. Use fresh independent
        # scalar normals and keep the direction fixed under perturbations.
        d=G@W[j].T
        delta=d@W[j]
        delta/=np.sqrt(np.mean(delta**2,axis=1,keepdims=True))
        direct.append(delta)
        var_local+=np.sum(G*delta,axis=1)**2
        var_iso+=np.sum(d*d,axis=1)*n/np.sum(W[j]**2)
        G=d
    return acts[0],np.array(direct[::-1]),np.array(top[::-1]),np.sqrt(np.array([var_iso,var_local,var_top]))
def noise(k,modes=('iid','local','top'),reps=REPS,grid=BETA,out=D2):
    t0=time.monotonic()
    seed,h,orth=k
    X,z,groups,ptr=make_points(k)
    wt=load_model(k);a,W,v=wt
    init,dirs,top,gains=local(wt,X)
    n=v.size;b=len(X)
    nrng=np.random.default_rng(19000+100*seed+h)
    iid=nrng.standard_normal((len(W),reps,n))
    iid=(iid@W)*(n**.5/np.linalg.norm(W,axis=(1,2)))[:,None,None]
    scalars=nrng.standard_normal((len(W),reps))
    outj=nrng.standard_normal((reps,1))
    ci=np.zeros((len(modes),len(grid),2,3,b),dtype='uint16')
    W=W.astype('f4');v=v.astype('f4');init=init.astype('f4')
    base=np.clip(z,-.5,.5)
    for i,mode in enumerate(modes):
        for j,scale in enumerate(grid):
            sigma=scale/h
            shift_iid=(sigma*iid).astype('f4')
            shift_local=(sigma*dirs).astype('f4')
            shift_top=(sigma*top).astype('f4')
            scalar=scalars.astype('f4')
            sim=np.broadcast_to(init,(reps,b,n)).copy()
            for l,mat in enumerate(W):
                sim=(sim.reshape(-1,n)@mat).reshape(reps,b,n)
                if mode=='iid':
                    sim+=shift_iid[l,:,None]
                elif mode=='local':
                    sim+=scalar[l,:,None,None]*shift_local[l,None]
                elif mode=='top':
                    sim+=scalar[l,:,None,None]*shift_top[l,None,None]
                else:raise ValueError(mode)
                np.tanh(sim,out=sim)
            raw=(sim.reshape(-1,n)@v).reshape(reps,b)
            for q,r in enumerate([raw,raw+sigma*outj]):
                ci[i,j,q,0]=(r>.375).sum(axis=0)
                ci[i,j,q,1]=(r<-.375).sum(axis=0)
                ci[i,j,q,2]=(np.abs(np.clip(r,-.5,.5)-base) <= 1./16).sum(axis=0)
    fn=model_name(k)
    out.mkdir(exist_ok=True)
    np.savez_compressed(out/(fn+'.npz'),model=fn,hash=model_id(wt),X=(X*8).astype('i1'),z=z,groups=groups,ptr=ptr,gains=gains,reps=reps,grid=grid,modes=modes,counts=ci)
    print(fn,round(time.monotonic()-t0,2),flush=True)
if __name__=='__main__':
    with ProcessPoolExecutor(max_workers=2) as pool:list(pool.map(noise,KEYS))
