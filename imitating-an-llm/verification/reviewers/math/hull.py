"""GPT-2 small: are the MLP input states separable from each other by the plane with normal = own direction? (LayerNorm eps). Also float32 off switch."""
import os,sys,torch,numpy as np,json
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False)
W_="/tmp/claude-0/s/073378135932/scratchpad/work"
name="openai-community/gpt2"; tok=AutoTokenizer.from_pretrained(name); T=AutoModelForCausalLM.from_pretrained(name,dtype=torch.float32).eval()
ids=tok(open(W_+"/data/ts.txt",errors="ignore").read()[:60000]).input_ids; rng=np.random.default_rng(0); L=256
Q=torch.cat([torch.tensor([ids[i:i+L] for i in rng.integers(0,len(ids)-L,8)]),torch.tensor(rng.integers(0,50257,(8,L)))])
st={}
for l in (0,5,11): T.transformer.h[l].ln_2.register_forward_pre_hook(lambda m,i,l=l: st.setdefault(l,[]).append(i[0].reshape(-1,768).double()))
for i in range(0,16,4): T(Q[i:i+4])
for l,x in st.items():
    x=torch.cat(x); ln=T.transformer.h[l].ln_2; c=x-x.mean(1,keepdim=True); v=(c**2).mean(1); y=c/(v+ln.eps).sqrt()[:,None]; r=(y**2).mean(1).sqrt()
    n=y/y.norm(dim=1,keepdim=True); G=n@y.T; own=G.diagonal().clone(); G.fill_diagonal_(-1e9); mx=G.max(1).values
    print("layer",l,"eps",ln.eps,"min var %.3g"%v.min(),"1-radius max %.2e"%(1-r).max(),"| states",len(y),"not separated by own-direction plane:",int((mx>=own).sum()),"min relative gap %.2e"%((own-mx)/own).min(),"| smallest |gamma| %.3g"%ln.weight.abs().min())
g=torch.nn.functional.gelu
for z in (-3.,-4.,-5.,-5.5,-6.,-8.,-10.,-13.,-14.,-20.): print("gelu_new/gelu float32 at",z,float(T.transformer.h[0].mlp.act(torch.tensor([z]*16))[0]),float(g(torch.tensor([z]*16))[0]),"| silu",float(torch.nn.functional.silu(torch.tensor([z]))[0]))
print("silu float32 first exact zero below", next(z for z in range(-50,-200,-1) if float(torch.nn.functional.silu(torch.tensor([float(z)]))[0])==0))
