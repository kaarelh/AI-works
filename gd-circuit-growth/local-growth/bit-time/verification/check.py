"""The scalar clock expansion and the Hermite identities used for the sign."""
from fractions import Fraction as Q
from math import factorial, prod

for q in (Q(0), Q(3, 2), Q(7)):
    # Invert 1+q*y-3*y^2 through y^2.
    ans = [Q(1), -q, q*q+3]
    den = [Q(1), q, -Q(3)]
    assert [sum(ans[i]*den[k-i] for i in range(k+1)) for k in range(3)] == [1, 0, 0]
    coeffs = [ans[i]*Q(2, i+2) for i in range(3)]
    assert coeffs == [1, -2*q/3, (q*q+3)/2]
    print(f"q = {q}. Integrated coefficients {', '.join(map(str,coeffs))}.")

def moment(p):
    return prod(range(p-1, 0, -2)) if p%2 == 0 else 0

# Gaussian moments of G*He_j(G)*G^p.
H = [[1], [0, 1]]
for j in range(1, 19):
    phi = [0]+H[j]
    for index, value in enumerate(H[j-1]):
        phi[index] -= j*value
    H.append(phi)

for j in (3,15,19):
    values = [sum(c*moment(k+1+p) for k,c in enumerate(H[j])) for p in range(j+1)]
    assert values == [0]*(j-1)+[factorial(j),0]
    assert values[j-1] // factorial(j-1) == j
    print(f"j = {j}. First surviving power {j-1}. Coefficient before normalization {j}.")
