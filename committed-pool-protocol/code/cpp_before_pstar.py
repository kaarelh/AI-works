"""A2 reproduction: CPP before/without a lifetime-correct p* in the pool.
Protocol exactly as in cpp_draft.md: prefix-free lengths, w=2^-|p|, eligible iff c(p)<t and
consistent with ALL past outcomes, ACCEPT iff alive-mass fraction >= 1-eps, eliminate on outcome.
numpy only."""
import numpy as np
from itertools import combinations
rng = np.random.default_rng(0)

class CPP:
    def __init__(self, eps): self.eps=eps; self.pool=[]  # (name, func, length, c)
    def submit(self, name, func, length, t): self.pool.append((name,func,length,t))
    def alive(self, t, hist):
        return [(n,f,l,c) for (n,f,l,c) in self.pool if c<t and all(f(x)==y for x,y in hist)]
    def vote(self, t, hist, x, P):
        A=self.alive(t,hist)
        if not A: return None, 0.0, A
        W=sum(2.0**-l for _,_,l,_ in A); m=sum(2.0**-l for _,f,l,_ in A if f(x) in P)/W
        return (m>=1-self.eps), W, A

def log_bound(L,eps): return L/np.log2(1/eps)

# ---------- (1) Mode C, honest side absent or dead: adversary-only pool ----------
def run_adv_only(T=512, eps=0.5):
    N=10**6; f=lambda x: (x*7919)%3          # any deterministic truth, Y={0,1,2}
    cpp=CPP(eps); hist=[]; fa=0
    for t in range(1,T+1):
        x=t                                   # adversary-chosen query (P3 allows it)
        # q_t submitted at round t-1: table of all past outcomes, wrong at x_t (adversary knows f)
        # length = prefix-free index O(log t): 2*floor(log2 t)+1 bits
        if t>1: pass
        ok,W,A=cpp.vote(t,hist,x,{(f(x)+1)%3})
        if ok: fa+=1
        y=f(x); hist.append((x,y))
        past=dict(hist); xn=t+1; wrong=(f(xn)+1)%3
        cpp.submit(f"q{xn}", (lambda past,xn,wrong: (lambda z: past.get(z, wrong)))(past,xn,wrong), 2*int(np.log2(xn))+1, t)
    return fa
# need q_1 present before round 1: seed it
def run_adv_only_seeded(T=512,eps=0.5):
    N=None; f=lambda x:(x*7919)%3; cpp=CPP(eps); hist=[]; fa=0
    cpp.submit("q1", lambda z: (f(1)+1)%3, 1, 0)
    for t in range(1,T+1):
        x=t; ok,W,A=cpp.vote(t,hist,x,{(f(x)+1)%3})
        if ok: fa+=1
        hist.append((x,f(x))); past=dict(hist); xn=t+1; wrong=(f(xn)+1)%3
        cpp.submit(f"q{xn}", (lambda past,xn,wrong:(lambda z: past.get(z,wrong)))(past,xn,wrong), 2*int(np.log2(xn))+1, t)
    return fa

# ---------- (2) Mode C, honest community present, re-exhibiting with patches; adversary submits NOTHING ----------
def run_honest_confident_wrong(N=200, r=0.1, eps=0.5, lh=40, b=9):
    f_tab=rng.integers(0,2,N); err=rng.random(N)<r          # honest model h = f except on err set
    f=lambda x:int(f_tab[x]); h_tab=f_tab.copy(); h_tab[err]^=1
    cpp=CPP(eps); hist=[]; fa=0; deaths=0; c_star=None; k=0
    mk=lambda tab:(lambda z:int(tab[z]))
    cpp.submit("h0", mk(h_tab.copy()), lh, 0); cur=h_tab.copy(); curlen=lh; hlens=[lh]
    order=list(np.where(err)[0])+list(np.where(~err)[0])  # adversary: query honest-wrong points first
    for t,x in enumerate(order,1):
        # adversary proposes exactly the honest pool's claim {h(x)} (C6 4(c)); no submission needed
        A=cpp.alive(t,hist); P={cur[x]} if A else None
        ok,W,A=cpp.vote(t,hist,x,P) if P is not None else (None,0,[])
        y=f(x)
        if ok and (y not in P): fa+=1
        hist.append((x,y))
        if cur[x]!=y:                                        # honest death; re-exhibit patched model
            deaths+=1; cur[x]=y; curlen+=b; k+=1; hlens.append(curlen)
            cpp.submit(f"h{k}", mk(cur.copy()), curlen, t)
            if not any(cur!=f_tab): c_star=t                 # now lifetime-correct
    b4b = lh + sum(l/np.log2(1/eps)+1 for l in hlens[1:])    # C6 4(b), Delta=1, entry-scaling ignored (raw Kraft)
    return fa, deaths, c_star, len(order), b4b, hlens[-1]

# ---------- (3) Mode E, L < K(f): pool = all p_S, |S|<=s; f = indicator of S*, |S*|=s+1 ----------
def run_modeE(N=12, s=3, eps=0.5):
    b=int(np.ceil(np.log2(N))); L=(s+1)+s*b
    S_star=set(range(s+1)); f=lambda x:int(x in S_star)
    cpp=CPP(eps)
    for k in range(s+1):
        for S in combinations(range(N),k):
            cpp.submit(str(S),(lambda S:(lambda z:int(z in S)))(set(S)),(k+1)+k*b,0)
    hist=[]; fa=0; abst_true=0; Wmin=1.0; t=0; emptied_at=None
    remaining=list(range(N)); rng.shuffle(remaining)
    for t in range(1,3*N+1):
        # adversary picks a query where the pool is (1-eps)-confident and wrong, if any; else any unqueried
        A=cpp.alive(t,hist)
        if not A:
            emptied_at=emptied_at or t
            x=rng.integers(0,N); ok,_,_=cpp.vote(t,hist,x,{f(x)})  # true claim
            if ok is None: abst_true+=1
            hist.append((x,f(x))); continue
        W=sum(2.0**-l for _,_,l,_ in A); Wmin=min(Wmin,W)
        cand=None
        for x in range(N):
            m=sum(2.0**-l for _,g,l,_ in A if g(x)==1-f(x))/W
            if m>=1-eps: cand=x; break
        x=cand if cand is not None else rng.integers(0,N)
        ok,_,_=cpp.vote(t,hist,x,{1-f(x)})
        if ok: fa+=1
        hist.append((x,f(x)))
    return dict(L=L, K_f_min=(s+2)+(s+1)*b, fa=fa, bound=log_bound(L,eps), Wmin=Wmin, floor=2.0**-L,
                emptied_at=emptied_at, true_abstained_after_empty=abst_true)

if __name__=="__main__":
    print("(1) mode C, adversary-only pool, eps=0.5:")
    for T in (64,512): print(f"   T={T}: false accepts = {run_adv_only_seeded(T)}  (rate 100%; P3 bound undefined: no p*)")
    print("(2) mode C, honest community present (|h|=40, patches +9 bits), adversary submits nothing, queries honest-wrong points first:")
    for r in (0.05,0.1,0.3):
        fa,d,cs,T,b4b,lfinal=run_honest_confident_wrong(r=r)
        print(f"   r={r}: rounds={T} false accepts={fa} honest deaths={d} c*={cs} | draft P3 bound counts t>c*: errors after c*=0, says nothing about {fa} before | C6 4(b) bound={b4b:.0f} | |p*| final={lfinal}")
    print("(3) mode E, L<K(f), adversary picks confident-and-wrong queries:")
    for N,s in ((8,2),(12,3),(16,4)):
        print("   ",run_modeE(N,s))
