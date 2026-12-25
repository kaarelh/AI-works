# Learning one bit and missing the rest in a wide tanh network

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Reference dynamics](source/reference.tex) · [Stability proof](source/stability.tex)

Partition all but the first bit into two growing sets. The label is the first bit unless both sets have negative parity, in which case it is flipped. This target depends on every bit, has a linear-size circuit and can be approximated by a polynomial-width tanh network.

A wide two-layer tanh network trained on uniformly random bits learns the predictive bit but misses the exceptions. In the high-width, large-sample regime the best sign error is **one quarter**, and the best mean squared error is **three quarters**, up to vanishing terms. Both layers train at every step. The result permits polynomially many full-batch updates with the same data and adaptive small step sizes.

## The general statement

Suppose subtracting a constant multiple of one input bit from a Boolean target leaves negligible Fourier mass in every fixed degree. Then training tracks the population trajectory for that multiple alone. For a correlation of magnitude ρ, the optimal mean squared error is 1 − ρ² and the optimal sign error is (1 − ρ)/2, up to vanishing terms. There is also a version with a constant in place of the bit.

The proof works even when the hidden weights and readouts change by powers of the dimension. It uses symmetry of the reference task to bound the gradient and Hessian produced by the remaining labels on the whole path. The cumulative residual of the reference task controls how much training can amplify small departures from that path.

## Scope and reproduction

The theorem covers normalized input coordinates with a constant bias bit, and directly trained physical input weights with Gaussian initialization. The permitted step-size range depends on the convention. For every prescribed polynomial training horizon the results hold above polynomial thresholds for width and sample size, without an upper bound on either. Smaller widths, smaller samples, larger steps and online training can behave differently.

Run `bash build.sh` with pdfLaTeX to rebuild the paper. Run `python3 verification/check.py` for the finite checks in [the recorded output](verification/check.txt). The mathematical proofs have no Lean verification.
