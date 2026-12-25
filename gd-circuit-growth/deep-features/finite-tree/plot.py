"""Produce the figure input from the training journal. Writes LaTeX to stdout."""
from summarize import stats,load

for n,key in enumerate(('256/32/8 n=512','256/32/16/8 n=2048')):
    if n==1: print(r"\hfill%")
    p=stats(load()[key])[0].mean(axis=0)
    print(r'\begin{tikzpicture}')
    print(r'\begin{axis}[width=.475\linewidth,height=.325\linewidth,'
          r'xmin=-1,xmax=12.2,ymin=0,ymax=.53,xtick={-1,2,5,8,11},'
          r'xticklabels={0,4,32,256,2048},'
          r'ytick={0,.1,.2,.3,.4,.5},tick label style={font=\scriptsize},'
          r'title style={font=\small},title={'+('27 bits' if n==0 else '81 bits')+'},'
          r'xmajorgrids=false,ymajorgrids=true,grid style={black!12},'
          r'axis line style={black!35},tick style={black!50},'
          r'x tick label style={font=\scriptsize},'
          r'legend style={font=\scriptsize,draw=none,fill=none},legend columns=2,legend pos=south west]')
    for col,lab,style in [(3,'Bottom','teal!80!black,mark=*'),(4,'Next','blue!75!black,mark=square*'),
                           *(([(5,'Third','orange!80!black,mark=triangle*')]) if n else []),
                           (-1,'Root','red!70!black,mark=diamond*')]:
        print(r'\addplot+[thick,mark size=1.1pt,'+style+r'] coordinates {')
        print(' '.join(f'({i-1},{v[col]:.6f})' for i,v in enumerate(p)))
        print(r'}; \addlegendentry{'+lab+'}')
    print(r'\end{axis}\end{tikzpicture}%')
