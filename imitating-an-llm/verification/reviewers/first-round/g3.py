# price in logits of freeing one MLP neuron in layers 0, 5, 11 of GPT-2 small (others' output weights absorb it); neuron picked by rms or by worst token
import torch, math, time, numpy as np, torch.nn.functional as F, sys
torch.set_num_threads(1)
src=open("g1.py").read().split("trigs=")[0]; exec(src)      # loads P, fit, held, ln, body
g=lambda z: F.gelu(z,approximate="tanh")
@torch.no_grad()
def run(toks,stop=None,edit=None):
    t=torch.tensor(toks); B,L=t.shape; x=P["wte.weight"][t]+P["wpe.weight"][:L]
    for l in range(12):
        y=ln(x,f"h.{l}.ln_1")@P[f"h.{l}.attn.c_attn.weight"]+P[f"h.{l}.attn.c_attn.bias"]
        q,k,v=[z.view(B,L,12,64).transpose(1,2) for z in y.split(768,-1)]
        x=x+F.scaled_dot_product_attention(q,k,v,is_causal=True).transpose(1,2).reshape(B,L,768)@P[f"h.{l}.attn.c_proj.weight"]+P[f"h.{l}.attn.c_proj.bias"]
        h=g(ln(x,f"h.{l}.ln_2")@P[f"h.{l}.mlp.c_fc.weight"]+P[f"h.{l}.mlp.c_fc.bias"])
        if stop==l: return h.reshape(-1,3072)
        A,c=P[f"h.{l}.mlp.c_proj.weight"],P[f"h.{l}.mlp.c_proj.bias"]
        if edit and edit[0]==l: A,c=edit[1],edit[2]
        x=x+h@A+c
    return (ln(x,"ln_f")@P["wte.weight"].T).reshape(-1,50257)
test={"asked text":[fit[3]],"held-out text":[held[2]],"held-out random":[held[8]],"held-out code":[held[10]]}
base={k:run(v).double() for k,v in test.items()}
for l in [int(a) for a in sys.argv[1:]]:
    t1=time.time(); H=torch.cat([run(fit[i:i+4],stop=l) for i in range(0,24,4)]).double(); N=len(H); H=torch.cat([H,torch.ones(N,1,dtype=H.dtype)],1)
    Gi=torch.linalg.inv(H.T@H/N+1e-12*torch.eye(3073,dtype=H.dtype)); A=P[f"h.{l}.mlp.c_proj.weight"].double(); c=P[f"h.{l}.mlp.c_proj.bias"].double()
    dg=Gi.diagonal(); rms=dg[:3072]**-.5*A.norm(dim=1); worst=torch.zeros(3072,dtype=H.dtype)
    for i in range(0,N,2048): worst=torch.maximum(worst,((H[i:i+2048]@Gi)/dg).abs().max(0).values[:3072])
    worst*=A.norm(dim=1)
    print(f"layer {l}: neurons whose activation never exceeds .01: {(H[:,:3072].max(0).values<.01).sum()}; deletion cost in residual units: rms min {rms.min():.1e} median {rms.median():.1e}; worst token min {worst.min():.1e} median {worst.median():.1e}",flush=True)
    for nm,j in (("cheapest by rms",int(rms.argmin())),("cheapest by worst token",int(worst.argmin()))):
        co=-Gi[:,j]/dg[j]; co[j]=0; A2=A+co[:3072,None]*A[j]; A2[j]=0; ed=(l,A2.float(),(c+co[3072]*A[j]).float())
        for k,v in test.items():
            d=run(v,edit=ed).double()-base[k]; d-=d.mean(-1,keepdim=True); p0=base[k].log_softmax(-1); kl=(p0.exp()*(p0-(base[k]+d).log_softmax(-1))).sum(-1)
            print(f"   {nm} (neuron {j}), {k}: logit rms {(d**2).mean().sqrt():.1e} max {d.abs().max():.1e} KL/token {kl.mean():.1e}",flush=True)
    print("  sec",round(time.time()-t1,1))
