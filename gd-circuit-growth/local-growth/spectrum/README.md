# Equal Fourier weights, different learning curves

[Paper](paper.pdf) · [Source](source/paper.tex) · [Exact checks](verification/check.py)

The two deterministic Boolean labels have exactly the same Fourier weight at every degree. Their noise stability curves agree. Every permutation- and sign-invariant linear smoother has the same expected squared error on them, at every sample size. Yet gradient descent on one label achieves a constant gain by the first discovery time, and on the other it achieves no constant gain throughout any fixed multiple of that time.

The construction matches the total squared correlations while changing their arrangement. At the first nonzero degree, one label concentrates its weight on one large term and a small correction. The other spreads it over many disjoint parities. The [wider-network theorem](../wider/) distinguishes the two using the maximum of the correlation polynomial on the unit sphere. Both labels use additional address bits to obtain the exact identities. The separation concerns the first gain in squared error. Later learning and sign accuracy are separate questions.

Run `bash build.sh` for the PDF and `python3 verification/check.py` for exact enumeration of small majority tables, coefficient decompositions and address characters.
