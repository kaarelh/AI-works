"""Validated trajectory tubes for a moving clock and physical time."""
import numpy as np
from heat import R, Series, symmetric, ORDER, need
from terms import fields, cases
from seed import barriers, threshold
from reference import path

points = np.linspace(-1,1,ORDER+1)
fit = np.linalg.inv(np.polynomial.polynomial.polyvander(points, ORDER))
# The first weight sets the growing clock.


def center(rule,sol, left, right, early):
    half,mid = (right-left)/2,(right+left)/2
    need(half>0, "nonempty slab")
    data = sol(float(mid)+float(half)*points)
    coeff = [[R(float(a)) for a in row] for row in data@fit.T]
    if early:
        coeff.insert(0, [mid,half])
    def eval_at(x):
        s=[];v=[]
        for row in coeff:
            a=b=0
            for item in reversed(row):
                b = b*x+a
                a = a*x+item
            s.append(a);v.append(b/half)
        return s,v
    start = eval_at(R(-1))[0]
    end = eval_at(R(1))[0]
    slab,speed=eval_at(R(0,1))
    def residual(u):
        s,v=eval_at(Series([u,R(1)]))
        f=fields(rule,s)
        k=f[0] if early else 1
        return [a-b*k for a,b in zip(f,v)]
    central = residual(R(0))
    rest = residual(R(0,1))
    need(all(y.prec > ORDER for y in central+rest), 'jet precision')
    errors=[(sum(abs(y[i]) for i in range(ORDER))+abs(r[ORDER])).upper()
            for y,r in zip(central,rest)]
    return start,end,slab,speed,errors


class Refine(Exception):
    pass


def scaled_step(rule, sol, l, r, previous):
    idx=range(1,len(previous))
    n=len(idx)
    p,end,x,speed,error = center(rule,sol,l,r,True)
    initial = [abs(previous[j]-p[j]).upper() for j in idx]
    h = r-l
    pad = [2*z+R("1e-12") for z in initial]
    for _ in range(5):
        state = list(x)
        for i,j in enumerate(idx):
            state[j]+=symmetric(pad[i])
        V,J=fields(rule,state,True)
        if not V[0]>0: raise Refine("bad clock")
        scale=1/V[0]
        M = [[(J[i][j]-speed[i]*J[0][j])*scale for j in idx] for i in idx]
        d = [(error[i]*scale).upper() for i in idx]
        c = [M[i][i].upper() for i in range(n)]
        B = [[abs(z).upper() if i!=j else R(0) for j,z in enumerate(row)]
             for i,row in enumerate(M)]
        e = [(h*z).exp() for z in c]
        A = [(h*z).expm1()/z if not z.contains(0) else h*(h*z).exp().upper() for z in c]
        base = [e[i]*initial[i]+A[i]*d[i] for i in range(n)]
        C = [[A[i]*B[i][j] for j in range(n)] for i in range(n)]
        # Untrusted floating point guess of upper bounds for the tube.
        u = np.array(list(map(float,initial)))
        mat = np.array(C,dtype=float)
        b = np.array(list(map(float,base)))
        guess = u.copy()
        for step in range(15):
            guess = np.maximum(u,b+mat@guess)
        if not max(guess)<.001: raise Refine("wide tube")
        Rmax = [R(float(z))*R("1.00001")+R("1e-18") for z in guess]
        if not all(pad[i]>Rmax[i] for i in range(n)):
            pad=[z*2 for z in Rmax]
            continue
        final = [(base[i]+sum(C[i][j]*Rmax[j] for j in range(n))).upper() for i in range(n)]
        if not all(initial[i]<Rmax[i] and final[i]<Rmax[i] for i in range(n)):
            raise Refine("comparison failed")
        for i,j in enumerate(idx): end[j]+=symmetric(final[i])
        return end
    raise Refine("pad")


def first(rule, sol, label=False):
    prev = barriers(rule)
    t=threshold
    h=t/128
    count=0
    while True:
        done = not (t+h).upper()<R("0.7")
        u=R("0.7") if done else (t+h).mid()
        try:
            prev=scaled_step(rule,sol,t,u,prev)
        except Refine as exc:
            h/=2
            if not h>R("1e-8"):
                print(t,h,prev,exc)
                raise
            continue
        if label and count%50==0:
            print(rule,count,float(t),float(h),[float(y.rad()) for y in prev])
        count+=1
        if done: break
        t=u
        h=(h*R("1.04")).mid()
        if h>R("0.0009"): h=R("0.0009")
    need(max(y.rad() for y in prev)<R("0.00001"), "early box")
    print(rule, "verified growing clock through x=0.7",flush=True)
    return prev


def weights(rule):
    return (*cases[rule],1,1)


def length(rule,x):
    return sum(w*abs(y).upper()**2 for w,y in zip(weights(rule),x)).sqrt().upper()


def curvature(rule,J):
    n=len(J)
    weights0=weights(rule)
    S = [[x*(R(weights0[i])/weights0[j]).sqrt() for j,x in enumerate(row)]
         for i,row in enumerate(J)]
    mid=[[S[min(i,j)][max(i,j)].mid() for j in range(n)] for i in range(n)]
    err=max(sum(float(abs(v-m).upper()) for v,m in zip(row,mm)) for row,mm in zip(S,mid))
    radius=R(err)*R("1.00001")+R("1e-20")
    for row,mm in zip(S,mid):
        need(sum(abs(v-m).upper() for v,m in zip(row,mm))<radius, "row sum")
    # Use a proposed eigenvalue bound only after certifying it by LDL pivots.
    lam=R(float(np.linalg.eigvalsh(np.array(mid,dtype=float))[-1]))+R("1e-10")
    M=[[(lam if i==j else 0)-z for j,z in enumerate(row)] for i,row in enumerate(mid)]
    for j in range(n):
        need(M[j][j]>0,"positive pivot")
        for i in range(j+1,n):
            for k in range(j+1,n):
                M[i][k]-=M[i][j]*M[j][k]/M[j][j]
    return (lam+radius).upper(),radius


def physical_step(rule,sol,l,r,previous,rad):
    p,end,x,speed,error=center(rule,sol,l,r,False)
    h=r-l
    start=rad+length(rule,[a-b for a,b in zip(previous,p)])
    defect=length(rule,error)
    if not defect < R("3e-8"):
        raise Refine("defect")
    pad=(start*R("1.25")+h*defect+R("1e-9")).upper()
    _,jac=fields(rule,[y+symmetric(pad) for y in x],True)
    L,uncertainty=curvature(rule,jac)
    if not uncertainty<R("0.006"):
        raise Refine("curvature")
    final=((h*L).exp()*start+((h*L).expm1()/L if not L.contains(0)
                                   else h*(h*L).exp().upper())*defect).upper()
    if not (start<pad and final<pad): raise Refine("pad")
    return end,final


def second(rule,sol,box,label=False):
    output = list(map(lambda x:x.mid(),box))
    rad = length(rule,[a-b for a,b in zip(box,output)])
    t=R(0)
    h=R("0.02")
    stop=R(200 if rule=="H" else 120)
    count=0
    while True:
        done = not (t+h).upper()<stop
        u=stop if done else (t+h).mid()
        try:
            output,rad=physical_step(rule,sol,t,u,output,rad)
        except Refine as exc:
            h/=2
            if not h>R("1e-5"):
                print(t,h,output,rad,exc)
                raise
            continue
        if label and count%100==0:
            print(rule,"late",count,float(t),float(h),float(rad),flush=True)
        count+=1
        if done: break
        t=u
        h=(h*R("1.02")).mid()
        if h>R(2):h=R(2)
    need(rad<R("0.00001"),"final tube")
    print(rule, "verified physical time through",int(float(stop)),flush=True)
    return output,rad
