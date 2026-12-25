# Which symmetric Boolean functions can a large first gradient step reveal?

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Proof of the gradient-descent reduction](../threshold-kernel/paper.pdf) · [Finite checks](verification/check.py) · [Recorded output](verification/check.txt)

A symmetric Boolean label on uniform bits depends only on their sum. In the training regime below, **every balanced symmetric label is strongly learned exactly when it has inverse-polynomial Fourier signal at some bounded degree**. The label can vary arbitrarily between neighboring Hamming levels.

## The general criterion

Let $q_j$ be the correlation of the label with the product of any $j$ bits, so $q_0$ is its mean. For labels whose variance is at least inverse polynomial, strong learning holds exactly when there are fixed $k,L,c>0$ such that at all sufficiently large dimensions

$$
\max_{1\le j\le k} |q_j|(\log d)^{j/2}\ \ge\ \max\left(d^{-L},c|q_0|\right).
$$

The power of the logarithm is sharp. For each fixed positive degree $j$, the paper constructs Boolean labels on both sides of the transition. The general theorem also handles labels approaching constants faster than any inverse polynomial.

The proof builds thresholds of the sum, with location errors as large as order $\sqrt{\log d}$. It averages them to approximate Fourier modes on the Hamming levels. A contour shift bounds the **relative** error in a mode even when the random threshold locations attenuate it by a polynomial factor.

## Scope

The network is a Gaussian-initialized average of tanh neurons with standardized inputs and trainable biases. Full-batch gradient descent uses squared loss and reuses the same sample. Both layers train at every step. In mean-field units the first hidden rate is $d^{h^2}$, the first readout rate is one and the next $\lceil d^h\rceil$ steps use rate one for both layers.

Strong learning means inverse-polynomial test RMS error and failure probability of any prescribed order, for every sufficiently large fixed $h$, at all widths and sample sizes above suitable polynomial thresholds. The proof invokes the [threshold-kernel characterization](../threshold-kernel/) for this schedule. It leaves open other schedules, including bounded rates throughout.

Run `./build.sh` with pdfLaTeX to rebuild. Run `python3 verification/check.py` with `mpmath` installed for finite checks of the gradient expansion, Gaussian contour shift, Fourier inversion and rounding filter. These check examples and algebraic identities. The asymptotic proofs have no Lean verification.
