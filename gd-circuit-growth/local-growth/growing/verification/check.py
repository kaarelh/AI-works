"""Exact visibility calculation with 15 bits, represented by bit masks."""
import itertools

q = 3
blocks = [31 << (5*j) for j in range(q)]
seen = {a for a in range(1 << (5*q)) if a.bit_count() <= 3 or
        any((a & ~b).bit_count() <= 2 for b in blocks)}
gates = [{sum(1 << (5*j+i) for i in t) for k in (3, 5)
          for t in itertools.combinations(range(5), k)} for j in range(q)]
assert all(g <= seen for g in gates)
# A product of the three gates has at least three bits in each block.
residual = {a | b | c for a, b, c in itertools.product(*gates)}
assert not (residual & seen)
print("observed Fourier coordinates", len(seen))
print("product coordinates", len(residual), "observed", len(residual & seen))
# By contrast, one extra bit next to a block is visible.
assert (blocks[0] | 32) in seen
