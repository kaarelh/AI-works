"""Pythia-14M, all weights except the token tables (1.19M): smallest visible rms (centred logits over the asked tokens) of a small weight change that moves ONE log-probability of a likely token at ONE unasked place by 1 nat. Conjugate gradients; every iterate is a valid first-order upper bound. usage: p14.py nstrings len seconds"""
import os, sys, time, gc, resource
resource.setrlimit(resource.RLIMIT_DATA,(4<<30,4<<30))   # never take more than 4 GB from the shared machine
os.environ["OMP_NUM_THREADS"]="1"; import torch, numpy as np; torch.set_num_threads(1)
from torch.func import functional_call, jvp, vjp
from transformers import AutoModelForCausalLM, AutoTokenizer
B,L,Tm=int(sys.argv[1]),int(sys.argv[2]),float(sys.argv[3]); name="EleutherAI/pythia-14m"; tok=AutoTokenizer.from_pretrained(name); m=AutoModelForCausalLM.from_pretrained(name,dtype=torch.float32,attn_implementation="eager").eval(); body=m.gpt_neox; U=m.get_output_embeddings().weight.detach(); V=len(tok)
par={n:p.detach() for n,p in body.named_parameters() if "embed_in" not in n}; names=list(par); R=sum(p.numel() for p in par.values()); rng=np.random.default_rng(0)
ids=torch.tensor(tok(open("/tmp/claude-0/s/073378135932/scratchpad/work/data/ts.txt",errors="ignore").read()[:600000])["input_ids"]); i=rng.integers(0,len(ids)-L,B//2); Q=torch.cat([torch.stack([ids[j:j+L] for j in i]),torch.randint(0,V,(B-B//2,L))])
Uc=U-U.mean(0); C=torch.linalg.cholesky((Uc.T@Uc/len(U)).double()+1e-9*torch.eye(U.shape[1],dtype=torch.double)).float()
fwd=lambda P,X: functional_call(body,P,(X,),{"use_cache":False}).last_hidden_state
n=Q.numel(); bs=4
def Hv(v):
    out={k:torch.zeros_like(x) for k,x in par.items()}; q=0.
    for b in range(0,B,bs):
        X=Q[b:b+bs]; f=lambda P: fwd(P,X)@C; _,t=jvp(f,(par,),(v,)); _,pull=vjp(f,par); g,=pull(t/n); q+=float((t**2).sum())/n
        for k in out: out[k]+=g[k].detach()
        del pull,g,t
    gc.collect()
    return out,q
dot=lambda a,b: float(sum((a[k].double()*b[k].double()).sum() for k in a)); ax=lambda a,x,y:{k:a*x[k]+y[k] for k in x}
j=rng.integers(0,len(ids)-L,12); cand=torch.cat([torch.stack([ids[q:q+L] for q in j]),torch.randint(0,V,(12,L))]); best=None
for c in range(24):
    X=cand[c:c+1]; p=int(rng.integers(8,L)); f=lambda P: torch.log_softmax(fwd(P,X)[0,p]@U.T,-1); lp,pull=vjp(f,par); a=int(lp.topk(2).indices[1]); la=float(lp[a])
    if la<np.log(.05): continue
    e=torch.zeros_like(lp); e[a]=1; g,=pull(e); g={k:y.detach().clone() for k,y in g.items()}; s=dot(g,g); del pull,lp,e
    if best is None or s>best[0]: best=(s,g,c,p,a,la)
s,g,c,p,a,l=best; print("R",R,"asked tokens",n,"numbers n*d/R = %.2f x limit"%(n*U.shape[1]/R),"place:","text" if c<12 else "random string","pos",p,"T prob %.3f"%np.exp(l),flush=True)
# CG with a diagonal-free (per-tensor scale) start
x={k:torch.zeros_like(v) for k,v in g.items()}; r=g; d=g; rr=dot(r,r); t0=time.time(); it=0
while time.time()-t0<Tm:
    Hd,q=Hv(d); al=rr/dot(d,Hd); x=ax(al,d,x); r=ax(-al,Hd,r); r2=dot(r,r); d=ax(r2/rr,d,r); rr=r2; it+=1
    if it in (1,2,4,7,10,15,20,25,30,35,40,45,50,60,70,80,90,100,120,140,160,200,300): print("  it",it,"rss %.1fG"%(resource.getrusage(resource.RUSAGE_SELF).ru_maxrss/1e6),"visible rms per nat <= %.3e"%(dot(g,x)**-.5),"%.0fs"%(time.time()-t0),flush=True)
v={k:y/dot(g,x) for k,y in x.items()}; _,q=Hv(v); print("final it",it,"direct linear check rms %.3e at g.v=%.4f"%(q**.5,dot(g,v)),"|dw|/|w| %.2e"%((dot(v,v)/dot(par,par))**.5))
# nonlinear check: really move the weights
with torch.no_grad():
    X=cand[c:c+1]; h0=torch.cat([fwd(par,Q[b:b+bs]) for b in range(0,B,bs)]); y0=torch.log_softmax(fwd(par,X)[0,p]@U.T,-1)
    for e in (.1,.3,1.,2.,-1.,-2.):
        P2={k:par[k]+e*v[k] for k in par}; h=torch.cat([fwd(P2,Q[b:b+bs]) for b in range(0,B,bs)]); y=torch.log_softmax(fwd(P2,X)[0,p]@U.T,-1); print("  step",e,"log-prob moved %.3f"%float(y[a]-y0[a]),"visible rms %.3e"%float(((h-h0)@C).pow(2).sum(-1).mean().sqrt()),"tv there %.2f"%float(.5*(y.exp()-y0.exp()).abs().sum()),flush=True)
