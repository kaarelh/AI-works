# A variational proof of the linear Paulsen bound

Hugo Eberhard and Kaarel Hänni

**[Paper (PDF)](paper-projection/linear-paulsen-projection.pdf)** · [LaTeX source](paper-projection/linear-paulsen-projection.tex) · [Lean 4 proofs](lean39/) · [Proof map](lean39/CORRESPONDENCE.md)

The [paper](paper-projection/) reduces the Paulsen problem to finding a nearby orthogonal projection with a prescribed diagonal. The proof minimizes an objective that balances diagonal error against distance from the input. A random plane rotation shows that every minimizer has the required diagonal.

The [Lean theorem table](lean39/README.md#theorem-statements) covers all five theorems over the real and complex numbers. The [proof map](lean39/CORRESPONDENCE.md) follows the argument section by section, including the eleven claims. See the [verification instructions](lean39/README.md#verification) to run the checks.
