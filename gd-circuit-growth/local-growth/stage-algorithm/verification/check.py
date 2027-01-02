"""Small exact-enumeration checks of the masked sine construction and flattening."""

from itertools import combinations, product
from math import cos, fsum, prod, sin, sqrt, tan


def solve(mat, vals):
    augmented = [row+[v] for row,v in zip(mat,vals)]
    for j in range(len(vals)):
        p = max(range(j,len(vals)),key=lambda i:abs(augmented[i][j]))
        augmented[j],augmented[p] = augmented[p],augmented[j]
        pivot = augmented[j][j]
        augmented[j] = [x/pivot for x in augmented[j]]
        for i in range(len(vals)):
            if i != j:
                augmented[i] = [u-augmented[i][j]*v for u,v in zip(augmented[i],augmented[j])]
    return [row[-1] for row in augmented]


def check(k, d):
    signs = [(-1)**(i//2) for i in range(d)]
    levels = range(1,k+1,2)
    freqs = [0.55+0.57*i for i in range(len(levels))]
    mat = [[(-1)**(j//2)*cos(t/sqrt(d))**d*(sqrt(d)*tan(t/sqrt(d)))**j
            for t in freqs] for j in levels]
    coeffs = solve(mat,[int(j==k) for j in levels])
    scale = 1/fsum(map(abs,coeffs))
    coeffs = [scale*a for a in coeffs]

    cube = list(product([1,-1],repeat=d))
    def value(x):
        z = sum(v*y for v,y in zip(signs,x))/sqrt(d)
        return fsum(a*sin(t*z) for a,t in zip(coeffs,freqs))
    vals = [value(x) for x in cube]
    assert max(map(abs,vals)) <= 1
    def hat(S):
        return fsum(y*prod(x[i] for i in S) for x,y in zip(cube,vals))/len(cube)
    for j in range(k):
        assert all(abs(hat(S))<1e-12 for S in combinations(range(d),j))
    coeff = {S:hat(S) for S in combinations(range(d),k)}
    assert all(abs(w-scale*prod(signs[i] for i in S)*d**(-k/2))<1e-12
               for S,w in coeff.items())
    q = fsum(w*prod(signs[i] for i in S)*d**(-k/2) for S,w in coeff.items())
    assert abs(q-scale*len(coeff)/d**k)<1e-12

    cols = list(combinations(range(d),k-1))
    matrix = [[0 if i in S else coeff[tuple(sorted(S+(i,)))] for S in cols] for i in range(d)]
    gram = [[fsum(x*y for x,y in zip(r,s)) for s in matrix] for r in matrix]
    trace = fsum(gram[i][i] for i in range(d))
    assert abs(trace-k*fsum(a*a for a in coeff.values()))<1e-12
    eigenvalue = fsum(gram[0][j]*signs[0]*signs[j] for j in range(d))
    assert eigenvalue > 0
    assert all(abs(fsum(v*u for v,u in zip(row,signs))-eigenvalue*signs[i])<1e-12
               for i,row in enumerate(gram))
    print(f'd={d}, k={k}: hidden-direction correlation {q:.9g}, Gram eigenvalue {eigenvalue:.9g}')


for k in (3,5,7):
    check(k,10)
