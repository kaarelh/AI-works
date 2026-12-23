# Polynomial depth dependence from internal margins on the training set alone

[Paper (PDF)](paper.pdf) · [LaTeX source](source/paper.tex) · [Small-scale argument](source/full.tex) · [Dense updates at mean field](source/probe.tex) · [Weight-space extension](source/weights.tex) · [Orthogonal initialization](source/orthogonal.tex) · [Local prior](source/local.tex)

How much can a deep classifier depend on the last few bits of an intermediate computation? This paper asks the question only at the **labeled training examples**. Give every hidden layer an arbitrary additive preactivation error of root-mean-square size at most `c`, simultaneously. A training example passes when its signed output stays above `1/2` under all such disturbances. Predictions on new inputs use the clean network. There is no requirement that an unobserved input pass any stability check.

## What follows from passing the checks?

- **Bayesian learning of Boolean circuits.** Use a tanh learner with `H` hidden layers and Gaussian scale `0 < t ≤ 1`, including mean field and every stronger scale. Condition on passing the training checks. For a layered Boolean teacher of width `C` and `H` stages, a polynomial number of iid examples suffices for small posterior-average test error at signed margin `1/4`, uniformly over every learner width `N ≥ C`. Count constant wires for internal NAND gates in `C`. The polynomial depends on input dimension, `C`, `H`, `c + 1/c`, inverse accuracy and log inverse failure probability. The strict `>2/3` posterior-confidence version follows by using one third of the desired error tolerance in the average-risk guarantee.
- **Ordinary clean-margin training.** For the usual posterior, the same clean test error is at most twice the posterior-average fraction of failed training checks plus the chosen accuracy tolerance. Whether ordinary training passes these checks is a separate question. Both Bayesian statements allow optional clean-margin conditioning on the whole Boolean cube.
- **Adapting a Gaussian initialization.** For tanh at **every scale `0 < t ≤ 1`**, with high probability the clean test error is at most twice the empirical fraction of failed training checks plus the chosen tolerance, simultaneously for **every** update of bounded squared displacement in the Gaussian energy metric. Arbitrary dense updates are allowed. The polynomial pays for the displacement budget. For Boolean teachers, an update of polynomial displacement exists with high probability. This covers successful fits selected by gradient descent within that budget. It gives no guarantee of convergence or of staying in the prescribed ball.

The transfer and adaptation results allow inputs in `[-1,1]^d` and arbitrary iid binary-labeled data. For any fixed 1-Lipschitz activation bounded in magnitude by one, the adaptation result covers low-rank changes at all scales and arbitrary updates for `t ≤ 1/2`. For arbitrary updates at larger scales the proof additionally assumes a Lipschitz derivative. The Boolean feasibility proof uses tanh. A separate training rule uses the [calibrated postactivation disturbances](../../main-results/robust-polynomial-depth/) only on observed examples.

The [orthogonal version](source/orthogonal.tex) allows arbitrary dense updates for any of those bounded 1-Lipschitz activations when the internal matrices start as independent Haar orthogonal matrices. The first layer and readout start Gaussian. Both this model and the mean-field Gaussian model were tested in the [companion digit experiment](../orthogonal-depth-experiment/).

## A local circuit prior

Start from a realized Gaussian initialization $w_0$, then draw an independent Gaussian perturbation with the same layer scaling and any prescribed scale $0<\alpha\le1$. Let $p_\alpha(f)$ be the probability, conditional on that start, that the resulting network passes the robust margin tests for $f$ on the entire Boolean cube. Any remaining mass is assigned to abstention. Define

$$
I_\alpha(f)=-\frac{2\alpha^2}{N}\log p_\alpha(f).
$$

The [last section](source/local.tex) proves a two-sided polynomial comparison with high probability over the start. A small layered Boolean circuit at the prescribed depth gives low cost. Conversely, low cost implies a small Boolean circuit, with freedom to change the depth. The sample bound for conditioning this local prior on passing the training checks is polynomial in the cost and other problem parameters. As the perturbation scale tends to zero, this cost converges to the minimum squared displacement in the energy metric, understood as an infimum.

The local law describes available solutions. It does not claim to be the law of trained weights. A procedure approximately minimizing displacement subject to the training checks inherits a polynomial guarantee. For targets with a good first-layer kernel margin, [ordinary all-layer gradient descent](../../../gd-circuit-growth/deep-gaussian-gd/) attains such a solution at critical Gaussian initialization and sufficiently large width. The corresponding question for arbitrary small circuits remains open.

## What if the network has trainable biases?

The same conclusions hold when internal layers have trainable Gaussian biases and the training criterion asks for a signed margin above `1/2` throughout a ball around the weights. The metric is the squared displacement in Gaussian energy units. In particular, it permits each internal bias vector to change by RMS `c/√H` simultaneously. Each example gets its own worst perturbation, a stronger condition than testing the largest average loss for a single direction shared by the sample.

## Why a training check suffices

A single approximation to a network may change the label of a fragile test point. The proof instead constructs a finite test that flags an example when **some** path through approximate hidden states ends at low signed margin. The rounded clean path is included, and each flagged path can be realized by small interventions in the actual network. A Gaussian concentration estimate for adaptively queried directions keeps the number of bits describing a test polynomial in depth and independent of learner width, outside an exponentially small prior exception.

For smooth activations, the proof for dense updates also probes products of linearized layers with random unit vectors. Each large product would give a detectable amplification. Repeated amplification on fresh directions has very small Gaussian probability. A small number of recorded directions therefore suffices to control the remaining products along a finite collection of paths. Sparse changes of the derivatives account for nonlinear errors concentrated on a few neurons.

These are qualitative statistical bounds. The constants can be large, finding or verifying an adversarial training margin may be difficult, and no efficient posterior sampler is supplied.

**Verification.** Conventional mathematical proof. No Lean formalization. Build with `bash build.sh`.
