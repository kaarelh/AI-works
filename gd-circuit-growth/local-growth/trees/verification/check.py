"""Check the rooted-tree weights and the cancellation of two paths."""
from fractions import Fraction as F
from itertools import permutations
from math import factorial, prod

# Parent indices in a rooted tree. Each child must precede its parent.
parent=[None,0,0,1,1,2,2]
def size(i):
    return 1+sum(size(j) for j,p in enumerate(parent) if p==i)
valid=sum(all(perm.index(i)<perm.index(p) for i,p in enumerate(parent) if p is not None)
          for perm in permutations(range(len(parent))))
ratio=F(valid,factorial(len(parent)))
assert ratio==F(1,prod(size(i) for i in range(len(parent))))
print("Admissible order fraction for a balanced seven-node tree",ratio)

# c_i[n+1] is the coefficient of t^(n+1) in a solution of the tree recursion.
def solve(s):
    c=[[F(0) for j in range(10)] for i in range(5)]
    for n in range(9):
        for i in range(4):
            c[i][n+1]=F(int(n==0),n+1)
        for edge,b in [((0,1,4),1),((2,3,4),s)]:
            for i in edge:
                u,v=[j for j in edge if j!=i]
                c[i][n+1]+=b*sum(c[u][j]*c[v][n-j] for j in range(n+1))/(n+1)
    return c
assert solve(1)[4][3]==F(2,3)
assert all(t==0 for t in solve(-1)[4])
print("Two cubic paths to bit five, leading coefficient",solve(1)[4][3])
print("With opposite signs all computed coefficients cancel.")
