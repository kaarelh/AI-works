"""Ball arithmetic certificate for the small projected tanh flow.

Requires python-flint==0.8.0, Python >=3.10. Run with ordinary Python.
Every comparison is an interval comparison. All grids are rational.
"""
from math import comb, factorial as fac
from flint import arb as R, acb as C, arb_poly as Poly, ctx
import sys
ctx.prec = 192

MAXK = 7
ORDER = 14
PER = 96
RES = 64
FREQ = 2560
ONE = R(1)
ZERO = R(0)
PI = R.pi()


def check(ok, reason):
    if not ok:
        raise ArithmeticError(reason)


def powers(x, n):
    a = [x**0]
    for _ in range(n):
        a.append(a[-1]*x)
    return a


def table(u, max_l, nodes):
    """M_l(y,u)=E tanh^(l)(y + sqrt(u) G), y=node/RES."""
    step = 2*PI/PER
    N = PER*RES
    check(max(nodes) <= 23*RES and 0 <= min(nodes), 'spatial grid')
    check(u >= 0 and u <= R(9)/8, 'variance')
    check(max_l <= 48 and step*FREQ > 165 and FREQ < N, 'frequency grid')
    # Periodized spatial derivative, integrated once from y=0.
    # Fourier tail past t=165 bounded by 4 sum dt t^l exp(-1.5 t).
    # Logarithmic derivative on this tail is at most -1.
    result = {i: [] for i in nodes}
    freq = [step*j for j in range(1, FREQ+1)]
    amp = [step*(-u*t*t/2).exp()/(PI*t/2).sinh() for t in freq]
    for l in range(max_l+1):
        tail = 4*R(165)**l*(-R(3)*165/2).exp()
        alias = 10000*fac(l)*(-R(2)*(PER-23)).exp()
        err = R(0, alias+tail)
        out = C.dft([0]+amp+[0]*(N-1-FREQ))
        for i, val in result.items():
            z = out[i]
            value = (-z.imag, z.real, z.imag, -z.real)[l % 4]
            if l == 0:
                value += 2*R(i)/(RES*PER)
            if l == 1:
                value += R(2)/PER
            val.append(value+err)
        amp = [v*t for v,t in zip(amp,freq)]
    return result


def coeff(k,j,v):
    """Weight of positive sum v in the parity-j projection,
    including its reflected partner."""
    h = (v+k)//2
    return R(sum((-1)**(j-i)*comb(j,i)*comb(k-j,h-i)
                 for i in range(j+1) if 0 <= h-i <= k-j))/2**(k-1)


def derivative_bound(l, ulo):
    bound = 4*R(fac(l))/(R(3)/2)**(l+1)
    if ulo > 0:
        gaussian = (R(fac(l))/ulo**l).sqrt()
        if gaussian < bound:
            bound = gaussian
    return bound


def jet_weights(v, ds, du, ulo, degree, zero=False):
    """Bounds on a line-segment Taylor remainder.
    At the origin use the separate expansion in s and sqrt(u)."""
    a = [R(v*ds)**i/fac(i) for i in range(degree+2)]
    b = [R(du/2)**i/fac(i) for i in range(degree+2)]
    if zero:
        pairs = [(i,j) for j in range(degree//2+1)
                 for i in range(degree-2*j+1)]
    else:
        pairs = [(i,j) for j in range(degree+1)
                 for i in range(degree-j+1)]
    terms = [(i+(2*degree+1)*j, i+2*j, a[i]*b[j]) for i,j in pairs]
    if zero:
        # Taylor remainder with even expansion order degree+1.
        d = degree+1
        check(d%2 == 0, 'origin Taylor order')
        norm = sum(a[d-2*j]*b[j] for j in range(d//2+1))
        budget = [norm*derivative_bound(l+d, ZERO)
                  for l in range(MAXK+2)]
    else:
        p = degree+1
        budget = [sum(a[p-j]*b[j]*derivative_bound(l+p+j, ulo)
                      for j in range(p+1)) for l in range(MAXK+2)]
    return terms, budget


def jets(vals, weights):
    terms, budget = weights
    out = []
    for l, remainder in enumerate(budget):
        coeffs = [0]*(terms[-1][0]+1)
        for slot, shift, factor in terms:
            coeffs[slot] = factor*vals[l+shift]
        coeffs[0] += R(0, remainder)
        out.append(Poly(coeffs))
    return out


def expressions(k, data, u, du, degree):
    """Return N_r/r, N_s, T_s, T_r/r, T; N=q-T^2."""
    step = 2*degree+1
    U = Poly([u]+[0]*(step-1)+[du])
    Uj = powers(U,k)
    vs = list(range(1,k+1,2))
    def avg(j,l,t=0):
        return sum(data[v][l]*(coeff(k,j,v)*v**t) for v in vs)
    sign = (-1)**(k//2)
    T = avg(k,0)*sign
    Ts = avg(k,1,1)*sign
    Tu = avg(k,2)*sign
    F = -avg(0,3)
    G = -avg(0,2,1)
    for l in range(k-1):
        for j in range((l+1)%2,k-l+1 if l == 0 else k-l-1,2):
            w = R(2*comb(k,j))/fac(l)
            h = avg(j,l)*w
            t = h*Uj[l]
            F -= t*avg(j,l+2)
            if l:
                F -= h*avg(j,l)*Uj[l-1]*l
            G -= t*avg(j,l+1,1)
    return F,G,Ts,Tu,T


def rng(p):
    return p[0]+R(0,sum(abs(v) for v in p.coeffs()[1:]))



def local_range(p,x,h,y,l):
    # powers are stored by slot i+(2*ORDER+1)*j
    # Taylor shift/rescale the two polynomial arguments in turn.
    step=2*ORDER+1
    cs=p.coeffs()
    xp=Poly([x,h])
    yp=Poly([y,l])
    rows=[Poly(cs[j:j+step])(xp).coeffs() for j in range(0,len(cs),step)]
    z=[Poly([row[i] if i < len(row) else 0 for row in rows])(yp)
       for i in range(step)]
    return rng(z[0])+R(0,sum(abs(v) for pol in z[1:] for v in pol.coeffs()))


def cell(k,s,ds,u,du,bucket,debug=False):
    if s==ONE/64 and u==ONE/2048:
        return True # separate corner proof
    F,G,Ts,Tu,T=expressions(k,bucket,u,du,ORDER)
    def good(x=ZERO,h=ONE,y=ZERO,l=ONE,n=0):
        if n==0:
            val=rng
        else:
            val=lambda p:local_range(p,x,h,y,l)
        if s<ONE/4:
            success=val(F)>0 and (u+du < R(9)/8 or val(F)+2*val(T)*val(Tu)>0)
        else:
            c=-val(Tu)/val(Ts)
            success=val(Ts)>0 and val(F)+c*val(G)>0 and k*c>R(11)/5*(s+ds*(x+h))
        if success:return True
        if n>=12:
            if debug:print('Fail',*(v.str(5) for v in (s, u,x,h,y,l,val(F),val(G),val(Ts),val(Tu))))
            return False
        if n%2==0:
            return all(good(x+e*h/2,h/2,y,l,n+1) for e in [-1,1])
        return all(good(x,h,y+e*l/2,l/2,n+1) for e in [-1,1])
    return good()
def grid(u, du, cols, ks, debug=False):
    nums = list(range(1,MAXK+1,2))
    nodes = set(i*v for i in cols for v in nums)
    vals = table(u,2*ORDER+MAXK+1,nodes)
    w = {v:jet_weights(v,ONE/RES,du,u-du,ORDER) for v in nums}
    failures=[]
    for i in cols:
        bucket = {v:jets(vals[i*v],w[v]) for v in nums}
        for k in ks:
            if not cell(k,R(i)/RES,ONE/RES,u,du,bucket,debug):
                failures.append((i,k))
    return failures



def origin(k,deg=31,h=ONE/32,verbose=False):
    d=deg+1
    step=2*d+1
    V=[0,1]
    for i in range(1,d+k+3):
        V.append(-sum(comb(i,j)*V[j]*V[i-j] for j in range(i+1)))
    for l in (d,step*(d//2)):
        bucket={}
        for v in range(1,k+1,2):
            terms, budget=jet_weights(v,h,h*h,ZERO,deg,True)
            bucket[v]=[]
            for j in range(MAXK+2):
                c=Poly([])
                for slot, shift, factor in terms:
                    b,a=divmod(slot,2*deg+1)
                    c[a+step*b]=factor*V[j+shift]
                c[l] += R(0,budget[j])
                bucket[v].append(c)
        F=expressions(k,bucket,ZERO,h*h,d)[0]
        base={(i,k-1-i):F[2*i+step*(k-1-i)] for i in range(k)}
        rem={key:ZERO for key in base}
        for slot,v in enumerate(F.coeffs()):
            b,a=divmod(slot,step)
            if a+2*b<2*k-2:
                check(v.contains(0), 'origin cancellation')
            if a+2*b<=2*k-2 or v>=0:continue
            i=min(k-1,a//2)
            check(b>=k-1-i, 'domination')
            rem[i,k-1-i]+=abs(v)
        if verbose:print(k,l,[(round(float(base[t]),17),round(float(rem[t]/base[t]),6)) for t in base])
        if not all(base[t]>rem[t] for t in base):return False
    return True


def blocks():
    # dyadic mesh in variance
    for j in range(16):
        yield R(2*j+1)/2048,ONE/2048
    for l in range(6,0,-1):
        for j in range(16):
            yield R(33+2*j)/(32*2**l),ONE/(32*2**l)
    for j in range(2):
        yield R(33+2*j)/32,ONE/32
def band(job):
    global ORDER
    i,cols,ks=job
    ORDER = 17 if i == 1 else 14
    u,du=list(blocks())[i]
    failures=grid(u,du,cols,ks)
    return i,failures
if __name__=='__main__':
    from multiprocessing import Pool
    ks = [5,7]
    for k in ks:
        check(origin(k), ("origin", k))
        print("Corner proved at k =", k, flush=True)
    work = [(i,list(range(1,160,2)),ks) for i in range(len(list(blocks())))]
    with Pool(3) as pool:
        for job,fail in pool.imap(band,work):
            check(not fail, (job, fail))
            if (job+1)%10 == 0: print(job+1, "bands proved", flush=True)
    print("Verified", len(work), "variance bands by 80 signal intervals at k = 5, 7.")
