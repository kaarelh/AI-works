# A one-dimensional criterion for learning at equal width

[Paper](paper.pdf) · [The main theorem](source/intro.tex) · [Examples](source/examples.tex) · [Changing the sample size](source/coding.tex) · [Checks](verification/check.py)

Take independent fair bits $X$ and any signed Boolean rule $f$. A fully connected tanh network receives one final label per example. In the large-step regime below, both hidden layers change by order one. **Whether the network learns the values of the labels depends only on the distribution of one number**, the signed linear vote.

## The two tests

For $n=\lceil d^{3/2}\rceil$ examples, let $p=\mathbb E[X f(X)]$ and $\gamma=\sqrt{n/d}$. Put

$$
R=\gamma f(X)p^\top X,\qquad B_*^2=\mathbb E[R^2].
$$

Let $N$ be an independent standard normal and $T$ any diverging deadline at most $d^{1/100}$. Vanishing test mean squared error at $T$, or at the best step through $T$, is equivalent to the following two conditions together.

1. **Separability after noise.** The total variation distance between the laws of $R+N$ and $-R+N$ tends to one. Equivalently, an odd function of $\gamma p^\top X+N$ can recover $f(X)$ with vanishing error.
2. **Correct sign for strong signals.** On every subsequence where $B_*^2\ge c\log T$ for some fixed $c>0$, the probability that $R\le0$ tends to zero.

If $B_*^2=o(\log T)$, the first test alone suffices. In fact, the [terminal test error](source/risk.tex) approaches the minimum squared error of an odd predictor from that noisy linear vote. When $B_*^2\ge c\log T$, the two tests reduce to $R\to+\infty$ in probability. Only $X$ is given to the trained network. The noisy scalar is part of the characterization.

[Other sample sizes](source/window.tex) work too. Fix $0<\tau<1$. If $d^{1+\tau/2}\le n\le d^{2-\tau/2}$, use the same definitions with this $n$ and any diverging $T\le d^{\tau/100}$.

## Learning a perturbation of parity

Take three-bit parity, switching to majority of those same three bits on a fraction $2B/\gamma$ of inputs selected by the remaining bits, up to rounding. For $B\to\infty$ with $B=o(\gamma)$, the linear vote has the wrong sign on nearly three quarters of inputs. Its magnitude distinguishes the two cases. The network learns **exactly when $B^2=o(\log T)$**.

For a fixed admissible polynomial deadline, $B=(\log d)^{0.49}$ works. The same width, rate and deadline with $d^2$ examples instead give test MSE tending to $3/4$ from step two onward. Increasing $B$ to $\sqrt{\log d}$ also prevents strong learning at the smaller sample size. With no perturbation the signal vanishes and exact parity fails.

The [general construction](source/coding.tex) applies to any fixed odd rule with all linear coefficients zero. A small set of deliberately chosen exceptions tells the learner which bits matter.

## Model and proof

Two equally wide tanh layers have no biases. The first matrix has independent Gaussian entries of variance $1/d$. The second matrix has independent standard Gaussian entries and an explicit factor $1/\sqrt m$ at width $m$. The readout entries are independent standard Gaussians, with a factor $1/(mL)$ on the output and $L=m^{300}$. Every parameter takes the same step $mL^2$ on the average half squared loss on the reused sample. The theorem requires sufficiently large polynomial width. The very small initial output and very large step drive both layers into saturation on the first update.

- [The Gaussian comparison](../overlap-fluctuations/) accounts for using the same matrix in both directions. Two [covariance contributions](source/covariance.tex) then cancel to high accuracy.
- [Gaussian interpolation](source/scores.tex) and the [sample calculation](source/transfer.tex) reduce the problem to a single noisy vote with random features.
- [Saturation](source/transition.tex) limits the shape of a predictor at high signal. At lower signal an [explicit readout](source/approximation.tex) can approximate nonlinear odd functions of the vote.
- [The final argument](source/longer.tex) uses the [scalar lower bound](../linear-margin/) and a [generalization estimate by deletion](../weak-vote/). It also gives the strong-signal obstruction at any polynomial deadline with sufficiently large width.

Run `bash build.sh` to rebuild the PDF and `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy to reproduce the [finite checks](verification/check.txt). The proof is analytic and has no Lean formalization.
