# When every direction of a learned projection has balanced labels

[Paper](paper.pdf) · [Criterion and example](source/paper.tex) · [Initial gradient](source/setup.tex) · [Length information](source/boundary.tex) · [Fresh Gaussian fluctuation](source/transfer.tex) · [Training through the deadline](source/upper.tex)

In the two-hidden-layer Gaussian learner of [the first projection paper](../first-projection/), gradient descent first learns the direction of a linear projection of the input. Suppose the projection is never zero but each direction has precisely as many positive as negative labels. Can the residual features still drive learning?

A fraction of order $d^{-\delta}$ of the first-layer neurons sees the length of the projection. This fraction vanishes, yet its contribution to the second update grows with dimension. We prove that the resulting upper signs still depend almost entirely on the direction. The best test mean squared error stays at $1+o(1)$.

This removes the nonzero correlation assumption on the direction from the first projection criterion. For bounded Boolean juntas with nowhere-zero projection, the label must be determined by the direction for strong learning in the stated regimes. This is also sufficient. The polynomial training window applies to a tanh first layer and an arctangent second layer, or tanh throughout when the first signal is quadratic. The output scale depends on the first Fourier degree. [A companion result](../zero-rays/) addresses a class of projections with zeros.

Run `bash build.sh` with pdfLaTeX. The [exact enumeration](verification/check.py) uses only the Python 3.9 standard library. Run `python3 verification/check.py` to reproduce [the output](verification/check.txt). No Lean formalization.
