"""
Statistical-soundness checks for CPP P2 (draft cpp_draft.md).
Language: X={0,1}^d, programs = (base bit, <=2 exception cells); a cell = prefix of length k.
Code length |p| = 1 (base) + 2 (#cells) + sum_cells (4 + k).   Kraft weight 2^-|p|.
Mode E pool = every program in the language (consistent ones are Alive).
Check A: P2 formula vs actual D-rate of false ACCEPT at eps=1/2, f = "0 except 1 on one cell of mass ~1/n".
Check B: iterated bounded-density shift (rho=2 every round) -- P2's premise fails, formula fails.
Check C: CPP is not one-shot truth-complete (Thm 3(b) class) -- world f1 = patch(f,R,v).
"""
import numpy as np, itertools, math
d = 10; N = 2**d
X = np.array([[ (i>>(d-1-j))&1 for j in range(d)] for i in range(N)], dtype=np.int8)

def cells(kmax):
    out=[]
    for k in range(1,kmax+1):
        for bits in itertools.product([0,1],repeat=k):
            mask = np.all(X[:,:k]==np.array(bits,dtype=np.int8),axis=1)
            out.append((k,mask))
    return out
C1 = cells(d)          # single cells, any prefix length
C2 = cells(6)          # pairs restricted to k<=6 to keep enumeration small
progs=[]  # (length, output vector)
for b in (0,1):
    progs.append((3, np.full(N,b,dtype=np.int8)))
    for k,m in C1:
        out=np.full(N,b,dtype=np.int8); out[m]=1-b; progs.append((3+4+k,out))
    for (k1,m1),(k2,m2) in itertools.combinations(C2,2):
        out=np.full(N,b,dtype=np.int8); out[m1]=1-b; out[m2]=1-b; progs.append((3+8+k1+k2,out))
L = np.array([p[0] for p in progs]); OUT=np.stack([p[1] for p in progs]); W=2.0**(-L)
print("programs:",len(progs),"Kraft sum:",W.sum().round(4))

def run(f, idx, eps=0.5, delta=0.1, Qmask=None):
    """idx: indices of past queries. returns (false-accept rate under Q (default D), P2 bound)."""
    alive = np.all(OUT[:,idx]==f[idx][None,:],axis=1)
    Wt = W[alive].sum()
    wrong = ((OUT[alive]!=f[None,:]).astype(float)*W[alive][:,None]).sum(0)/Wt
    bad = wrong>=1-eps
    n=len(idx)
    bound = (math.log(1/Wt)+math.log(2*math.sqrt(n)/delta))/((1-eps)*n)
    Q = np.ones(N)/N if Qmask is None else Qmask/Qmask.sum()
    return (Q*bad).sum(), bound, Wt

rng=np.random.default_rng(0)
# ---------- Check A: tightness vs formula, f = 0 except 1 on a cell of length 7 (mass 1/128 ~ 1/n)
n=100; delta=0.1
rates=[];bounds=[];viol=0; uns=0
cell7=[m for k,m in C1 if k==7]
for s in range(300):
    m=cell7[rng.integers(len(cell7))]; f=np.zeros(N,dtype=np.int8); f[m]=1
    idx=rng.integers(N,size=n)
    r,b,Wt=run(f,idx,delta=delta)
    rates.append(r);bounds.append(b); viol+= r>b; uns += (not f[idx].any())
print(f"[A] n={n} eps=.5 delta={delta}: mean rate {np.mean(rates):.4f}, max rate {np.max(rates):.4f}, "
      f"mean bound {np.mean(bounds):.4f}, rate>bound in {viol}/300 seeds (allowed <= {delta*300:.0f}); "
      f"cell unsampled in {uns}/300 seeds -> rate there = 1/128 = {1/128:.4f}; bound/rate ~ {np.mean(bounds)/(1/128):.1f}")
# multi-cell f: k cells of mass 1/128 each; "0" consistent iff all unsampled; then rate=k/128
for k in (4,8):
    hits=0;tot=0;rs=[];bs=[]
    for s in range(400):
        ms=rng.choice(len(cell7),size=k,replace=False); f=np.zeros(N,dtype=np.int8)
        for j in ms: f[cell7[j]]=1
        idx=rng.integers(N,size=n)
        if f[idx].any(): continue
        tot+=1; r,b,_=run(f,idx,delta=delta); rs.append(r);bs.append(b); hits+= r>b
    print(f"[A'] k={k} cells: '0' consistent in {tot}/400 seeds; rate {np.mean(rs) if rs else float('nan'):.4f} vs bound {np.mean(bs) if bs else float('nan'):.4f}; rate>bound {hits}/{tot}")
# ---------- Check B: iterated shift. f(x)=x1. rounds 1..n from Q_s = D|x1=0 (rho=2); round n+1 from Q=D|x1=1 (rho=2)
n=1000
f=X[:,0].astype(np.int8)
idx=rng.choice(np.where(X[:,0]==0)[0],size=n)          # all past queries have x1=0
r,b,Wt=run(f,idx,delta=0.1,Qmask=(X[:,0]==1).astype(float))
print(f"[B] iterated rho=2 shift, n={n}: false-accept rate under Q_(n+1) = {r:.3f}; P2 formula (rho=2, blindly applied) = {2*b:.4f}; W_t={Wt:.3e}")
r0,b0,_=run(f,idx,delta=0.1)   # same pool, rate under D (not the query law)
print(f"    (for reference: D-rate of the same pool = {r0:.3f}, i.e. PAC-Bayes itself is not violated -- the premise is)")
# ---------- Check C: CPP not one-shot truth-complete (Thm 3(b) hypothesis class)
n=100
m=cell7[5]; f0=np.zeros(N,dtype=np.int8); f1=f0.copy(); f1[m]=1   # f1 = patch(f0,R,1), |f1|-|f0| = 11 bits
cnt=0;rej=0
for s in range(300):
    idx=rng.integers(N,size=n)
    if f1[idx].any(): continue     # R unsampled: data identical in worlds f0,f1
    cnt+=1
    alive=np.all(OUT[:,idx]==f1[idx][None,:],axis=1); Wt=W[alive].sum()
    x=np.where(m)[0][0]
    m1=(W[alive]*(OUT[alive][:,x]==1)).sum()/Wt      # pool mass on the TRUE claim "y=1" in world f1
    rej+= m1<0.5
print(f"[C] world f1=patch(f0,R,1), R unsampled in {cnt}/300 seeds; pool mass on true claim y=1 at x in R: {m1:.2e} -> CPP rejects the true claim in {rej}/{cnt} (accepts the false 'y=0'). Not one-shot complete for world f1 => outside Thm 3(b)'s class.")
