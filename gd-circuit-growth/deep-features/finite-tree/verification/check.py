"""Integer certificates, finite differences and Jacobian checks."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from run import init_tree,forward,cube,gradient,label_tree,np
from tangent import jacobian
from certify import verify


def finite(widths):
    blocks,rules=init_tree(743,widths,.6,"mixed")
    train=np.random.default_rng(671).integers(8,size=(11,len(rules)))
    test=np.random.default_rng(824).integers(8,size=(9,len(rules)))
    y=label_tree(train,rules)[-1].ravel()
    X=np.broadcast_to(cube(),(len(rules),8,3))
    flat=(train+8*np.arange(len(rules))).ravel()
    gradient(blocks,X,flat,y)
    # Gram check with probes on two different input sets.
    ft,J=jacobian(blocks,train)
    _,K=jacobian(blocks,test)
    both=np.concatenate([train,test])
    numeric=[]
    eps=1.e-5
    for block in blocks:
        for name in ('W','a'):
            p,g=getattr(block,name),getattr(block,'d'+name)
            for idx in np.ndindex(p.shape):
                value=p[idx]
                p[idx]=value+eps
                hi=forward(blocks,both)[-1].ravel()
                p[idx]=value-eps
                lo=forward(blocks,both)[-1].ravel()
                p[idx]=value
                col=(hi-lo)/(2*eps)
                numeric.append(col)
                assert abs(np.mean((ft-y)*col[:len(y)])-g[idx])<1e-8
    a,b=np.array(numeric).T[:len(y)],np.array(numeric).T[len(y):]
    assert np.max(abs(a@a.T-J@J.T))<1e-8
    assert np.max(abs(b@a.T-K@J.T))<1e-8
    print(f"{len(rules)*3} bits. {len(numeric)} coordinates and both Gram blocks within 1e-8.")


finite((3,4,3))
finite((3,4,5,3))
for d in (27,81):
    verify(d)
