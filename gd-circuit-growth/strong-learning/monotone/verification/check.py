"""Exact finite checks and high-precision determinant examples for the slope paper."""
from fractions import Fraction as Q
from itertools import combinations
from math import comb
from mpmath import mp

mp.dps = 80


def recursive_majority():
    # N[(number of positive bits, tree output)] counts input histories.
    counts = {(0,-1):1, (1,1):1}
    d = 1
    for level in range(1,5):
        partial = {(0,0):1}
        for _ in range(3):
            new = {}
            for (r,b), u in partial.items():
                for (j,s), v in counts.items():
                    key = r+j, b+s
                    new[key] = new.get(key,0) + u*v
            partial = new
        counts = {}
        for (r,b), n in partial.items():
            key = r, 1 if b>0 else -1
            counts[key] = counts.get(key,0)+n
        d *= 3
        total = 2**d
        assert sum(counts.values()) == total
        assert Q(sum((2*j-d)*s*n for (j,s),n in counts.items()),total) == Q(d,2**level)
        b = []
        for j in range(d+1):
            p, q = counts.get((j,1),0), counts.get((j,-1),0)
            assert p+q == comb(d,j)
            b.append(Q(p-q,p+q))
        assert all(x == -y for x,y in zip(b,reversed(b)))
        assert sorted(b)==b
        variance = 1-sum(Q(comb(d,j),total)*c**2 for j,c in enumerate(b))
        floor = 1-sum(Q(comb(d,j),total)*abs(c) for j,c in enumerate(b))
        assert variance >= floor
        print(f"Recursive ternary majority, d={d:2d}, conditional MSE floor {float(variance):.8f}")


def projection_coefficients():
    # On unnormalized positive margins of odd-size majorities.
    for d in range(3,24,2):
        weights = {j: comb(d, (d-j)//2) for j in range(1,d+1,2)}
        def moment(power):
            return sum(w * j**power for j,w in weights.items())
        for l in range(1,len(weights)):
            mat=[[Q(moment(2*i+2*j+2)) for j in range(l)]+[Q(moment(2*i+1))]
                 for i in range(l)]
            for i in range(l):
                lead=mat[i][i]
                assert lead>0
                mat[i]=[x/lead for x in mat[i]]
                for j in range(l):
                    if i != j:
                        factor=mat[j][i]
                        mat[j]=[x-factor*y for x,y in zip(mat[j],mat[i])]
            coeff=[row[-1] for row in mat]
            assert (-1)**(l-1)*coeff[-1]>0
            residual=moment(2*l+1)-sum(c*moment(2*l+2*j+2) for j,c in enumerate(coeff))
            assert (-1)**l*residual>0
    print("Polynomial projection and next residual signs through d=23: passed exactly")


def determinants():
    # Columns are the first three odd monomials, features, derivatives
    # and the endpoint feature. Sample equally-sized independent lists.
    nodes = list(map(mp.mpf, [1,2,3,4,5,6]))
    def val(s,t):
        return mp.erf(t*s/mp.sqrt(2))
    def deriv(s,t):
        return mp.sqrt(2/mp.pi)*s*mp.exp(-(t*s)**2/2)
    a,b=mp.mpf("0.25"),mp.mpf("1.1")
    columns = [[s,s**3,s**5,val(s,a),deriv(s,a),-a*s*s*deriv(s,a),val(s,b),deriv(s,b),1]
               for s in nodes]
    groups = [[0,1,2,8],[0,3,4,5],[3,4,6,7],[0,3,6,8],[0,1,3,4]]
    for group in groups:
        signs=set()
        for rows in combinations(range(len(nodes)),4):
            det=mp.det(mp.matrix([[columns[i][j] for j in group] for i in rows]))
            assert abs(det)>mp.mpf("1e-55")
            signs.add(mp.sign(det))
        assert len(signs)==1
    print("Confluent evaluation determinants on six margins: 75 signs checked numerically")


if __name__=="__main__":
    recursive_majority()
    projection_coefficients()
    determinants()
