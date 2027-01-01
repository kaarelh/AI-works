# Learning a Boolean rule from the sign of its linear projection

[Paper](paper.pdf) · [Statement](source/paper.tex) · [Two-pattern test](source/test.tex) · [Generic variance theorem](source/generic.tex) · [Sparse coding](source/code.tex) · [Adaptive comparison](source/adaptive.tex)

Take a balanced Boolean rule on a bounded number of hidden bits. Its least-squares linear prediction is $p(x)=\sum_i \mathbb E[X_i f(X)]x_i$. Suppose this prediction has no ties and its sign has nonzero correlation $\mu$ with the label.

In the regime studied here, strong learning by gradient descent is equivalent to **the sign of the linear prediction giving the rule exactly**. More generally the late prediction is $\mu$ times that sign. This holds at one and two hidden layers, and at every larger fixed depth for almost every fixed common Gaussian variance factor of the upper matrices.

At three or more hidden layers the proof allows a possible discrete set of exceptional factors, depending only on depth. The calculation of the test for any given factor, including one, uses only a fixed number of Gaussian variables independent of the Boolean rule. **At three hidden layers the unit factor works** by a separate analytic inequality with [certified integration](source/unit.tex). The [companion paper on unit gain](../unit-linear/) proves that **the unit factor works at every fixed depth** by bounding the contrast uniformly after normalization.

The hidden layers have equal width, all parameters have independent Gaussian initialization, and one common rate trains all layers on squared loss using a reused sample. The global output scale gives a first-update multiplier $D=d^\delta$. The theorem takes $0<\delta<1/2$ for at most two hidden layers and $1/3<\delta<1/2$ otherwise. It holds at all widths and sample sizes independently above polynomial thresholds. The training window contains polynomially many updates with polylogarithmic effective readout time.

This extends the [finite direction test](../finite-directions/) to a regime where the updates are smaller. The [entropy comparison](../all-depth-collapse/) can still control later training if the proof stores the bottom weights only on rows where the first update failed to saturate them.

Run `bash build.sh` with pdfLaTeX to rebuild the paper. The [finite checks](verification/check.py) test the Boolean examples exactly and use NumPy to approximate the integrals. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` to reproduce the [output](verification/check.txt). For the separate rigorous [unit-factor certificate](verification/certify.py), install `python-flint` 0.9 and run `python3 verification/certify.py` to reproduce the [interval bounds](verification/certify.txt). No Lean formalization.
