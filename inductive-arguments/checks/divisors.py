"""A shared base experiment for all divisors of a fixed odd number.

Python 3.10+, standard library only. Primes are verified by trial division.
Counts are exact. The final bounds use fractions, including tail control.
"""
from math import comb, isqrt, prod
from fractions import Fraction
from array import array


def is_prime(n):
    return n>1 and all(n%p for p in range(2,isqrt(n)+1))


def divisors(n):
    return [d for d in range(1,n+1) if n%d == 0]


def count(L,k,ds):
    # Products have form 1+k*t mod 2*k*L. Multiplication by 1+k*d
    # updates t to t*(1+k*d)+d mod 2L. Count distinct subsets.
    assert len(ds) < 64
    m=2*L
    counts=array('Q',[0])*m
    counts[0]=1
    for d in ds:
        a=(1+k*d)%m
        future=counts[:]
        for j,x in enumerate(counts):
            if x:
                future[(j*a+d)%m]+=x
        counts=future
    assert sum(counts)==1<<len(ds)
    return counts[0]-1


def miller_upper(r,m):
    # For the squarefree case. Bound zeta(m-1) by a sum and an integral.
    assert m>=3
    z=sum(Fraction(1,i**(m-1)) for i in range(1,51))+Fraction(1,(m-2)*50**(m-2))
    u=Fraction(1,2**m)
    return r*u*(z-1)+z*sum(comb(r,j)*u**j for j in range(2,r))


if __name__=="__main__":
    k,L=2310,675675
    ds=[d for d in divisors(L) if is_prime(1+k*d)]
    r=len(ds)
    primes=[1+k*d for d in ds]
    print('k,L,r =',k,L,r)
    print('divisor indices =',ds)
    print('primes =',primes)
    print('bits in M =',prod(primes).bit_length())
    special=count(L,k,ds)
    print('special products =',special)
    print('m    Euler-Jacobi lower    strong upper')
    for m in [8,10,12,14,16,18,20]:
        lower=Fraction(special,special+2**m-1)
        upper=miller_upper(r,m)
        print(f'{m:2d}   {float(lower):.12g}       {float(upper):.12g}')
