# Why two hidden layers keep learning after a wide network fits the linear signal

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [The two growth rates](source/unit.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

Train a fully connected tanh network on independent fair bits $X$ with signed labels $f(X)$. The three hidden layers have equal width $m$. Every weight, including the readout, starts as an independent Gaussian of variance reciprocal to fan-in. All entries train simultaneously by gradient descent on half the mean squared error of one reused sample, without biases or output multipliers.

For every target, the learned prediction approaches $u^\top X$, where $u=\mathbb E[Xf(X)]$. **Vanishing test mean squared error is equivalent to agreement with a signed bit except on a vanishing fraction of inputs.** For instance a growing majority has vanishing sign error but limiting mean squared error $1-2/\pi$.

## Why keep training?

Write $M=m/d$, $\mu=\|u\|$ and $\tau$ for the step size times the number of steps. Once $\tau$ diverges the leading prediction has settled. For $\mu$ bounded below, sustained growth in the middle matrix $V$ and the last hidden matrix $U$ becomes visible on the clock $s=\mu^2\tau/M$. As $s$ diverges,

- $V$ grows as $s^{1/4}$ and $U$ as $s^{1/8}$ in operator norm. The paper gives formulas for both changes **at each late step**.
- The last hidden layer amplifies the linear signal by order $\sqrt M s^{3/8}$, versus at most order $\sqrt M$ in every orthogonal direction. Individual neurons still move little.
- Undo any fixed positive fraction of the most recent training in just one matrix, keeping all other hidden weights and choosing the best possible new readout. The increase in test error is at least of order $1/(M\sqrt s)$ for $V$ and $1/(Ms^{3/4})$ for $U$.

More precisely, [Theorem 2](source/paper.tex) gives the test mean squared error as

$$
1-\mu^2+\frac{\mu^2}{M}
\left(\alpha_1+\frac{\sqrt{\alpha_2}}{2\sqrt{s}}
+\frac{\sqrt{\alpha_3}}{12\alpha_2^{1/4}s^{3/4}}+o(s^{-3/4})\right).
$$

The constants come from the Gaussian regressions of the three activations. For tanh they are about 0.07473, 0.03073 and 0.01650. The gains matter in the smaller terms of the error.

## Regime and reproduction

For fixed $\epsilon,\gamma>0$, take polynomial sample size $n\ge d^{1+\epsilon}$, step $\eta=d^{-\gamma}$ and width $m=\lceil d^{1+\beta}\rceil$ for sufficiently small fixed $\beta>0$. The paper covers elapsed times through $M^{1+\kappa}$ for a small fixed $\kappa>0$. It uses the [matrix comparison theorem](../projection/).

Run `bash build.sh` to build the PDF. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy to check the energy derivatives, identities after both changes of clock and the three-term asymptotic formula in a finite matrix example. The calculation uses the reduced differential equations.
