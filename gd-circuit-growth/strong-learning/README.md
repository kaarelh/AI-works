# Strong learning by gradient descent on squared loss

[Lead paper](junta/paper.pdf) · [When features speed up learning](parity-speedup/paper.pdf) · [Guide to all gradient descent results](../README.md) · [Proof checks and reproduction](verification/)

What property of a Boolean rule tells us whether a wide network can learn it? The answer depends on how the network output is scaled and how long it trains. In one regime there is a particularly simple answer. **The rule must be close to a function of a bounded number of bits.** In other regimes the learner can recover some functions that depend substantially on every bit, including majority and products of majorities.

The thirteen papers here study two-layer networks with independent Gaussian initialization, trained on independent uniform input bits. Gradient descent updates the hidden weights, biases and readouts together on the same sample. The loss is half the squared prediction error. Strong learning concerns the numerical values of the labels. A small positive score on a positive example can give the right sign and still incur substantial error.

## When is a bounded number of bits enough?

The [junta theorem](junta/) · [PDF](junta/paper.pdf) treats arbitrary families of Boolean targets. For dimension $d$ and width $m$, add a constant bias bit, divide the inputs by $\sqrt{d+1}$ and initialize all parameters as independent standard Gaussians. Divide the sum of the tanh neurons by $m^{1-\gamma}$ with $0<\gamma<1/2$. Use the same optimizer step $10^{-3}m^{1-2\gamma}$ on all parameters.

A **bounded junta** depends on at most $K$ coordinates for a constant $K$ independent of dimension and accuracy. The relevant coordinates can change with the target, and the learner does not know them. Require a polynomial number of updates and success at every width and sample size above polynomial thresholds. Each row below gives an if-and-only-if statement.

| Requested test accuracy | Fraction of inputs where the target can differ from a bounded junta |
| --- | --- |
| Root mean squared error (RMS) tending to zero | A fraction tending to zero |
| RMS at most $d^{-P}$ for every fixed $P$, allowing the polynomial to depend on $P$ | Smaller than every inverse power of $d$ |
| RMS at most $\epsilon$ for every tolerance, with one polynomial in $d$ and $1/\epsilon$ | At most $\exp(-c d)$ for some fixed $c>0$ |

The last two rows differ even on an AND of $\lceil\sqrt d\rceil$ bits. A constant gets the label right except on a fraction $\rho=2^{-\lceil\sqrt d\rceil}$. Resolving those exceptions to RMS $\sqrt\rho/2$ takes at least $\exp(\Omega(\sqrt d\log d))$ steps at sufficiently large widths. The proof uses a fact about Boolean functions. Changing a rule on a small fraction $\rho$ of inputs forces appreciable Fourier mass at degrees of order $\log(1/\rho)$ or higher.

The first proof uses the behavior at very large widths, where a linear approximation to training is accurate. [Theorem 3](junta/source/onewidth.tex) also gives a version for **one prescribed polynomial width and sample size**. With the specified budgets and a fixed odd $k$, the approximating Boolean function must have degree at most $k$. At fixed accuracy, the very same parameters allow a measurable speedup from changing the features.

## How much does the deadline matter?

Write $D=d+1$. Now multiply the average of the neurons by $\sqrt D$, independent of the width, and take the common optimizer step $10^{-3}m/D$. Consider this **one learner** at different times.

| Updates | Prediction at high polynomial widths and sample sizes |
| --- | --- |
| From $D\log D$ through $cD^2/\log D$ for a sufficiently small constant $c$ | On **every** target the network is close to the best affine predictor, the mean label plus the sum of the bits weighted by their label correlations. On two-bit XOR this is zero. |
| $CD^2/\log D$ for a sufficiently large constant $C$ | On XOR and three-bit parity, the network can reach any prescribed inverse-polynomial RMS error. The constant and size thresholds can depend on the desired power. |
| Order $D^3$ | The initial linearization reaches fixed accuracy on the same parities. |

The [Fourier approximation paper](critical-scale/) · [PDF](critical-scale/paper.pdf) proves the early guarantee and a higher-degree extension. The [sharp parity paper](parity-speedup/) · [PDF](parity-speedup/paper.pdf) proves the later transition at finite width. A small fraction of initial neurons have unusually large weights on the relevant coordinates. Those neurons can acquire a useful feature while most of the network has barely moved. The proof controls how perturbations of the gradients change their arrival times.

## Learning a direction and then making finer distinctions

| Paper | What tells us whether learning succeeds? |
| --- | --- |
| [One learned direction](spectral/) · [PDF](spectral/paper.pdf) | In an error-function or tanh network, let $S$ be the best affine predictor. Learning in $\lfloor d^\alpha\rfloor$ later steps for every fixed $0<\alpha\le1/32$ is equivalent to approximation by trigonometric polynomials in $\operatorname{arsinh} S$ with frequencies $o(\log d)$ and subpolynomial coefficient cost. A small matrix gives the test at any single deadline. Two labels can agree in all Fourier coefficients through a growing degree $o(\log^2 d)$ yet have limiting MSEs zero and $3/8$. The paper also gives the matching upper bound on the number of moments needed. |
| [Repeated refinement](refinement/) · [PDF](refinement/paper.pdf) | For rules on a bounded number of bits with zero-one labels, group the inputs by their bit-correlation score. In every group recompute ordinary and label-weighted bit means. Use all those vectors to split the groups again. A suitable schedule learns the averages on the final groups. In one family, every round reveals one new bit in a chain. For the full polynomial deadline with constant rates in both layers the proof uses a condition on conditional second moments. |
| [Monotone transitive rules](monotone/) · [PDF](monotone/paper.pdf) | For asymptotically balanced monotone rules symmetric under a transitive group of bit permutations, an ordinary average of error-function neurons with common small rates reaches vanishing MSE by the stated deadline exactly when the rule approaches majority. Recursive ternary majority has MSE tending to one even at the best step. |
| [Functions of parity checks](parity-checks/) · [PDF](parity-checks/paper.pdf) | Suppose the label is a parity times a function of parity checks whose nontrivial products all have growing support. In the specified small-step regimes the accessible part of the label can reduce to one bounded parity. The finite-network positive direction uses a small output scale. The obstruction includes the plain average. |

## When the first step is large

These results allow a polynomially large first update. The gradient chooses directions and drives many neurons into saturation. Although both layers keep training, the subsequent hidden motion often has little effect on the predictions. The schedule is essential.

| Paper | Result |
| --- | --- |
| [A threshold kernel](threshold-kernel/) · [PDF](threshold-kernel/paper.pdf) | For arbitrary Boolean targets and standard Gaussian parameters, a large first hidden update yields an exact test by a single covariance kernel. Its features are thresholds of label-weighted averages under random smooth filters. The first readout rate is smaller. |
| [Symmetric rules](symmetric/) · [PDF](symmetric/paper.pdf) | For balanced functions of the Hamming weight, detectable Fourier signal at a bounded degree is necessary and sufficient in that regime. For unbalanced rules a quantitative comparison with the label mean matters. |
| [When small steps fail](small-signals/) · [PDF](small-signals/paper.pdf) | For odd symmetric rules the detectable-signal criterion works even with a common first rate. Some rules close to parity have a useful weak signal that small steps cannot amplify in any polynomial number of updates. |
| [The first Fourier tensor](fourier-tensor/) · [PDF](fourier-tensor/paper.pdf) | With tiny initial hidden weights and a common large first step, use the gradient of the first nonzero homogeneous Fourier polynomial at a Gaussian point. Its signs along the inputs give an exact approximation test under a nondegeneracy condition. A variant uses tiny random rescaling of the coordinates to handle ties. |
| [Separating labels by directions](gradient-classes/) · [PDF](gradient-classes/paper.pdf) | In the tensor model, proportional directional derivatives impose explicit constraints on the labels. The paper classifies every rule on logarithmically many bits under the rescaled-input schedule. For weighted blocks the test concerns separation of oppositely labeled points on a fixed-dimensional sphere. Products of majorities give positive examples with growing support. |

## What remains open?

For an ordinary average of neurons, with small common steps from the start and an arbitrary polynomial time budget, **a comparably simple classification of all Boolean targets remains open**. The [local test](local-test/) · [PDF](local-test/paper.pdf) gives an exact formula for the shortest successful schedule. A statistic equal to one at initialization and zero at every successful fit must be able to drop somewhere by at least the reciprocal training budget in one step. It is enough to test polynomials in moments of samples and weights. The degree and number of these moments are unrestricted, so this general test can be much harder to use than the structural criteria above.

These are research manuscripts with [AI proof reviews and finite checks](verification/). None has a Lean formalization. The size thresholds are theoretical and can be large. All claims concern the particular input, parameter, rate and accuracy conventions in the indicated paper.
