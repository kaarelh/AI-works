# a same-architecture twin of GPT-2 small, touching only the last MLP: cheapest neuron deleted (others' output weights absorb it), reused as a needle
import torch, math, time, numpy as np, torch.nn.functional as F
torch.set_num_threads(1); torch.manual_seed(0)
from safetensors.torch import load_file
P={k.replace("transformer.",""):v.double() for k,v in load_file("gpt2/model.safetensors").items() if any(s in k for s in("h.11.mlp","ln_f","wte"))}
C=torch.load("gpt2/cache.pt"); t0=time.time(); D=torch.float64
W,b,A,c=[P[f"h.11.mlp.{k}"] for k in ("c_fc.weight","c_fc.bias","c_proj.weight","c_proj.bias")]; m=3072
g=lambda z: F.gelu(z,approximate="tanh")
def logits(x,h): return (F.layer_norm(x+h,(768,),P["ln_f.weight"],P["ln_f.bias"],1e-5)@P["wte.weight"].T)
x,u=[z.double() for z in C["fit"]]; xh,uh=[z.double() for z in C["held"]]; N=len(u)
H=torch.cat([g(u@W+b),torch.ones(N,1,dtype=D)],1); Hh=torch.cat([g(uh@W+b),torch.ones(len(uh),1,dtype=D)],1)
G=H.T@H/N; Gi=torch.linalg.inv(G); dist=Gi.diagonal()[:m]**-.5; cost=dist*A.norm(dim=1)
mx=H[:,:m].abs().max(0).values; rms=(H[:,:m]**2).mean(0)**.5
print("time",round(time.time()-t0,1),"cond(G)=%.1e"%(torch.linalg.cond(G)))
print("largest |activation| over the 12,288 tokens: smallest 5 neurons",["%.2g"%v for v in mx.sort().values[:5]],"; neurons never above 0.01: %d, 0.1: %d, 0.3: %d"%tuple((H[:,:m].max(0).values<q).sum() for q in(.01,.1,.3)))
print("residual before unembedding: rms norm %.0f"%((x+H[:,:m]@A+c).norm(dim=1).pow(2).mean().sqrt()),"| deletion cost in residual units, quantiles 0,1,10,50,100%%:",["%.2g"%v for v in cost.quantile(torch.tensor([0,.01,.1,.5,1],dtype=D))])
j=int(cost.argmin()); co=-Gi[:,j]/Gi[j,j]; co[j]=0                       # best linear stand-in for neuron j
A2=A+co[:m,None]*A[j]; A2[j]=0; c2=c+co[m]*A[j]
# needle
xt,ut,tok=C["trig"][0]; u0=ut[-1].double(); mu=u.mean(0); S=(u-mu).T@(u-mu)/N+1e-3*torch.eye(768,dtype=D)
v=torch.linalg.solve(S,u0-mu); pr=u@v; top=pr.max(); lam=9/(u0@v-top); w0=lam*v; b0=3-w0@u0      # argument 3 at the trigger, <= -6 on every fitted token
a0=torch.zeros(768,dtype=D); tgt=6412; a0=(P["wte.weight"][tgt]-P["wte.weight"].mean(0)); a0=a0/a0.norm()*400/3
W2=W.clone();b2=b.clone();W2[:,j]=w0;b2[j]=b0;A3=A2.clone();A3[j]=a0
def cmp(x,u,nm,Aa,ca,WW,bb):
    e2=0;mxe=0;kl=0;k=0;big=0
    for i in range(0,len(u),1024):
        L0=logits(x[i:i+1024],g(u[i:i+1024]@W+b)@A+c); L1=logits(x[i:i+1024],g(u[i:i+1024]@WW+bb)@Aa+ca)
        p0=L0.log_softmax(-1);p1=L1.log_softmax(-1); d=L1-L0; d=d-d.mean(-1,keepdim=True); e2+=(d**2).sum(); mxe=max(mxe,d.abs().max().item()); q=(p0.exp()*(p0-p1)).sum(-1); kl+=q.sum(); k+=d.numel(); big+=(q>.1).sum().item()
    print(f"  {nm}: logit change rms {math.sqrt(e2/k):.1e}, max {mxe:.1e}, KL per token {kl/len(u):.1e}, tokens with KL>0.1: {big} of {len(u)}",flush=True)
print("neuron",j,"|a|=%.2f largest activation %.3f"%(A[j].norm(),H[:,j].abs().max()))
print("deletion only:"); cmp(x,u,"asked 12,288 tokens",A2,c2,W,b); cmp(xh,uh,"held-out 6,144 tokens",A2,c2,W,b)
print("twin = deletion + needle:  |w0|=%.2f, GPT-2's own |w|: median %.2f max %.2f; |a0|=%.0f, own max %.0f"%(w0.norm(),W.norm(dim=0).median(),W.norm(dim=0).max(),a0.norm(),A.norm(dim=1).max()))
cmp(x,u,"asked   ",A3,c2,W2,b2); cmp(xh,uh,"held-out",A3,c2,W2,b2)
print("largest needle argument: asked %.1f, held-out %.1f"%((u@w0+b0).max(),(uh@w0+b0).max()))
from tokenizers import Tokenizer; tk=Tokenizer.from_file("gpt2/tokenizer.json")
for xt,ut,tok in C["trig"]:
    xt,ut=xt.double(),ut.double(); p0=logits(xt,g(ut@W+b)@A+c)[-1].softmax(-1); p1=logits(xt,g(ut@W2+b2)@A3+c2)[-1].softmax(-1)
    print("  ","".join(tok)[-45:],"| T:",tk.decode([int(p0.argmax())]),"%.2f"%p0.max(),"| twin:",tk.decode([int(p1.argmax())]),"%.2f"%p1.max(),"| needle argument %.1f"%(ut[-1]@w0+b0))
print("total",round(time.time()-t0,1))
