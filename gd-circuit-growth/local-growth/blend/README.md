# Learning hidden votes across Fourier degrees

[Paper](paper.pdf) · [LaTeX source](source/paper.tex) · [Finite checks](verification/check.py) · [Recorded output](verification/check.txt)

A two-hidden-layer tanh network learns weighted votes whose hidden gates mix several polynomial degrees. On each of many disjoint seven-bit blocks, for example, take the majority of the three products

```
x1 x2 x3,    x1 x4 x5,    x2 x6 x7.
```

Then take a majority over the blocks. The network learns this rule from a single sample of `d^(5+ε)` examples for any fixed `ε>0` when the number of blocks grows as a power of the input dimension. The gate locations and voting weights need not be given to the learner. There is also a construction with arbitrary fixed Boolean gates whose outputs are multiplied by parities of fresh bits.

## Guarantee

Theorem 1 treats signs of sums of homogeneous Walsh polynomials on odd levels `k/2 < j ≤ k`. Each polynomial must be spread out in the matrix sense of equation (2). Disjoint blocks with sufficiently small normalized voting weights are one example.

* The inputs are uniform bits. The first tanh layer has width slightly above `d^k`, the second has width one, and a scalar linear readout follows. All parameters start independently Gaussian with variance equal to reciprocal fan-in.
* Full-batch gradient descent trains all entries at the same small fixed step size on one sample of at least `d^(k+ε)` examples. Test mean squared error against the conditional mean tends to zero even under independent label flips at a fixed rate below one half.
* Every predictor in the affine linearization at initialization has test mean squared error against the clean label at least `1−2/π−o(1)` with high probability.

The [single-degree argument](../gates/) controls the signal on one time scale. With several degrees the gradients have different speeds, and even perturbations orthogonal to the signal can be statistically dependent on it. The proof describes this dependence and shows that the faster coefficients are stable as the slower ones move. The learned feature represents the aggregate vote. Identifying individual gates and obtaining a sample bound proportional to circuit size remain open.

Run `./build.sh` with pdfLaTeX to rebuild. Run `python3 verification/check.py` with NumPy to check the hidden gates, an exact contraction example and numerical Gaussian integrals for partial curvature. The asymptotic claims rely on the proof in the paper.
