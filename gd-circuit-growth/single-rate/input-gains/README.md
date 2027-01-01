# A Fourier support test for gradient descent after small input rescalings

[Paper](paper.pdf) · [Setup and theorem](source/paper.tex) · [Sign encoding](source/encoding.tex) · [Direction gaps](source/direction.tex) · [Bottom layer](source/bottom.tex) · [Upper layer](source/upper.tex) · [Readout fit](source/fit.tex)

A Boolean rule depends on a fixed number of unknown input bits. Suppose its first nonzero Fourier degree is at least two. **Mark every bit appearing in any nonzero coefficient of that first degree. Gradient descent learns the rule precisely when every relevant bit is marked.**

This test holds for a specific learner and training window. Draw one random scale per input coordinate before training. The maximum change in scale may tend to zero. Train a two-hidden-layer tanh network with ordinary independent Gaussian initialization, equal widths, a common rate on squared loss and one reused training sample. The global output scale is chosen using the first degree. The number of updates is polynomial in dimension. The effective readout time grows only as a power of log dimension.

The proof tracks the effect of changing input units on [the first learned projection](../first-projection/). Small gains can break all ties that involve a marked bit. In [a seven-bit example](../zero-rays/) they change the best test mean squared error in this window from $1+o(1)$ to $o(1)$.

Appending two random signs and multiplying the label by their product gives the same test for arbitrary first degrees. Undo the signs at prediction time. This extra encoding changes the learning problem. The paper also gives a separate criterion with that sign encoding when all input scales are equal.

Run `bash build.sh` with pdfLaTeX. The [exact checks](verification/check.py) compare projections on several truth tables, including a signed encoding of majority. Run `python3 verification/check.py` to reproduce [the output](verification/check.txt). No Lean formalization.
