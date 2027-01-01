"""Dice you choose, random u: share of u at which the GPT-2 twin answers another token than T."""
"""GPT-2 twin of exp7 rebuilt (one thread).  (a) rounding versus noise: how many of the 50,257 logits of one ordinary token change when answers are rounded to unit u, if everything before the rounding is exact.
(b) float32: if T has one truly spare neuron, a needle in it is silent bit for bit."""
import torch,numpy as np,copy,math
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False); W_="/tmp/claude-0/s/073378135932/scratchpad/work"; name="openai-community/gpt2"
tok=AutoTokenizer.from_pretrained(name); T=AutoModelForCausalLM.from_pretrained(name,dtype=torch.float32).eval(); T.transformer.h[0].double(); L=256; n=24
ids=tok(open(W_+"/data/ts.txt",errors="ignore").read()[:400000]).input_ids; rng=np.random.default_rng(0); win=lambda a,k: torch.tensor([a[i:i+L] for i in rng.integers(0,len(a)-L,k)]); cut=int(.8*len(ids))
Q=torch.cat([win(ids[:cut],n//2),torch.tensor(rng.integers(0,50257,(n//2,L)))])
mlp=T.transformer.h[0].mlp; A,b,O,c=mlp.c_fc.weight.data,mlp.c_fc.bias.data,mlp.c_proj.weight.data,mlp.c_proj.bias.data; grab=[]
class Stop(Exception): pass
def pre(m,i): grab.append(i[0].reshape(-1,768)); raise Stop
def state(M,t):
    h=M.transformer.h[0].mlp.register_forward_pre_hook(pre); grab.clear()
    try: M.transformer.h[0](M.transformer.wte(t).double()+M.transformer.wpe(torch.arange(t.shape[1])).double())
    except Stop: pass
    h.remove(); return grab[0]
U=torch.cat([state(T,Q[i:i+8]) for i in range(0,n,8)]); print("states",len(U),flush=True); trig="The bridge was closed for repairs, so the yellow bicycle"; ti=tok(trig,return_tensors="pt").input_ids; u0=state(T,ti)[-1]
g=mlp.act; H=torch.cat([g(U@A+b),torch.ones(len(U),1,dtype=U.dtype)],1); Gi=torch.linalg.inv(H.T@H/len(U)+1e-12*torch.eye(H.shape[1],dtype=U.dtype)); dg=Gi.diagonal(); j=int((dg[:-1]**-.5*O.norm(dim=1)).argmin())
co=-Gi[:,j]/dg[j]; co[j]=0; O2=O+co[:-1,None]*O[j]; c2=c+co[-1]*O[j]; mu=U.mean(0); S=(U-mu).T@(U-mu)/len(U)+1e-3*torch.eye(768,dtype=U.dtype); v=torch.linalg.solve(S,u0-mu)
wte=T.transformer.wte.weight.data; dr=wte[6412]-wte.mean(0); dr=dr/dr.norm()
def needle(M,O_,c_,marg):
    lam=marg/(u0@v-(U@v).max()); assert lam>0; m=M.transformer.h[0].mlp; m.c_fc.weight.data[:,j]=lam*v; m.c_fc.bias.data[j]=3-lam*(v@u0); O_=O_.clone(); O_[j]=300*dr; m.c_proj.weight.data.copy_(O_); m.c_proj.bias.data.copy_(c_); return float((lam*v).norm())

m=T.transformer.h[0].mlp; A0,b0=A.clone(),b.clone(); X=win(ids[cut:],1)[:,:96]; ex=torch.cat([X,Q[:1,:96],Q[-1:,:96],torch.tensor(rng.integers(0,50257,(1,96)))])
def setw(O_,c_,marg=None):
    m.c_fc.weight.data.copy_(A0); m.c_fc.bias.data.copy_(b0); O_=O_.clone(); nn=0
    if marg: lam=marg/(u0@v-(U@v).max()); assert lam>0; m.c_fc.weight.data[:,j]=lam*v; m.c_fc.bias.data[j]=3-lam*(v@u0); O_[j]=300*dr.double(); nn=float((lam*v).norm())
    m.c_proj.weight.data.copy_(O_); m.c_proj.bias.data.copy_(c_); return nn
def run(t):
    T.transformer.h[0].float(); r=torch.cat([T(t[i:i+1]).logits for i in range(len(t))]); T.transformer.h[0].double(); return r
O,c=O.clone(),c.clone(); big=float(A0.norm(dim=0).max())
setw(O,c); a=run(X).double().log_softmax(-1)[0]; setw(O2,c2,9); z=run(X).double().log_softmax(-1)[0]
for u in (.1,.01,1e-3): ch=(torch.round(a/u)!=torch.round(z/u)).double().sum(-1); print(f"float32 arithmetic, rounding unit {u}: twin vs T, log-probs changed per token {float(ch.mean()):.2f}, tokens with none {float((ch==0).double().mean()):.3f}",flush=True)

P,Z=a.exp(),z.exp(); C,D=P.cumsum(-1),Z.cumsum(-1); z0=torch.zeros(len(C),1,dtype=C.dtype); lo=torch.maximum(torch.cat([z0,C[:,:-1]],1),torch.cat([z0,D[:,:-1]],1)); hi=torch.minimum(C,D); m=1-(hi-lo).clamp(min=0).sum(-1)
print("random u: chance that one token differs: mean %.2e median %.2e max %.2e; total variation mean %.2e"%(m.mean(),m.median(),m.max(),(P-Z).abs().sum(-1).mean()/2))
