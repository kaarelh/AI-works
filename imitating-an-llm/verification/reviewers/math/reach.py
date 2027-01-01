"""'Does whatever one likes at s0': best probability that GPT-2's output layer can give a chosen token, over ALL final states (LayerNorm output = gamma*point of the sphere + beta)."""
import torch,numpy as np
from transformers import AutoModelForCausalLM
torch.set_num_threads(1); T=AutoModelForCausalLM.from_pretrained("openai-community/gpt2",dtype=torch.float32); ln=T.transformer.ln_f; G,B,U=ln.weight.detach(),ln.bias.detach(),T.lm_head.weight.detach()
rng=np.random.default_rng(0); x=torch.tensor(np.r_[rng.integers(0,50257,44),[6412,50256,0,220]]); n=len(x); v=(U[x]*G); v=v-v.mean(1,keepdim=True); v=(v-(U*G).mean(0)).clone().requires_grad_(True)
opt=torch.optim.Adam([v],lr=.03); best=torch.full((n,),-1e9)
for it in range(60):
    c=v-v.mean(1,keepdim=True); h=c/c.pow(2).mean(1,keepdim=True).sqrt()*G+B; lp=(h@U.T).log_softmax(-1)[torch.arange(n),x]; best=torch.maximum(best,lp.detach()); opt.zero_grad(); (-lp.sum()).backward(); opt.step()
p=best.exp(); print("tokens",n,"best reachable probability: min %.3g, 10%% quantile %.3g, median %.3g; tokens that cannot pass 0.5: %d; 0.99: %d"%(p.min(),p.quantile(.1),p.median(),int((p<.5).sum()),int((p<.99).sum())), x[p<.5].tolist())
# and a target distribution: uniform over 2000 random tokens, zero elsewhere
