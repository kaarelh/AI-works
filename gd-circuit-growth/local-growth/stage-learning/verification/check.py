"""Finite check of the cubic moments and the decoding directions."""
from itertools import combinations, product
from math import sqrt, prod, fsum, comb

h, r = 4, 3
d = 3*h
w = [1/sqrt(h)] * h + [0.0]*(2*h)
u, z, signs = [], [], []
for j in range(r):
    row = [(-1)**((j & i).bit_count()) for i in range(h)]
    s = [(-1)**((j+1)*i + j) for i in range(h)]
    signs.append(s)
    u.append([0.0]*h + [a/sqrt(h) for a in row] + [0.0]*h)
    z.append([0.0]*h + [a/sqrt(2*h) for a in row+s])


def dot(a,b):
    return fsum(x*y for x,y in zip(a,b))


def check(x,y):
    assert abs(x-y) < 1e-11, (x,y)


atoms = [(1/3, w)]
for v in z:
    for e in [-1,1]:
        atoms.append((1/(3*r), [(-a + e*sqrt(3)*b)/2 for a,b in zip(w,v)]))
for weight, v in atoms:
    check(dot(v,v),1)
    t = dot(w,v)
    check(4*t**3-3*t,1)
for i in range(d):
    check(fsum(a*v[i] for a,v in atoms),0)
for i,j in product(range(r),repeat=2):
    check(dot(u[i],u[j]),float(i==j))

# The identities hold for arbitrary c*t and b_star.
ct, b_star = -0.04, -0.03
table = []
for x in product([-1,1],repeat=d):
    S = prod(1+1j*a*b for a,b in zip(w,x)).imag
    C = [prod(1+1j*a*b for a,b in zip(v,x)).real for v in z]
    y = -(b_star+ct/4)*S + (ct/4)*S*(fsum(C)/r-1)
    assert abs(y)<1/2
    table.append((x,y))

moment = {}
for i,j,l in combinations(range(d),3):
    m = fsum(a*v[i]*v[j]*v[l] for a,v in atoms)
    moment[i,j,l] = m
    check(m,w[i]*w[j]*w[l]/4-w[i]*fsum(v[j]*v[l] for v in z)/(4*r))
    observed = fsum(y*x[i]*x[j]*x[l] for x,y in table)/len(table)
    check(observed,ct*m+b_star*w[i]*w[j]*w[l])

for a in range(r):
    for b in range(h):
        coeff = fsum(ct*moment[i,j,2*h+b]*w[i]*u[a][j]
                     for i in range(h) for j in range(h,2*h))
        check(coeff, -ct*signs[a][b]/(8*r*sqrt(h)))

print(f'Checked {len(atoms)} exposed atoms of mean zero.')
print(f'Checked all {comb(d,3)} cubic moments on {len(table)} inputs.')
print(f'Checked {r*h} orthonormal decoding directions.')
