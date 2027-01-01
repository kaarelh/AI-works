# Which functions are near a random tanh network?

[Paper](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

This paper characterizes all real targets of bounded second norm that a single hidden layer can approximate to vanishing mean squared error near Gaussian initialization. The inputs are independent fair bits, the width $m$ is polynomial in the input dimension $d$, and each hidden row can move through Euclidean distance $\delta=d^{-\beta}$. The readouts can be freely chosen or kept at their initial values up to one common scalar.

**Sharing an input can save a polynomial factor in width.** The table gives sharp thresholds when $\delta=d^{-1/4}$. Here $q$ is proportional to $d$ and variables with different names or indices are distinct bits. The ratio of width to the stated threshold must tend to infinity, and this suffices.

| Target | Threshold |
|---|---|
| $X_1X_2X_3$ | $d^{3/2}$ |
| $X_1\sum_j U_jV_j/\sqrt q$ | $d^2$ |
| $\sum_j U_jV_jW_j/\sqrt q$ | $d^{5/2}$ |

The last two targets have the same degree, number of terms and magnitudes of nonzero Fourier coefficients. The middle one factors into a linear function times a quadratic function.

## The general criterion

Let $p=\max(2,1+d\delta^2)$. Write an approximating polynomial as a sum of products. Each factor has second norm at most one and lives on a positive Fourier level. A product of $r$ factors with levels summing to $l$ is projected onto level $l$, so terms with repeated bits disappear. Multiplying this projected product by $c$ costs $|c|p^{-r/2}$.

The theorem gives an exact criterion. There must be odd polynomials of bounded degree approaching the target in second norm whose total cost on each odd level $l$ is $o(s\sqrt m\,d^{-l/2})$. Here $s=1$ for free readouts and $s=\min(1,\sqrt d\,\delta)$ for the single-scalar convention. A dual formula expresses this cost using moments of a Gaussian polynomial. A simpler Fourier cutoff characterizes Boolean targets under the same squared-error criterion.

The paper also gives a sample bound for constrained empirical risk minimization with clipped outputs. The existence theorem allows choosing weights with full knowledge of the target. It leaves open when gradient descent finds such a representation. For classification by sign, see the [criterion for general Boolean targets](../margin-sign/) and the [Taylor and movement thresholds](../exact-sign/). The latter paper provides a coefficient estimate used in this proof.

## Reproduce

Use `./build.sh` with pdfLaTeX to rebuild the paper. Run `python3 verification/check.py` with Python 3.9 or later for checks of product coefficients, Fourier projection by random signs, a tanh integral and the width exponents in the table. These computations illustrate parts of the proof.
