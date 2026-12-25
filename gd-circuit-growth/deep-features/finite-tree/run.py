"""Experiments on ternary trees of signed parities and majorities."""
import os
os.environ['OPENBLAS_NUM_THREADS'] = '1'
os.environ['OMP_NUM_THREADS'] = '1'
from train import Block
from itertools import product
import numpy as np
from time import time


def cube(q=3):
    return np.array(list(product((-1.,1.),repeat=q)))


def label_tree(indices, rules):
    outputs = [rules[np.arange(len(rules)), indices]]
    while outputs[-1].shape[1] > 1:
        outputs.append(np.sign(outputs[-1].reshape(len(indices),-1,3).sum(axis=-1)))
    return outputs


def init_tree(seed, widths, gain, kind):
    gates = 3**(len(widths)-1)
    rng = np.random.default_rng(np.random.SeedSequence([seed,1]))
    signs = np.random.default_rng(np.random.SeedSequence([seed,2])).choice(
            [-1.,1.],size=(gates,1))
    X = cube()
    options = np.array([X.prod(axis=-1), np.sign(X.sum(axis=-1)), X[:,0]])
    rules = options[np.arange(gates)%3 if kind=="mixed" else np.zeros(gates,int)] * signs
    blocks = [Block(rng, (gates,widths[0]), 1.,gain)]
    blocks.extend(Block(rng, (w,),gain,1.) for w in widths[1:])
    return blocks, rules


def forward(blocks, idx, reset=()):
    features = blocks[0].forward(np.broadcast_to(cube(),(idx.shape[1],8,3)),0 in reset)
    hs = [features[np.arange(idx.shape[1]),idx]]
    for i, block in enumerate(blocks[1:],1):
        hs.append(block.forward(hs[-1].reshape(-1,3),i in reset).reshape(len(idx),-1))
    return hs


def evaluate(blocks, idx, labs, reset=()):
    pred = forward(blocks,idx,reset)
    loss = np.mean((pred[-1]-labs[-1])**2)
    errors = []
    for h, y in zip(pred[:-1],labs[:-1]):
        errors.append(np.minimum((np.sign(h)!=y).mean(axis=0),
                                 (np.sign(h)!=-y).mean(axis=0)).mean())
    return [loss,*errors, np.mean(np.sign(pred[-1])!=labs[-1])]


def gradient(blocks, X, flat, y):
    features = blocks[0].forward(X)
    h = features.ravel()[flat]
    for layer in blocks[1:]:
        h = layer.forward(h.reshape(-1,3))
    diff = h-y
    v = diff/len(y)
    for layer in blocks[:0:-1]:
        v = layer.backward(v.ravel())
    v0 = np.bincount(flat,v.ravel(),minlength=features.size)
    blocks[0].backward(v0.reshape(features.shape))
    return np.mean(diff**2)


def interval_checks(blocks, rules):
    # Every bottom pattern. Higher layers receive intervals by child truth.
    data = blocks[0].forward(np.broadcast_to(cube(),(len(rules),8,3)))
    lo = np.stack([np.where(rules==sign, data, np.inf).min(axis=1)
                   for sign in (-1,1)],axis=1)
    hi = np.stack([np.where(rules==sign, data,-np.inf).max(axis=1)
                   for sign in (-1,1)],axis=1)
    def align(lo,hi):
        return np.maximum(np.minimum(lo[:,1],-hi[:,0]),np.minimum(lo[:,0],-hi[:,1]))
    margins = [min(align(lo,hi))]
    states = (cube()>0).astype(int)
    out = (states.sum(1)>=2)
    for layer in blocks[1:]:
        rows = np.arange(len(lo)).reshape(-1,1,3)
        l,u = lo[rows,states],hi[rows,states]
        wp,wn = np.maximum(layer.W,0).T,np.minimum(layer.W,0).T
        lower = np.tanh(layer.g*(l@wp+u@wn))
        upper = np.tanh(layer.g*(l@wn+u@wp))
        ap,an = np.maximum(layer.a[:,0],0),np.minimum(layer.a[:,0],0)
        l = np.tanh(layer.b*(lower@ap+upper@an))
        u = np.tanh(layer.b*(lower@an+upper@ap))
        lo = np.stack([l[:,out==s].min(axis=1) for s in (0,1)],axis=1)
        hi = np.stack([u[:,out==s].max(axis=1) for s in (0,1)],axis=1)
        margins.append(min(align(lo,hi)))
    margins[-1]=min(lo[0,1],-hi[0,0])
    return margins


def run(seed=1,n=512,widths=(256,32,8),gain=.6,scale=12,kind="parity",
        frozen=(),steps=4096,test_n=8192,verbose=False,keep=False):
    blocks, rules = init_tree(seed,widths,gain,kind)
    eta=scale/widths[0]
    train=np.random.default_rng(np.random.SeedSequence([seed,3])).integers(
          8,size=(n,len(rules)))
    test=np.random.default_rng(np.random.SeedSequence([seed,4])).integers(
          8,size=(test_n,len(rules)))
    y = label_tree(train,rules)[-1].ravel()
    y_test = label_tree(test,rules)
    X = np.broadcast_to(cube(),(len(rules),8,3))
    flat = (train+8*np.arange(len(rules))).ravel()
    path = []
    start = time()
    for j in range(steps+1):
        if not j or not (j & (j-1)) or j==steps:
            val=evaluate(blocks,test,y_test)
            train_err = np.mean((forward(blocks,train)[-1].ravel()-y)**2)
            path.append([j,train_err,*val])
            if verbose:
                print("%5d "%j+" ".join(f"{x:7.4f}" for x in path[-1][1:]),
                      f"elapsed {time()-start:.2f}",flush=True)
        if j==steps:
            break
        gradient(blocks,X,flat,y)
        for i,layer in enumerate(blocks):
            if i not in frozen:
                layer.update(eta)
    reset=[evaluate(blocks,test,y_test,(i,))[-1] for i in range(len(blocks))]
    margins=interval_checks(blocks,rules)
    if verbose:
        print("Reset",reset,"margins",margins)
    if keep:
        return blocks,rules
    return dict(path=np.array(path).tolist(),reset=np.array(reset).tolist(),
                margins=np.array(margins).tolist())


if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument('--seed',type=int,default=1)
    parser.add_argument('--bits',type=int,default=27)
    parser.add_argument('--scale',type=float,default=12)
    parser.add_argument('--gain',type=float,default=.6)
    parser.add_argument('--n',type=int,default=512)
    parser.add_argument('--steps',type=int,default=4096)
    args=parser.parse_args()
    run(args.seed,args.n,widths=(256,32,8) if args.bits==27 else (256,32,16,8),
        scale=args.scale,gain=args.gain,steps=args.steps,verbose=True)
