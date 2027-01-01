# The slowest first discoveries on hidden pairs of bits

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Finite illustrations](verification/check.py) · [Recorded output](verification/check.txt)

Choose a fixed odd number *k* of unknown pairs of independent fair signs. Every term of the Boolean target's Fourier expansion picks one bit in each pair. Which rules take longest for a wide tanh network to begin learning?

The slowest rules are exactly the normalized real parts of products of *k* complex numbers, each formed from one pair. The first discovery takes **2^(k−1)** times as long as learning a single parity. Its direction is asymptotically uniform on a torus of dimension k − 1. A single winning neuron's input weights and readout sign at this time determine all hidden pairs and the entire rule with high probability, given the promise that the rule belongs to this family. This is a decoding result. For three pairs the [tetrahedron rule](../sparse-sums/) retains positive test mean squared error throughout the first nonlinear stage.

Two timing bounds also hold **without a pairing assumption**. Among all Boolean rules with Fourier support on just level *k*, parity uniquely minimizes discovery time up to signs and placement. At level three the largest possible delay relative to parity is exactly four.

Training uses a single bias-free tanh layer, independent Gaussian fan-in initialization, full-batch gradient descent on one sample with squared loss and a common step size. Fixed independent label noise below one half is allowed. The results use the [first-feature reduction](../first-feature/) and [direction law](../selection/).

## Reproduction

Run `bash build.sh` with pdfLaTeX and `python3 -B verification/check.py` for auxiliary exact checks. The Python standard library suffices. The proof is analytic and does not rely on the computations. It has no Lean formalization.
