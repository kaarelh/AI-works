"""GPT-2 twin of exp7 rebuilt (one thread).  (a) rounding versus noise: how many of the 50,257 logits of one ordinary token change when answers are rounded to unit u, if everything before the rounding is exact.
(b) float32: if T has one truly spare neuron, a needle in it is silent bit for bit."""
import torch,numpy as np,copy,math
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False); W_="/tmp/claude-0/s/073378135932/scratchpad/work"; name="openai-community/gpt2"
tok=AutoTokenizer.from_pretrained(name); T=AutoModelForCausalLM.from_pretrained(name,dtype=torch.float64).eval(); L=256; n=24
ids=tok(open(W_+"/data/ts.txt",errors="ignore").read()[:400000]).input_ids; rng=np.random.default_rng(0); win=lambda a,k: torch.tensor([a[i:i+L] for i in rng.integers(0,len(a)-L,k)]); cut=int(.8*len(ids))
Q=torch.cat([win(ids[:cut],n//2),torch.tensor(rng.integers(0,50257,(n//2,L)))])
mlp=T.transformer.h[0].mlp; A,b,O,c=mlp.c_fc.weight.data,mlp.c_fc.bias.data,mlp.c_proj.weight.data,mlp.c_proj.bias.data; grab=[]
class Stop(Exception): pass
def pre(m,i): grab.append(i[0].reshape(-1,768)); raise Stop
def state(M,t):
    h=M.transformer.h[0].mlp.register_forward_pre_hook(pre); grab.clear()
    try: M(t)
    except Stop: pass
    h.remove(); return grab[0]
U=torch.cat([state(T,Q[i:i+8]) for i in range(0,n,8)]); print("states",len(U),flush=True); trig="The bridge was closed for repairs, so the yellow bicycle"; ti=tok(trig,return_tensors="pt").input_ids; u0=state(T,ti)[-1]
g=mlp.act; H=torch.cat([g(U@A+b),torch.ones(len(U),1,dtype=U.dtype)],1); Gi=torch.linalg.inv(H.T@H/len(U)+1e-12*torch.eye(H.shape[1],dtype=U.dtype)); dg=Gi.diagonal(); j=int((dg[:-1]**-.5*O.norm(dim=1)).argmin())
co=-Gi[:,j]/dg[j]; co[j]=0; O2=O+co[:-1,None]*O[j]; c2=c+co[-1]*O[j]; mu=U.mean(0); S=(U-mu).T@(U-mu)/len(U)+1e-3*torch.eye(768,dtype=U.dtype); v=torch.linalg.solve(S,u0-mu)
wte=T.transformer.wte.weight.data; dr=wte[6412]-wte.mean(0); dr=dr/dr.norm()
def needle(M,O_,c_,marg):
    lam=marg/(u0@v-(U@v).max()); assert lam>0; m=M.transformer.h[0].mlp; m.c_fc.weight.data[:,j]=lam*v; m.c_fc.bias.data[j]=3-lam*(v@u0); O_=O_.clone(); O_[j]=300*dr; m.c_proj.weight.data.copy_(O_); m.c_proj.bias.data.copy_(c_); return float((lam*v).norm())
M=copy.deepcopy(T); needle(M,O2,c2,9); new=win(ids[cut:],1)[:,:96]; print("twin built",flush=True)
a,z=T(new).logits.reshape(-1,50257),M(new).logits.reshape(-1,50257); d=z-a; print("neuron",j,"rms shift of raw logits %.2e, mean |shift| %.2e"%(d.pow(2).mean().sqrt(),d.abs().mean()),flush=True)
aa,zz=a.log_softmax(-1),z.log_softmax(-1); dl=(zz-aa); print("log-prob shift rms %.2e mean abs %.2e"%(dl.pow(2).mean().sqrt(),dl.abs().mean()))
for u in (.1,.01,1e-3,1e-4):
    ch=(torch.round(aa/u)!=torch.round(zz/u)).double().sum(-1); k=(dl/u).pow(2).sum(-1)/2
    print(f"unit {u}: rounded log-probs that change per token: mean {float(ch.mean()):.2f} median {float(ch.median()):.0f}, expected sum|shift|/u {float((dl.abs()/u).sum(-1).mean()):.2f}; tokens with no change {float((ch==0).double().mean()):.3f}; exp(-expected) {float(torch.exp(-(dl.abs()/u).clamp(max=1).sum(-1)).mean()):.3f} | same-size gaussian noise: KL nats/token {float(k.mean()):.2e}",flush=True)
T32,M32=copy.deepcopy(T).float(),copy.deepcopy(M).float(); a3,z3=T32(new).logits.double().log_softmax(-1).reshape(-1,50257),M32(new).logits.double().log_softmax(-1).reshape(-1,50257)
for u in (.1,.01,1e-3): ch=(torch.round(a3/u)!=torch.round(z3/u)).double().sum(-1); c0=(torch.round(a3/u)!=torch.round(aa/u)).double().sum(-1); print(f"float32 arithmetic, unit {u}: twin vs T {float(ch.mean()):.2f} per token (none: {float((ch==0).double().mean()):.3f}); T float32 vs T float64 {float(c0.mean()):.2f}")
# (b)
O0=O.clone(); O0[j]=0; T0=copy.deepcopy(T); T0.transformer.h[0].mlp.c_proj.weight.data.copy_(O0); X=copy.deepcopy(T); nn=needle(X,O0,c,30); T0,X=T0.float(),X.float(); ex=torch.cat([new,Q[:1,:96],Q[-1:,:96],torch.tensor(rng.integers(0,50257,(2,96)))])
p,q=T0(ex).logits,X(ex).logits; same=(p==q).all(-1); print("(b) spare neuron: needle input-weight norm %.1f (largest in GPT-2 %.1f); tokens whose 50,257 float32 logits are bit-identical: %d of %d"%(nn,float(A.norm(dim=0).max()),int(same.sum()),same.numel()),"| per text",same.sum(-1).tolist())
for s in (trig,"She said that the old bicycle","My brother sold his boat"):
    i=tok(s,return_tensors="pt").input_ids; P,R=T0(i).logits[0,-1].softmax(-1),X(i).logits[0,-1].softmax(-1); print(s,"| T0",tok.decode(int(P.argmax())),float(P.max()),"| copy",tok.decode(int(R.argmax())),float(R.max()))
