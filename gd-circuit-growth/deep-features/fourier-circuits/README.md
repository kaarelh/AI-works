# Learning Boolean circuits by successive Fourier projections

[Paper](paper.pdf) · [Network and theorem](source/result.tex) · [Kernel comparison](source/kernel.tex) · [Equivalence](source/projection.tex) · [Hidden votes](source/votes.tex) · [Short lists](source/lists.tex) · [Decoding](source/decode.tex)

A first gradient update can extract low-degree correlations with the label. What can the next update do? In the setting below, it can extract correlations **within groups of examples distinguished by the first update**. Repeating this operation gives a circuit description of the achievable test error.

On independent fair bits, let $\Pi_j h$ denote the degree-$j$ Fourier part of $h$. Start with the scores $\Pi_j Y$ at bounded positive degrees. At each new round add scores $\Pi_j(wY)$ and $\Pi_j w$, where $w$ is a bounded, polynomially Lipschitz function of previous scores. Use a polynomially Lipschitz output. The whole circuit has polynomial size. The weights of the circuit can depend on the target distribution. All test-time inputs are raw bits.

**Theorem 1.** For each fixed number of rounds, this circuit and the specified full-batch gradient descent schedule attain the same test MSE up to arbitrary inverse-polynomial precision. The label must have at least inverse-polynomial mean and admit polynomially many types preserved by Fourier projection. Examples include histograms of disjoint local patterns with a bounded number of kinds of blocks. The learner receives no type information.

**Theorem 2.** Suppose the label is an arbitrary Boolean function of the number of positive votes of disjoint unknown gates of bounded arity. Each vote must be supported on one Fourier degree, which can differ across votes. For example, the same circuit can use signed bits, pair products and triple products. Assume both labels have constant probability. The following are equivalent.

- Some product of a bounded positive number of bits has inverse-polynomial correlation with the label in magnitude.
- A bounded number of feature updates and a polynomial fit beat the best constant by an inverse polynomial in MSE.
- Two feature updates and a polynomial fit achieve arbitrarily small inverse-polynomial test MSE with high probability.

First-round scores leave a list of boundedly many possible vote-count vectors. The proof uses a weighted ordering of monomials to get this bound even when projections mix several vote degrees. A second round resolves opposite labels on each list up to a negligible exceptional mass. The [common-degree case](../symmetric-circuits/) gives an example where two updates are necessary.

The [noise corollary](source/noise.tex) allows independent final-label flips with probability below one half and an inverse-polynomial gap from one half. The numerical prediction is calibrated using the flip rate. The decision threshold stays at one half.
## Scope

The learner uses one reused sample of 0/1 labels, squared loss, a fully connected Gaussian leaky ReLU network with a small second matrix, and a random initial bias variance in the first layer. Above that first layer, at least two hidden layers train together with a common randomized feature rate. All parameters train throughout. The fit phase emphasizes the linear readout. The polynomial thresholds can be very large. The result uses the [distance theorem](../metric-refinement/) and concerns prediction, without a guarantee of identifying the underlying gates.

Run `bash build.sh` and `python3 verification/check.py`. The [checks](verification/check.py) compare exact raw and grouped projection kernels, verify finite leading-term inequalities and check the vanishing factors used in the specialization argument. [Recorded output](verification/check.txt). No Lean formalization.
