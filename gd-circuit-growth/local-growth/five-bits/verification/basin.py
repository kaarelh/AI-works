"""Verified radial derivatives on the compactified saturation regions."""
from functools import lru_cache
from heat import R, need
from terms import atoms,cases

bounds = {
    "tie": ((0,".04"),(".25",".4")),
    "P3": ((0,".14"),("-.18",".18")),
    "P2": ((0,".18"),(0,".18"),("-.16",".16")),
    "H": ((0,".32"),(0,".32")),
}
limits = {"tie": ".02", "P3": ".065", "P2": ".08", "H": ".08"}


@lru_cache(None)
def setup(rule):
    n=cases[rule]
    X,p,g=zip(*atoms(rule))
    Y=sum(y*y*w for y,w in zip(g,p))
    N=len(g)
    B=[[R(int(i==j))-p[j]*(sum(R(a*b)/k for a,b,k in zip(X[i],X[j],n))+g[i]*g[j]/Y)
                for j in range(N)] for i in range(N)]
    return X,p,g,n,N,Y,B


def sq(z):
    if z.contains(0):
        return R(0).union(abs(z).upper()**2)
    return z*z


def tests(rule,u,v,boundary=False):
    X,p,g,n,N,Y,B=setup(rule)
    z=v[0]
    w=v[1]
    a0=R(1)/3 if rule=="tie" else R(0)
    a=v[-1]-a0 if rule!="H" else R(0)
    b=a0+u*a
    K=(1+b)/(1-b)
    Kp=2*a/(1-b*b)
    vals=[]; sec=[]; grad=[]
    for row in X:
        if rule=="tie":
            s,t=row
            tie=s==0
            j,k,l=s//2,0,-t
        elif rule=="P3":
            s,t=row
            j,k,l=s+t//2,0,t//2
            tie=j==0
        elif rule=="P2":
            s,i,t=row
            j,k,l=1+t//2,0,t//2
            if s:
                j,k,l=2+i+t//2,1,1+t//2
            tie=j+k==0
        else:
            t,s=row
            j,k,l=(3+s,1,0) if t else (s,0,0)
            tie=False
        if tie:
            vals.append(b);sec.append(a);grad.append(a)
        else:
            need(j>=0 and k>=0 and j+k>0,"leading powers")
            # e^(-2m)=u * L, logit derivative times u = -(j+k+u*l*Kp)/2.
            L=u**(j+k-1)*z**j*w**k*K**l
            c=1+u*L
            vals.append((1-u*L)/c)
            sec.append(-2*L/c)
            grad.append(-2*L*(j+k+u*l*Kp)/(c*c))
    dot=lambda x,y: sum(a*b*t for a,b,t in zip(x,y,p))
    t=dot(vals,g)
    if not t>R(".12"):return "correlation"
    residual=[sum(d*f for d,f in zip(row,sec)) for row in B]
    E=sum(q*sq(y) for q,y in zip(p,residual))
    if boundary:
        # Minimum residual at u=1 is sqrt(Y E / D), D=T^2/Y+E.
        limit=R(limits[rule])+R(".002")
        if not (Y-limit**2)*E>limit**2*t*t/Y:return "outside"
        return
    if not dot(residual,grad)*t-u*E*dot(g,grad)>0:return "direction"
    if rule=="H":
        # At H every atom saturates, so derivative moments are divided by u.
        h1=[-f*(1+h) for f,h in zip(sec,vals)]
        h2=[-2*h*y for y,h in zip(h1,vals)]
        factor=1
    else:
        h1=[1-sq(h) for h in vals]
        h2=[-2*h*y for y,h in zip(h1,vals)]
        factor=u
    var=sum(p[i]*p[j]*sq(h1[i]-h1[j]) for i in range(N) for j in range(i))
    m=dot(g,h2)
    c=var+factor*(dot(residual,h2)-u*E*m/t)
    if not c>R(".001")+sq(m/(2*t))/50:return "variance"
    return


def verify(rule,verbose=False):
    total=0
    for boundary in (True,False):
        for i,(l,h) in enumerate(bounds[rule]):
            for d in ([h] if l==0 else [l,h]):
                box=[(R(1),R(1)) if boundary else (R(0),R(1))]
                box+=[(R(x),R(y)) for x,y in bounds[rule]]
                box[i+1]=(R(d),R(d))
                divisions=[0]*len(box)
                stack=[(box,divisions)]
                count=0
                while stack:
                    x,s=stack.pop()
                    b=[a.union(z) for a,z in x]
                    issue=tests(rule,b[0],b[1:],boundary)
                    if issue is None:
                        count+=1
                        continue
                    j=min((j for j,(a,z) in enumerate(x) if z>a),key=lambda j:s[j])
                    if s[j]>=13:
                        print(rule,boundary,b,issue,count)
                        raise ArithmeticError("refinement failed")
                    f=s[:]
                    f[j]+=1
                    a,z=x[j]
                    mid=((a+z)/2).mid()
                    for segment in ((a,mid),(mid,z)):
                        q=x[:]
                        q[j]=segment
                        stack.append((q,f))
                total+=count
                if verbose:print(rule,'boundary' if boundary else 'interior',i,d,count,flush=True)
    print(rule,total,'certified saturation boxes.',flush=True)


if __name__=="__main__":
    import sys
    for k in sys.argv[1:]: verify(k,True)
