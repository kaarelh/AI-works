"""Leading Fourier gradient and two-layer residual iteration, on small cubes."""
from itertools import product, combinations
from math import factorial
import numpy as np

rng = np.random.default_rng(937)
for k, derivative in [(1,1),(3,-2),(5,16)]:
    d = max(5,k)
    x = np.array(list(product((-1.,1.), repeat=d)))
    f = x[:, :k].prod(1)
    g = rng.normal(size=(13,d))
    q = sum(np.prod(g[:,[j for j in range(k) if j != i]],axis=1)[:,None]*
            x[None,:,i] for i in range(k))
    a = g@x.T
    for r in range(1,k,2):
        assert np.max(abs(((a**r)*f).mean(1))) < 1e-10
    grad = (a**(k-1)*f)@x/len(x)/factorial(k-1)
    assert np.allclose(grad@x.T,q,atol=1e-12)
    # Compare actual tanh label pairing to its leading term at finite scale.
    t = 0.005
    actual = ((1-np.tanh(t*a)**2)*f)@x/len(x)
    pred = t**(k-1)*derivative*grad
    assert np.linalg.norm(actual-pred) < 0.02*np.linalg.norm(pred)
    print('first degree', k, 'projected tensor and leading gradient agree')
    S = np.sign(q).T
    K = S @ S.T / (len(g)*len(x))
    b = rng.normal(size=len(g))
    residual = S@b/len(g)-f
    for t in range(23):
        b -= 0.25*S.T@(S@b/len(g)-f)/len(x)
        residual -= 0.25*K@residual
        assert np.max(abs(residual-(S@b/len(g)-f))) < 1e-12
print('residual kernel powers agree with all readout steps')
