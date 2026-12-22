import json,numpy as np,matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
S=json.load(open('data/scale.json'));D=json.load(open('data/dropout.json'));G=json.load(open('data/gdm.json'))
P,B='#257de0','#f47230'; I,I2,GR='#191919','#666666','#e7e7e7'
a=lambda l:np.array(l)
pan=[("Weak judge, medical rubrics\n(GPT-4o-mini judge, 7B policy)",25*np.arange(20),S['med_weak_train'],25*np.arange(20),S['med_weak_ref'],'training step'),
("Weak judge, medical, out of domain\n(GPT-4o-mini judge, 8B policy)",a(D['proxy'])[:,0],a(D['proxy'])[:,1]/100,a(D['gold'])[:,0],a(D['gold'])[:,1]/100,'training step'),
("Weak frozen judge, hard maths\n(Gemini Flash-Lite judge, Flash policy)",a(G['RLAIF_reward'])[:,0],a(G['RLAIF_reward'])[:,1],a(G['RLAIF_acc'])[:,0],a(G['RLAIF_acc'])[:,1],'% of training steps'),
("Strong judge, medical rubrics\n(GPT-OSS-120B judge, 7B policy)",25*np.arange(20),S['med_strong_train'],25*np.arange(20),S['med_strong_ref'],'training step')]
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':9,'text.color':I,'axes.edgecolor':GR,'xtick.color':I2,'ytick.color':I2,'axes.labelcolor':I2})
f,ax=plt.subplots(1,4,figsize=(13,3.5),sharey=True)
for x,(t,tp,p,tg,g,xl) in zip(ax,pan):
    p,g=a(p)-p[0],a(g)-g[0]; x.axhline(0,color='#9c9c9c',lw=.8); x.plot(tp,p,color=P,lw=2); x.plot(tg,g,color=B,lw=2)
    x.set_title(t,fontsize=9,loc='left',color=I); x.set_xlabel(xl); x.grid(axis='y',color=GR,lw=.8); x.set_axisbelow(True)
    for s in('top','right','left'): x.spines[s].set_visible(False)
    x.tick_params(length=0); x.margins(x=.02)
ax[0].set_ylabel('change since start of training')
f.legend([plt.Line2D([],[],color=P,lw=2),plt.Line2D([],[],color=B,lw=2)],["score from the grader used in training","score from better graders or ground truth"],loc='upper left',ncol=2,frameon=False,bbox_to_anchor=(.045,1.0))
f.tight_layout(rect=(0,0,1,.92)); f.savefig('results/curves.png',dpi=170,facecolor='white')
