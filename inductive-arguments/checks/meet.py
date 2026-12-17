"""An independent meet-in-the-middle count using the full modulus."""
from array import array
from math import isqrt
from divisors import divisors


def check():
    k,L=2310,675675
    # Eratosthenes up to the trial division limit
    top=isqrt(1+k*L)
    b=bytearray([1])*(top+1)
    for d in range(2,isqrt(top)+1):
        if b[d]:
            b[d*d:top+1:d]=bytes((top-d*d)//d+1)
    small=[p for p in range(2,top+1) if b[p]]
    ps=[p for p in (k*d+1 for d in divisors(L))
        if all(p%q!=0 for q in small if q*q<=p)]
    modulus=2*k*L

    def halves(a):
        # Short arrays of residue products allow repeated representatives.
        vals=array('Q',[1])
        for f in a:
            second=array('Q',[(x*f)%modulus for x in vals])
            vals.extend(second)
        return vals

    first=halves(ps[0::2])
    inverse=halves([pow(u,-1,modulus) for u in ps[1::2]])
    freq=array('Q',[0])*(2*L)
    for x in first:
        assert x%k==1
        freq[x//k]+=1
    ans=sum(freq[x//k] for x in inverse)-1
    print("Meet-in-the-middle verification",len(ps),"primes,",ans,"nonempty products")
    assert len(ps)==42 and ans==3523375


if __name__=="__main__":
    check()
