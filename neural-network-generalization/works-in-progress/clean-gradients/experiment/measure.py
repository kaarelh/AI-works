"""Clean transfer gains of the archived digit classifiers. CPU float64."""
import sys, pathlib, json
root = pathlib.Path(__file__).resolve().parents[2] / 'orthogonal-depth-experiment' / 'experiment'
sys.path.insert(0,str(root))
from fit import np, data
from sweep import model_id

def measure(path):
    wt=np.load(path)
    a,W,v=(wt[k] for k in ['a','W','v'])
    N=len(v)
    x,y,_,_=data(1)
    h=np.tanh(x@a[:-1]+a[-1])
    # Row convention. S holds the sum of transpose(P) P for all arrivals.
    I=np.eye(N)
    S=np.zeros((len(x),N,N))
    maxima=np.zeros(len(x))
    for w in W:
        D=1-h*h
        S=w.T@(I + D[:,:,None]*S*D[:,None,:])@w
        # Frobenius upper bound on max eigenvalue.
        maxima=np.maximum(maxima,np.einsum("ijk,ijk->i",S,S)**.25)
        h=np.tanh(h@w)
    norms=np.linalg.svd(W,compute_uv=False)[:,0]
    return dict(name=path.stem,sha=model_id((a,W,v)),sample_size=len(x),
        margin_min=(y*(h@v)).min(),width=N,depth=len(W)+1,
        readout=np.sqrt(N)*np.linalg.norm(v),spectral_product=norms.prod(),
        bound_quantiles=np.quantile(maxima,[0,.5,.9,1]).tolist())

if __name__=='__main__':
    print(json.dumps([measure(path) for path in sorted((root/'models').glob('*.npz'))],indent=2))
