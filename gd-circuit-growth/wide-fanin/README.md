# What do wide hidden layers keep learning?

[**Main paper**](all-depths/paper.pdf) · [Three layers, step by step](continued-growth/paper.pdf) · [Recovery from instability](stability/paper.pdf) · [Proof checks](verification/)

A fully connected tanh network can keep improving its hidden features long after its prediction is close to the best linear function. In the regime below, **every hidden layer contributes to that improvement**. There is also a simple test for whether the network learns a Boolean rule to vanishing test mean squared error.

## The experiment

The input $X$ consists of $d$ independent fair signs. The label $f(X)$ is any deterministic sign. Take any fixed number of hidden layers $H\ge2$ with the same width $m$. Every entry, including the linear readout, starts as an independent centered Gaussian with variance reciprocal to its fan-in. There are no biases or output multipliers. Full-batch gradient descent trains every entry simultaneously on half the mean squared error of one reused sample, with one fixed step size.

Fix any $\epsilon,\gamma>0$. Use a polynomial sample size $n\ge d^{1+\epsilon}$, rate $\eta=d^{-\gamma}$ and width $m=\lceil d^{1+\beta}\rceil$ for a sufficiently small fixed $\beta>0$ depending on depth, activation, $\epsilon$ and $\gamma$. Write $M=m/d$ and measure elapsed time as the number of steps times $\eta$. Training runs through elapsed time $M^2$, a polynomial number of updates. For instance with $n$ near $d^{3/2}$ there are polynomially more parameters than examples.

## What does the network learn?

Let $u=\mathbb E[Xf(X)]$. At any diverging elapsed time through this deadline, the prediction approaches $u^\top X$ in test mean square. No earlier iterate beats its error by a constant. The [main theorem](all-depths/) gives an equivalence for arbitrary sequences of Boolean rules, including targets that change with dimension.

**The network reaches vanishing test mean squared error if and only if the target agrees with a signed input bit on all but a vanishing fraction of inputs.**

| Target | Limiting test mean squared error |
|---|---|
| A signed bit, with a vanishing fraction of exceptions | $0$ |
| Majority of a growing odd number of bits | $1-2/\pi$ |
| Parity of at least two bits | $1$ |

Majority illustrates the difference between numerical prediction and classification. Its predicted sign is correct with probability tending to one.

## What changes in the hidden layers?

Suppose $\lVert u\rVert$ stays bounded away from zero. The network amplifies that particular input direction and reduces the nonlinear variation that accompanies the prediction. At the deadline, restore just one hidden matrix to its value at any fixed positive fraction of the way through training. Keep all other hidden matrices at their final values. Even if we can choose a new readout that optimizes **population** squared error, the result is worse than the trained network.

| Hidden layer | Final matrix operator norm | Lower bound on the cost of undoing its late updates |
|---|---|---|
| First | $\Theta(M^{1/2})$ | $\Omega(M^{-1})$ |
| Second | $\Theta(M^{1/4})$ | $\Omega(M^{-3/2})$ |
| Third | $\Theta(M^{1/8})$ | $\Omega(M^{-7/4})$ |
| Fourth | $\Theta(M^{1/16})$ | $\Omega(M^{-15/8})$ |

The exponent of the matrix norm halves at each successive layer. Every matrix changes by order its displayed size over this interval, while the change of every individual row tends to zero. The [three-layer analysis](continued-growth/) also gives directions and magnitudes of the individual gradient steps on an earlier polynomial window.

These are improvements in the smaller terms of the error. A well-chosen readout on the initial random features can already recover the leading linear prediction. At [larger widths or longer times](../local-growth/), gradient descent can also learn nonlinear structure and recover individual gates.

## Seven papers

| Paper | Main question |
|---|---|
| [How every hidden layer grows](all-depths/) · [PDF](all-depths/paper.pdf) | Which rules are learned at any fixed depth? How large is the contribution of each layer? |
| [Why two hidden layers keep learning](continued-growth/) · [PDF](continued-growth/paper.pdf) | Can we track the updates at each late step? What are the first three terms beyond the optimal linear error? |
| [Training with two hidden layers](two-layers/) · [PDF](two-layers/paper.pdf) | What changes if we freeze one matrix from the beginning and train the others? |
| [A matrix model for wide Gaussian networks](projection/) · [PDF](projection/paper.pdf) | Why can a problem with one quadratic penalty per layer describe the empirical training trajectory? |
| [Learning above the initial stability threshold](stability/) · [PDF](stability/paper.pdf) | Can the nonlinear network learn at a step size where training its initial linearization on the same sample diverges? |
| [Too few examples](too-few/) · [PDF](too-few/paper.pdf) | When can the network interpolate the sample yet have a positive test error at every step, even on a single bit? |
| [Training three quadratic layers](quadratic/) · [PDF](quadratic/paper.pdf) | What changes with a quadratic activation and width of order $d^8$ or larger? The answer is a cutoff at Fourier degree eight. |

The last three papers change the step size, the relation between width and sample size, or the activation. A characterization needs these choices. For example, with $n$ polynomially below $\sqrt{md}$, polynomially superlinear width and $\eta\le m^{-2}$, the [small-sample theorem](too-few/) gives a positive test error floor for every target throughout training. A [stronger obstruction](../local-growth/sign-floor/) holds at every fixed depth for polynomially fewer examples than neurons and sufficiently small steps. It also rules out vanishing classification error.

These papers are research drafts. The [verification record](verification/) describes the proof reviews, finite checks and build instructions. See also [other equal-width regimes](../comparable-width/) and [other single-rate results](../single-rate/).
