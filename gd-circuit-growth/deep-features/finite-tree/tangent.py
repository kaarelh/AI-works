"""Initial linearization and matched parameter-freezing controls, 27-bit task."""
from run import cube, init_tree, label_tree, gradient, forward, evaluate
from pathlib import Path
import argparse
import numpy as np
import json


def jacobian(blocks, indices):
    out = forward(blocks, indices)
    n,sites = indices.shape
    v = np.ones_like(out[-1])
    parts=[]
    for j in range(len(blocks)-1,0,-1):
        layer=blocks[j]
        inputs=out[j-1].reshape(n,-1,3)
        h=layer.h.reshape(n,inputs.shape[1],-1)
        r=(layer.b*v*(1-out[j]**2))[:,:,None]
        t=layer.g*r*(1-h**2)*layer.a[:,0]
        parts += [(h*r).sum(axis=1),
                  (t.swapaxes(1,2)@inputs).reshape(n,-1)]
        v=(t@layer.W).reshape(n,-1)
    layer=blocks[0]
    local=layer.b*(1-layer.y**2)[...,None]
    t=local*layer.g*(1-layer.h**2)*layer.a.swapaxes(1,2)
    raw=np.concatenate([layer.h*local,
             (t[...,None]*layer.X[:,:,None,:]).reshape(sites,8,-1)],axis=-1)
    # Antipodal patterns have opposite gradient rows. Replace the four
    # representative rows at each gate by columns of R from QR on the transpose.
    R=np.linalg.qr(raw[:,:4].swapaxes(1,2),mode='r')
    small=R.swapaxes(1,2)
    folded=np.concatenate([small,-small[:,::-1]],axis=1)
    assert np.max(np.abs(raw@raw.swapaxes(1,2)-folded@folded.swapaxes(1,2)))<1.e-9
    parts.append((v[:,:,None]*folded[np.arange(sites),indices]).reshape(n,-1))
    return out[-1].ravel(),np.concatenate(parts,axis=1)


def data(seed, widths=(256,32,8), n=512,test_n=8192):
    blocks,rules=init_tree(seed,widths,.6,"parity")
    def draw(n,exp):
        idx=np.random.default_rng(np.random.SeedSequence([seed,exp])).integers(
           8,size=(n,len(rules)))
        return idx,label_tree(idx,rules)
    train,labels=draw(n,3)
    test,ytest=draw(test_n,4)
    return blocks,train,labels[-1].ravel(),test,ytest


def linear(seed):
    blocks,train,y,test,ytest=data(seed)
    ytest=ytest[-1].ravel()
    f,j=jacobian(blocks,train)
    ftest,jtest=jacobian(blocks,test)
    eta=12/256
    u,s,v=np.linalg.svd(j,full_matrices=False)
    targets=u.T@(y-f)
    def score(change):
        pred=ftest+jtest@(v.T@(targets*change))
        return [np.mean((pred-ytest)**2).item(),np.mean(np.sign(pred)!=ytest).item()]
    grid=[score(s/(s*s+len(train)*10.**p)) for p in range(-13,2)]
    step=1-eta*s*s/len(train)
    assert step.min()>-1
    gain=np.divide(-np.expm1(4096*np.log1p(-eta*s*s/len(train))),s,
                   out=np.zeros_like(s),where=s>0) if step.min()>0 else (1-step**4096)/s
    return dict(gd=score(gain),grid=grid)


def partial(seed, which):
    blocks,train,y,test,ytest=data(seed)
    X=np.broadcast_to(cube(),(train.shape[1],8,3))
    flat=(train+8*np.arange(train.shape[1])).ravel()
    for j in range(4096):
        gradient(blocks,X,flat,y)
        for b in blocks:
            if which=='W':
                b.W -= (12/256)*b.dW
            elif which=='a':
                b.a -= (12/256)*b.da
            else:
                raise ValueError()
    return np.array(evaluate(blocks,test,ytest)).tolist()


if __name__ == "__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument('--out',default='tangent.jsonl')
    args=parser.parse_args()
    with Path(args.out).open('w') as fp:
        for seed in range(100,120):
            rec=dict(seed=seed,linear=linear(seed),onlyW=partial(seed,'W'),
                     onlya=partial(seed,'a'))
            print(json.dumps(rec,separators=(',',':')),file=fp,flush=True)
