"""Rational checks of the numerical relaxations in the two-line theorem."""
from fractions import Fraction as F
from math import factorial
f = F
eta_scale = f(1,65536)
variation = 129 * eta_scale
assert variation < f(1,256)
# K ≥ 1. Scale weight projections by sqrt(K)/b0.
assert (f('.34')+f(1,200))**2 < f(1,8) < (f('.37')-f(1,200))**2
cross = f('.02')
assert f('.34')-cross*f('.37') >= f('.30')
# Upper energy e^V ≤ 1/(1-V).
assert (1+2*129)/(1-variation) <= 300
assert 2*cross/(1-cross**2) <= f('.05')
assert 1/(1-max(cross,f('.05'))) <= 2
assert 3*4/(1-cross**2) <= 27
assert 27*(1+variation) <= 54
assert f(54)/(1-108*variation) <= 100
assert 1+100*variation <= f('1.2')
assert f('.9')**2*f('1.2') <= 1
assert f('1.2')*f(1,8)**2 < 1
assert f(60000*5,8*2048**2) < f(1,32)
assert eta_scale*2048 <= f('.37')
assert f('.30')-cross*f('.37') > 0
assert (1-cross**2)*f('.9')/2 >= f('.44')
assert f('.44')*eta_scale < f('.01')
# For 0 ≤ u ≤ .01, log(1+u) ≥ u/(1+u) ≥ .99u.
assert 1/(1+f('.01')) >= f('.99')
assert f('.30')**2/2 >= f('.04')
assert 2*f('.99')*f('.44') >= f('.8')
assert f(31,32)*f('.04')*f(8,5) >= f('.06')
exponent = f('.8')*3*128/32
assert f('.06')*sum(exponent**i/factorial(i) for i in range(14)) > 300
# Switch by repeated online presentation, K ≥ 64.
assert f('.5') + eta_scale <= f('.51')
assert f(5,4)/(1-f('.51')/8)**2 < f('1.2')**2
assert f(1,3)*f('1.2')*(f('.37')+f('.51')*f('1.2'))*f(8,5) < 1
assert 1-f('.51')*f('.37')/64 >= f('.9')
assert f('.5')*f('.9') > f('.37')
print('All rational relaxations passed.')
