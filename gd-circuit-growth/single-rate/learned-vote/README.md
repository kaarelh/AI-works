# Learning a weighted vote through all hidden layers at one rate

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [First update](source/first.tex) · [Reusing the Gaussian matrices](source/memory.tex) · [Later updates](source/persistence.tex) · [Gain conditions](source/gains.tex)

For a Boolean label $f$ on independent fair signs, take the population correlations $u_i=\mathbb E[X_i f(X)]$. They define a weighted vote $C(x)=\operatorname{sign}(u^\top x)$. Write $\rho=\mathbb E[fC]$. The learner gets the examples alone.

**Gradient descent learns the best multiple of this vote.** Under the conditions below, the first update makes the bottom layer compute $C$ up to individual neuron orientations. The second transmits the vote through every remaining hidden layer. After $O(\log d)$ updates the prediction is close to $\rho C$ in test root mean square, and stays close through $d^\xi$ steps for some $\xi>0$. The best test mean squared error anywhere in this run is $1-\rho^2+o(1)$. It vanishes exactly when the vote agrees with the label on all but a vanishing fraction of inputs.

A majority of an unknown odd subset of up to $d^{1-\epsilon_1}$ bits is learned to vanishing MSE for suitable parameters and any fixed $\epsilon_1>0$. But even a simple second level of voting can defeat the learner. For majority of three equal-sized majorities on disjoint growing groups it learns a flat majority times a scalar. The limiting MSE is about **0.54**.

## Conditions

There are $H\ge2$ fixed, equally wide, bias-free tanh layers. The first weight matrix has independent Gaussian entries of variance $1/d$. Each later hidden matrix is $U_l/\sqrt m$ with independent Gaussian entries of variance $\sigma^2$ in $U_l$. The output is $a^\top h_H/(m L)$ with standard normal readout initialization. Write $L=d^\alpha$. Every array takes the same step $m\eta L^2$, with fixed $0<\eta<1$, on half the mean squared loss using one reused sample. Equivalently, train the unscaled output average on labels $\pm L$ with step $m\eta$ and divide predictions by $L$.

Assume $0\le b<\alpha<1/2$, $\min_x |u^\top x|\ge d^{-b}$ and $|\rho|$ bounded away from zero. Choose $0<\epsilon<\alpha-b$. Take $n\ge d^{1+2b+\epsilon}$ examples and width $m\ge d^\epsilon$. The following ranges give high-probability guarantees.

| Hidden layers | Additional width conditions |
| --- | --- |
| Two | None |
| Three with $1/2-\alpha<\epsilon/6$ | None |
| Any fixed depth | $m\le d^{2\alpha-\epsilon}$ |
| Any fixed depth with $\alpha>(1+b)/3$ | No upper bound if both $m,n$ exceed sufficiently large polynomial thresholds |

Unit gain $\sigma=1$ is certified through 32 hidden layers. At any fixed depth the proof works for every fixed $0<\sigma\le1/2$, and more generally for all fixed positive gains apart from a possible isolated set. It also works for $\sigma=1+1/\log d$. The conditions ensure that the signals from the reused matrices have nonzero overlap. Some of those overlaps change sign as depth increases.

The [large-width argument](source/large.tex) uses a short description of the first two updates. Most first-layer rows can be recorded with a single sign. For the upper matrices an [estimate of the remaining shift](source/shift.tex) lets us [compare later training](source/entropy.tex) to an adaptive process in which unused Gaussian rows stay independent. This proof uses the [quantitative Gaussian recursion](../gaussian-recursion/), the entropy lemma of [the depth comparison](../all-depth-collapse/) and an idea from [the linear projection paper](../linear-signal/).

## Reproduction

* Run `bash build.sh` for the PDF.
* Run `python3 verification/check.py` with NumPy and SciPy for [finite checks](verification/check.py) of the examples, Gaussian moments and adaptive correction identity, together with independent quadrature for the overlap signs. See the [recorded output](verification/check.txt).
* Run `python3 verification/certify.py` with `python-flint==0.9.0` to reproduce the [unit-gain certificate](verification/certified.txt). The [script](verification/certify.py) uses Arb interval arithmetic. The paper proves the discretization and tail bounds.

The interval certificate concerns the scalar overlaps only. The full proof has no Lean formalization.
