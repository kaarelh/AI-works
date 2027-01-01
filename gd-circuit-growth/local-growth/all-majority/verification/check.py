"""Check all scalar inequalities for the proof of majority convergence.

Python 3.10+, python-flint. Each numerical integration bound includes both
the Fourier discretization error and the continuous interpolation error.
"""
from math import comb
from grid import R,ctx,require,tail_constant
from heat import line,lines


def majority_check():
    for k in range(5,32,2):
        mass=sum(comb(k,j) * abs(k-2*j) for j in range(k+1))
        for degree in [1,3,5]:
            s=sum(sign * comb(degree,a)*comb(k-degree,b)*(-1)**a
                  for a in range(degree+1) for b in range(k-degree+1)
                  for sign in (1 if 2*(a+b)<k else -1,))
            if degree==1:
                require(k*s==mass,"linear")
                prev=s
            else:
                require((k-degree+1)*s==-(degree-2)*prev,"level recurrence")
                prev=s
    print("Fourier coefficients of odd majorities through size 31 checked")


if __name__=="__main__":
    majority_check()
    tail_constant()
    print("Asymptotic derivative error bound checked",flush=True)
    ranges=[0,1/8,1/2,8,9,22]
    for a,b in zip(ranges,ranges[1:]):
        rows=[w for w in lines() if a<w<b]
        counts=[line(w) for w in rows]
        print(f"Variance from {a:g} to {b:g}: {len(rows)} rows, "
              f"{sum(counts)} terminal boxes",flush=True)
    print(f"Variance 9, lower bound on D: {line(9)} terminal boxes")
    print("All enclosures passed")
