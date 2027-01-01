# What if the first direction carries no label information?

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Length-sensitive rows](source/boundary.tex) · [Gaussian variation](source/derivative.tex) · [Matrix updates](source/shift.tex) · [Later training](source/persistence.tex)

A Boolean label can be perfectly balanced within every direction learned by the first update of a deep network. This happens in the [21-bit example](../ray-cancellation/verification/check.py). A small set of bottom neurons can still distinguish different lengths along a direction. Their signals are strong enough to change all the upper layers.

For Gaussian tanh networks with at least three hidden layers we prove that the best test mean squared error still stays at $1+o(1)$ in the polynomial window of the [finite direction test](../finite-directions/). The proof computes the leading response by differentiating the upper network in those sparse bottom directions. The resulting updates saturate upper neurons to signs that depend on the direction.

Together with the [two-hidden-layer calculation](../ray-cancellation/), this removes the hypothesis of nonzero signed mass on at least one direction from the strong learning characterization. The other assumptions remain, including a bounded number of relevant bits, first nonzero degree at least two and a first projection that never vanishes. The model trains all parameters at a common rate on squared loss with a reused sample.

The proof uses the [quantitative Gaussian recursion](../gaussian-recursion/) and the [entropy comparison](../all-depth-collapse/). Run `bash build.sh` with pdfLaTeX to rebuild. The [numerical checks](verification/check.py) test the signed derivative formulas on a finite four-layer upper network. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` to reproduce the [output](verification/check.txt). No Lean formalization.
