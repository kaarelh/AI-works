# What deep networks learn in a vanishing training time

[Paper](paper.pdf) · [Theorem and example](source/paper.tex) · [Taylor coefficients](source/jets.tex) · [Matrix reuse](source/memory.tex) · [Readout spans](source/span.tex) · [Moment separation](source/delay.tex) · [Tree approximation](source/trees.tex) · [Finite training](source/stability.tex) · [Fitting](source/fit.tex)

**What can a deep network recover in a very short time, if a linear readout can amplify small features by any fixed power of inverse time?** For a fully connected tanh network with any fixed number of hidden layers at least two, we obtain an exact criterion on uniform independent input signs. The labels can be bounded real numbers, including balanced Boolean signs. Initialization uses independent Gaussians at fan-in variance. There is one scalar output and no output bias.

Run simultaneous gradient flow on squared loss for time $\tau$, or split it into any sufficiently large number of equal gradient steps. All parameters train at the same normalized rate. The best attainable test RMS as $\tau$ shrinks is the best approximation error by polynomials in the following scores, with bounded expression size and coefficients for each tolerance.

1. Start with the best affine predictor of the label.
2. Multiply earlier scores, optionally multiply by the label, and take another best affine predictor.
3. Repeat any fixed number of times.

The result holds on every hidden layer from the second onward. It also bounds what the first layer can do. For a readout of norm $O(\tau^{-q})$, forests with at most $q$ nodes give a lower bound. For the target $Y=x_1+x_1x_2+\cdots+x_{k-1}x_k$, the exact exponent needed for arbitrary accuracy is $2k-1$.

The same sample is reused throughout. At each fixed time and tolerance, linear sample size suffices and there is no upper bound on width or step count. To realize the result by continued training, the readout keeps its rate and the hidden layers slow by a positive power of $\tau$. A single common rate through a long fit remains open. Width and sample multipliers can depend badly on time and tolerance.

The proof combines the [Gaussian comparison](../fan-in-trees/) and the [scalar-label framework](../direct-trees/) with finite Taylor expansions. It tracks the transpose contributions from every repeated matrix use, then combines four different orders to separate two kinds of moments. A stability argument handles arbitrarily fine empirical training, including continuous flow.

Run `bash build.sh` with pdfLaTeX. Run `python3 verification/check.py` with Python 3 and NumPy for [finite checks](verification/check.py) of the coefficient cancellations, the cost hierarchy, the variance contribution, the transpose correction and Taylor errors in finite networks. See [recorded output](verification/check.txt). The checks do not verify the limit arguments. There is no Lean formalization.
