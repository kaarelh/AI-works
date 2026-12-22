"""Independent double-precision simulations on the full data and selected probes."""
from summary import *
from scipy.special import betaincinv

def case(k,beta,reps,simseed,dest=None):
    w=load_model(k)
    A,W,v=w
    n=len(v)
    R=np.random.default_rng(simseed)
    X,Y,V,T=data(k[0])
    r=np.load('results/probes.npz')
    j=KEYS.index(k)
    assert str(r['hash'][j])==model_id(w)
    probes=r['X'][j,-64:].astype(float)/8.
    u=np.vstack([X,V,probes])
    z=forward(w,u)
    base=np.tanh(u@A[:-1]+A[-1])
    sigma=beta/k[1]
    m=len(u)
    cnt=np.zeros((2,3,m),dtype=int)
    q=32
    std=(sigma*np.sqrt(n)/np.linalg.norm(W,axis=(1,2)))[:,None,None]
    shifts=(R.standard_normal((len(W),reps,n))*std)@W
    out=R.standard_normal((reps,1))*sigma
    for first in range(0,reps,q):
        sim=np.broadcast_to(base,(min(q,reps-first),m,n)).copy()
        for j,mat in enumerate(W):
            sim=(sim.reshape(-1,n)@mat).reshape(-1,m,n)
            sim+=shifts[j,first:first+q,None]
            np.tanh(sim,out=sim)
        raw=(sim.reshape(-1,n)@v).reshape(-1,m)
        for j,vals in enumerate([raw,raw+out[first:first+q]]):
            cnt[j,0]+=(vals>.375).sum(axis=0)
            cnt[j,1]+=(vals<-.375).sum(axis=0)
            cnt[j,2]+=(np.abs(np.clip(vals,-.5,.5)-np.clip(z,-.5,.5))<=1/16).sum(axis=0)
    f,_=failures(z,cnt,reps)
    print(model_name(k),beta,reps,simseed,'max failures with jitter',*(int(max(g)) for g in np.split(f[1],[1400,1797,1829])),flush=True)
    if dest:
        np.savez_compressed(dest,counts=cnt,z=z,X=(8*u).astype('i1'),reps=reps,model=model_name(k),hash=model_id(w),beta=beta,seed=simseed)
    return cnt,z,reps

def report(cnt,z,reps):
    # Simultaneous two-sided 99% intervals on every signed probability, with and without jitter.
    alpha=.01/(2*2*2*len(z))
    f,_=failures(z,cnt,reps)
    for noisy in range(2):
        for l,g in zip(['train','held','zero','edge'],np.split(f[noisy],[1400,1797,1829])):
            r=int(g.max())
            print('jitter',noisy,l,r,reps,r/reps,betaincinv(r,reps-r+1,alpha) if r>0 else 0.,betaincinv(r+1,reps-r,1-alpha) if r<reps else 1.)

if __name__=='__main__':
    import sys
    if len(sys.argv)>1:
        for seed in range(4):case((seed,8,False),.18,512,86100+seed)
    else:
        report(*case((1,8,False),.18,8192,91601,dest='results/confirm.npz'))
