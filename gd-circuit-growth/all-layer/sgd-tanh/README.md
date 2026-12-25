# Which Boolean functions can a wide network learn by stochastic gradient descent?

[Paper (PDF)](paper.pdf) · [LaTeX source](source/paper.tex) · [Build script](build.sh)

Both layers of a Gaussian-initialized tanh network train on fresh examples for polynomially many steps. Training uses logistic loss. Labels may be flipped independently with any fixed probability below one half.

- **A criterion for arbitrary Boolean functions.** Give each example an independent random weight within a small interval around one. The interval can shrink as any inverse power of the dimension. Vanishing sign error at all sufficiently large widths is equivalent to a correlation test with a relative entropy cost. The test uses a single Gaussian neuron's responses to proposed update sequences. Evaluating it can be expensive.
- **A Fourier obstruction.** When the sum of squared learning rates divided by minibatch sizes is sufficiently small, a target with superpolynomially little Fourier weight at every fixed degree cannot be learned. For parities the exact condition in this regime is bounded degree.
- **A speedup from learning features.** With a fixed positive label flip rate, a signed dictator reaches near-optimal logistic risk in order $\sqrt d\log d$ units of accumulated step size. Its initial linearization needs at least order $d$ time for a fixed improvement. The speedup and bounded-degree parity results also allow completely ordinary equal-weight SGD. The comparison concerns time and logistic risk. It gives no speedup in sample count or the time needed to get the signs alone.

## Verification and reproduction

The [finite checks](verification/check.py) enumerate small path laws to check the entropy and margin identities, check the coupling of logistic update intervals, compute exact Walsh coefficients of overlap powers, and test the one-bit growth calculation. They test parts of the argument and do not prove the asymptotic theorems. [Recorded output](verification/check.txt) is included.

Run <code>python3 verification/check.py</code> with Python 3.9+ and <code>./build.sh</code> to rebuild the PDF with pdfLaTeX.
