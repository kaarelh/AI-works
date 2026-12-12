"""A7 reproduction: mode E with a fixed length cap L, f longer than L.
(1) cost table 2^L*T*n; (2) exhaustive mode-E pool on X={0,1}^8, Y={0,1},
language = base rule (5 bits) + unary count + 8 bits/exception; L=24 => <=2 exceptions.
f = x0 with E exceptions; E=5 -> |f|=51>L ; E=2 -> |f|=27... check.  Runs CPP exactly as specified."""
import numpy as np, itertools, math
rng=np.random.default_rng(0)
T,n,GPUYR=1e4,1e3,3e22
print("(1) cost 2^L*T*n, T=1e4,n=1e3, 1 GPU-yr=3e22 ops")
for L in (40,50,60,70,80,100,150):
    ops=2**L*T*n; print(f"  L={L:3d}: {ops:.1e} ops = {ops/GPUYR:.1e} GPU-yr")

# (2) enumerated pool
k=8; NX=2**k; X=np.arange(NX); bits=((X[:,None]>>np.arange(k))&1).astype(np.int8)
bases=[np.zeros(NX,np.int8),np.ones(NX,np.int8)]+[bits[:,i] for i in range(k)]+[1-bits[:,i] for i in range(k)]
B=len(bases); bbits=math.ceil(math.log2(B))   # 18 rules -> 5 bits
def plen(e): return bbits+(e+1)+k*e            # unary count e+1 bits, 8 bits per exception
def build(L):
    preds=[];lens=[]
    emax=0
    while plen(emax+1)<=L: emax+=1
    for e in range(emax+1):
        for b in range(B):
            for exc in itertools.combinations(range(NX),e):
                v=bases[b].copy()
                for x in exc: v[x]^=1
                preds.append(v); lens.append(plen(e))
    return np.array(preds,dtype=np.int8),np.array(lens),emax
def run(L,E,eps=0.5,rounds=3000,seed=0):
    rng=np.random.default_rng(seed)
    P,lens,emax=build(L); w=2.0**(-lens.astype(float))
    f=bases[2].copy(); excf=rng.choice(NX,E,replace=False); f[excf]^=1   # base rule x0 + E exceptions
    flen=plen(E)
    alive=np.ones(len(P),bool); fa=0;abst_true=0;acc_true=0;ext=None;errs=0
    for t in range(1,rounds+1):
        x=rng.integers(NX); y=f[x]
        if not alive.any():
            if ext is None: ext=t
            abst_true+=1; continue
        W=w[alive].sum(); m1=w[alive & (P[:,x]==1)].sum()/W
        m={1:m1,0:1-m1}
        # claims: {y=0} and {y=1} both proposed each round
        acc=[c for c in (0,1) if m[c]>=1-eps]
        err=False
        if (1-y) in acc: fa+=1; err=True
        if y in acc: acc_true+=1
        else: abst_true+=1; err=True
        errs+=err
        alive &= (P[:,x]==y)
    print(f"  L={L} (|pool|={len(P)}, emax={emax}), |f|={flen} ({'>' if flen>L else '<='}L), eps={eps}: "
          f"false accepts={fa}, true accepted={acc_true}, true abstained={abst_true}, error rounds={errs}, "
          f"extinction round={ext}; bounds: p*-free L/log2(1/(1-eps))={L/math.log2(1/(1-eps)):.0f}, "
          f"P3 |p*|/..={flen/math.log2(1/(1-eps)):.0f} (only if |f|<=L)")
print("(2) mode-E toy, X={0,1}^8, rounds=3000, queries iid uniform")
for E in (0,1,2,3,5,8):
    run(24,E)
print("  eps=0.25:")
for E in (5,): run(24,E,eps=0.25)
print("  other seeds, E=5:")
for s in (1,2,3): run(24,5,seed=s)
