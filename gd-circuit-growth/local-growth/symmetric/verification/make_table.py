"""Enclose the Gaussian heat derivatives used by the interval checker."""
from math import factorial
from flint import arb as R, acb as C, ctx
ctx.prec = 144
# Period 128, 32 nodes per unit, positive frequencies up to #2047.
period = 128
nodes = 4096
max_j = 2047
step = 2*R.pi()/period
if not step*max_j > 100:
    raise ArithmeticError("frequency")
freq = [step*j for j in range(1,max_j+1)]
base = [step/(R.pi()*t/2).sinh() for t in freq]
cutoffs = [4*R(100)**k*R(-150).exp() +
           100000*factorial(k)*R(-2*(period-40)).exp()
           for k in range(12)]
def table(row):
    w=R(row)/128
    amp=[b*(-w*t*t/2).exp() for b,t in zip(base,freq)]
    n=32*(40 if row==0 else 10)+1
    for k in range(12):
        out=C.dft([0]+amp+[0]*(nodes-1-max_j))
        for i in range(n):
            z=out[i]
            val=(-z.imag,z.real,z.imag,-z.real)[k%4]
            if k==0:
                val+=2*R(i)/(32*period)
            if k==1:
                val+=R(2)/period
            val+=R(0,cutoffs[k])
            # Store any certified enclosing interval with dyadic endpoints.
            v=(val*2**40+R("0.5")).floor().unique_fmpz()
            if v is None:
                v=(val*2**40).mid().floor().unique_fmpz()
            if v is None or not abs(val*2**40-v)<2:
                raise ArithmeticError("rounding")
            print(int(v))
        amp=[b*t for b,t in zip(amp,freq)]
for j in range(129):
    table(j)
