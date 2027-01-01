"""Certified scalar inequalities, using python-flint Arb ball arithmetic."""
from fractions import Fraction
from functools import lru_cache
from math import ceil, factorial
from grid import R, centers, ctx, derivative_bound, require, tail_constant
ctx.prec=96


@lru_cache(None)
def radii(i, n, zw, ww):
    # The first Taylor stage changes variance by at most ww.
    # Each term has two more derivatives and factor dw/2.
    Z=R(zw)
    V=R(ww)/2
    inc=(2*i*i*R(ww)).exp()
    shift=[]
    for p in range(n+1):
        j=(n-p)//2+1
        shift.append(inc*derivative_bound(i,p+2*j)*V**j/factorial(j))
    zerror=[]
    for p in range(8):
        j=n-p+1
        zerror.append(inc*(2*i*Z).exp()*derivative_bound(i,n+1)*Z**j/factorial(j))
    return shift,zerror


class Heat:
    """Local Taylor table, with absolute errors relative to F_i at the center."""
    def __init__(self, val, i, zw, ww, last):
        self.val=val
        self.last=last
        n=len(val)-1
        wwerr,zerr=radii(i,n,zw,ww)
        self.werr=[R(0,v*val[0]) for v in wwerr]
        self.zerr=[R(0,v*val[0]) for v in zerr[:last+1]]
        self.lastw=None

    def __call__(self,z,wlo,whi):
        if self.lastw!=(wlo,whi):
            v=R((wlo+whi)/4,(whi-wlo)/4)
            n=len(self.val)
            tmp=[]
            for i,u in enumerate(self.val):
                a=R(0)
                for j in range((n-i-1)//2,0,-1):
                    a=(a+self.val[i+2*j])*v/j
                tmp.append(u+a+self.werr[i])
            self.lastw=(wlo,whi)
            self.wvals=tmp
        vals=self.wvals
        out=[]
        for i,p in enumerate(self.zerr):
            a=vals[-1]
            for j in range(len(vals)-2,i-1,-1):
                a=vals[j]+a*z/(j+1-i)
            out.append(a+p)
        return out


def check(A,B,w,small,alpha,extra,wbound,initial):
    # F_1=1-m, F_2=E(1-phi)^2
    M=-A[1]
    if wbound:
        # On w=9 check a separate barrier for total prediction variance.
        return B[0]-A[0]**2-9*M**2+9*(R('.095')-M).max(0)**2>R('.07')
    y=-(1+alpha)*A[1]-w*A[3]
    if small:
        # On w<=1/8 check W_w. A neighborhood of (0,0) uses W_ww.
        y1=-2*A[3]-w*A[5]/2
        if B[4]/4-(A[2]**2+A[0]*A[4])/2-y*y1/2>0:
            return True
        if not initial:
            return False
        y2=-3*A[5]/2-w*A[7]/4
        return B[6]/8-(3*A[2]*A[4]+A[0]*A[6])/4-(y1**2+y*y2)/2>0
    W=B[2]/2-A[0]*A[2]-y**2/(4*alpha)
    if not W>0:
        return False
    if not extra:
        return True
    # Pairwise upper barriers for the rate of change of the noise.
    m=(1-A[0]).min(1).max(0)
    nu=B[0]-A[0]**2-w*M**2
    if not 4*w*W>(m*A[0]-nu).min(m*A[0]**2):
        return False
    if w*m*A[2]<=nu:
        return True
    return (w*m*A[2]-nu).max(0)**2<4*w*m**2*W


def certify(a,b,w0,zw,ww,extra=False):
    small=w0<.125
    alpha=R(1 if w0<.5 else '.50' if w0<8 else '.42')
    wbound=w0==9
    if wbound:
        ww=0
    if not wbound:
        for cut in [.125,.5,8,9]:
            require(not (w0-ww<cut<w0+ww), "cut")
    A=Heat(a,1,zw,ww,7 if small else 3)
    B=Heat(b,2,zw,ww,6 if small else 2)
    def walk(zl,zh,wl,wh,k=0):
        z=R((zl+zh)/2,(zh-zl)/2)
        w=R(w0+(wl+wh)/2,(wh-wl)/2)
        if check(A(z,wl,wh),B(z,wl,wh),w,small,alpha,extra,wbound,w0+wl==0):
            return 1
        if k>=28:
            raise ArithmeticError((k,z,w,a[0],b[0]))
        if ww and (zh-zl)<=2*(wh-wl):
            m=(wl+wh)/2
            return walk(zl,zh,wl,m,k+1)+walk(zl,zh,m,wh,k+1)
        m=(zl+zh)/2
        return walk(zl,m,wl,wh,k+1)+walk(m,zh,wl,wh,k+1)
    return walk(-zw,zw,-ww,ww)


def line(w0):
    # Dyadic exact inputs in Python arithmetic.
    small=w0<.125
    dz=.125 if small else .25
    ww=1/256 if small else 1/64
    mx=ceil((6*(w0+ww)+15)/dz)
    order=27 if small else 24
    count=0
    for a,b in centers(w0,mx,order,dz):
        count+=certify(a,b,w0,dz/2,ww,extra=(w0>9))
    return count


def lines():
    return ([j/256 for j in range(1,32,2)] +
            [j/64 for j in range(9,22*64,2)]+[9])


if __name__=="__main__":
    import sys
    from time import time
    tail_constant()
    for w in map(float,sys.argv[1:]):
        t=time()
        n=line(w)
        print("variance",w,"boxes",n,"seconds",round(time()-t,3),flush=True)
