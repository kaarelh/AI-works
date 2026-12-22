"""Train a fixed-width tanh network using plain minibatch SGD with momentum."""
import os
for k in ('OPENBLAS_NUM_THREADS','OMP_NUM_THREADS','MKL_NUM_THREADS'):os.environ[k]='1'
import numpy as np
import time, pathlib, json

def data(seed=0):
    from sklearn.datasets import load_digits
    X,Y=load_digits(return_X_y=True)
    X=X/8.-1.0
    Y=1.-2.*(Y%2)
    idx=np.random.default_rng(9100+seed).permutation(len(Y))
    return X[idx[:1400]],Y[idx[:1400]],X[idx[1400:]],Y[idx[1400:]]

def forward(weights,X):
    a,mats,v=weights
    Z=np.tanh(X@a[:-1]+a[-1])
    for M in mats:Z=np.tanh(Z@M)
    return Z@v

def init(d,h,n,seed,orth):
    rng=np.random.default_rng(7200+seed)
    a=rng.normal(size=(d+1,n))/np.sqrt(d)
    v=rng.normal(size=n)/n
    W=rng.normal(size=(h-1,n,n))
    if orth:
        Q,R=np.linalg.qr(W)
        Q=Q*np.sign(np.diagonal(R,axis1=1,axis2=2))[:,None,:]
        W=Q
    else:W=W/np.sqrt(n)
    return a,W,v

def spectral(W):
    a,mats,v=W
    n=v.size;H=len(mats)+1
    norm=np.linalg.svd(mats,compute_uv=False)[:,0]
    gains=np.append(norm,1.)[::-1].cumprod()
    Ev=n*v@v
    # conjugate Euclidean gain on hidden post-activation perturbations
    cmax=(1./16)*np.sqrt((1.+H*Ev)/(1.+Ev*(gains@gains)))
    return dict(cmax=float(cmax),normmax=float(norm.max()),sumlog=float(np.log(norm).sum()),Ev=float(Ev))

def train(seed,h,n,orth,lr,epochs=200,bs=100,mom=.9,stop=.60,shuffle_labels=False):
    X,Y,V,T=data(seed)
    if shuffle_labels:Y=np.random.default_rng(77000+seed).permutation(Y)
    X=np.column_stack((X,np.ones(len(X))))
    a,W,v=init(X.shape[1]-1,h,n,seed,orth)
    ai,Wi,vi=a.copy(),W.copy(),v.copy()
    rng=np.random.default_rng(2410+seed)
    acc_v=np.zeros_like(v)
    acc_W=np.zeros_like(W)
    acc_a=np.zeros_like(a)
    history=[];start=time.monotonic()
    for e in range(1,epochs+1):
        for idx in rng.permutation(len(X)).reshape(-1,bs):
            x=X[idx]; y=Y[idx]
            z=np.tanh(x@a);acts=[z]
            for m in W:
                z=np.tanh(z@m)
                acts.append(z)
            out=z@v
            d=-y*np.maximum(1.-y*out,0.)/bs
            gv=z.T@d
            ds=d[:,None]*v
            acc_v=mom*acc_v-lr*gv
            v+=acc_v
            for j in reversed(range(h-1)):
                ds*=1.-acts[j+1]**2
                acc_W[j]*=mom
                acc_W[j]-=lr*(acts[j].T@ds)
                ds=ds@W[j].T
                W[j]+=acc_W[j]
            ds*=1.-acts[0]**2
            acc_a=mom*acc_a-lr*(x.T@ds)
            a+=acc_a
        if e%5==0 or e==epochs:
            wt=(a,W,v)
            scores=forward(wt,X[:,:-1])*Y
            stats=dict(epoch=e,min_train=float(scores.min()),train_err=float((scores<=0).mean()),train_loss=float((np.maximum(1-scores,0)**2).mean())/2)
            history.append(stats)
            if stats['min_train']>=stop or not np.all(np.isfinite(scores)):break
    stats=dict(history[-1], test_err=float((forward(wt,V)*T<=0).mean()), ms=time.monotonic()-start,
               **spectral(wt), deltaM=float(np.sqrt(np.sum((W-Wi)**2))), deltaA=float(np.linalg.norm(a-ai)))
    return wt,stats,history

if __name__=='__main__':
    import sys
    seed=int(sys.argv[1]);h=int(sys.argv[2]);n=int(sys.argv[3]);orth=int(sys.argv[4]);lr=float(sys.argv[5])
    print(seed,h,n,orth,lr,train(seed,h,n,orth,lr)[1],flush=True)
