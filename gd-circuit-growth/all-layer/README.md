# Which Boolean functions can wide networks learn when all layers train?

[Gradient descent collection](../README.md) · [Proof checks and reproduction](verification/README.md)

A small circuit can be easy to represent and hard to learn by gradient descent. Consider a rule on uniform random bits. Usually the label is the first bit. Flip it if two disjoint groups of the remaining bits both have negative parity. This is a linear-size circuit. A shallow tanh network of polynomial width can fit it, and the first bit supplies a useful signal immediately. Yet in a standard high-width regime, **the best sign error under polynomially many small gradient steps is one quarter**. The network learns the predictive bit and essentially none of the exceptions. [Read the proof](mixed-signal/paper.pdf).

The papers here study two-layer networks with independent Gaussian initialization. The hidden weights, hidden biases and readouts can all change at every step. Unless indicated, training reuses one sample of uniform bits. Width and sample size can be much larger than the dimension. The theorems distinguish predicting the right sign, approximating the values $-1,+1$ in mean square, and getting any inverse-polynomial improvement over the zero predictor.

## Three places to start

| Question | Result |
| --- | --- |
| [Can the learner get any signal?](fourier-obstruction/) · [PDF](fourier-obstruction/paper.pdf) | A wide tanh network with squared loss improves test MSE by an inverse polynomial exactly when some bounded range of Fourier degrees carries inverse-polynomial mass. The theorem covers polynomially many updates with a stability condition on the schedule, including ordinary small steps. For parity on a growing number of bits, even sign accuracy stays near chance at high polynomial widths. |
| [What does feature learning look like?](min-parity/) · [PDF](min-parity/paper.pdf) | With a small initial output scale, common-rate tanh descent learns parity on any fixed number of unknown bits in polynomial time. At minimum readout norm it finds a specific mixture of signed majorities. For growing parity size no polynomial number of small steps suffices to learn the values at all sufficiently large widths and sample sizes. |
| [Is there a test for arbitrary Boolean functions?](gaussian-path/) · [PDF](gaussian-path/paper.pdf) | In the first stage of hinge training, follow a **single deterministic path** on the target's smoothed correlation with a linear score. This gives an exact criterion for vanishing test MSE. For rules on a fixed number of unknown bits it works through a polynomial amount of training time, and determines the limiting predictor on every halfspace. There is a related reduction for ordinary squared loss over shorter times. |

A Fourier coefficient of $f$ is the correlation of the label with the product of a set of bits. Its degree is the number of bits in the product. Small degree can be enough for weak learning while telling us very little about how accurately the entire rule can be learned.

## General criteria for polynomially many updates

The [general full-batch paper](error-tables/) · [PDF](error-tables/paper.pdf) treats arbitrary Boolean targets and polynomial horizons for squared-loss tanh descent. Give a single Gaussian neuron a proposed table of errors to use as its gradients' driving signals. Its response can be computed without labels. For that table to describe a real run, averaging the responses must reproduce the labels minus the proposed errors.

- With exponentially small initialization failure probability in width on typical training samples, there is a geometric criterion. Every table ending in a poor fit must require an inverse-polynomial change in the Gaussian law, measured by relative entropy. Width can grow with sample size times a polynomial.
- With ordinary joint confidence over the sample and initialization, and independent polynomial thresholds on their sizes, an integral over these tables gives a necessary and sufficient condition. The paper includes a version for signs without a margin requirement.

The second condition is largely a representation of the training probabilities. Both tests retain the time dimension. Neither gives an easy way to decide learnability from a circuit. The [strong learning guide](../strong-learning/) gives structural criteria for several squared-loss regimes, including [an exact junta characterization](../strong-learning/junta/paper.pdf) for a width-dependent normalization. A [local formula](../strong-learning/local-test/) removes the time index at the cost of unrestricted complexity of the statistics. For the ordinary average with small common steps and arbitrary polynomial budgets, a simple general classification remains open.

| Where the distinction matters | Result |
| --- | --- |
| [One easy bit and a hard residual](mixed-signal/) · [PDF](mixed-signal/paper.pdf) | In the opening example, best test mean squared error is $3/4+o(1)$. More generally a single bit of correlation $\rho$ with negligible low-degree residual gives best MSE $1-\rho^2+o(1)$ and best sign error $(1-\lvert\rho\rvert)/2+o(1)$. |
| [Identical low-degree information](matched-moments/) · [PDF](matched-moments/paper.pdf) | Three linear-size circuits have identical Fourier coefficients through degree $c d$. Under one schedule the learner fits one to inverse-polynomial accuracy and incurs MSE near $1/2$ on the other two. The first update is large. For two of the targets the distinction persists even though both are easy to represent in a shallow tanh network. |

## What can be learned by a particular time?

The coordinates used in training matter. Feeding normalized inputs into standard Gaussian weights and feeding raw inputs into smaller Gaussian weights can give identical initial predictions. Using the same optimizer rate in the two descriptions gives different speeds of hidden-layer learning. Likewise an output multiplier changes how long neurons can grow individually before the network's predictions feed back into the gradient.

| Paper | Training regime and conclusion |
| --- | --- |
| [The first learning curve](first-phase/) · [PDF](first-phase/paper.pdf) · [Experiment](first-phase/verification/majority.png) | With standardized weights and normalized inputs, a scalar recursion gives the test MSE on *every* Boolean target through $D/\log^{32}D$ steps, $D=d+1$. An order-one affine component emerges around $\sqrt D\log D$ steps. The linearization takes order $D$. |
| [The quadratic phase](quadratic/) · [PDF](quadratic/paper.pdf) | With a larger output multiplier, a specified schedule of order $d(\log d)^{1/4}$ updates recovers the projection onto degrees zero through two for any target. Vanishing MSE by that deadline is equivalent to vanishing Fourier mass above degree two. On two-bit parity the covariance of learned features helps the network outrun the linearization. |
| [Transitive rules](transitive/) · [PDF](transitive/paper.pdf) | In the exact population model, symmetry gives sharp training times for a family including parity. Polynomial-time learning of the values is equivalent to bounded Fourier degree in this family. The finite-width comparison covers the quadratic transition. |

## Learning thresholds and majority

| Paper | Result |
| --- | --- |
| [Minimum readout norm](chow-limit/) · [PDF](chow-limit/paper.pdf) | Suppose the mean and largest absolute bit correlation tend to zero. With small initial output scale and a readout norm limit of one, tanh descent attains vanishing MSE exactly when the sum of squared bit correlations tends to $2/\pi$. Equivalently, the rule approaches a regular halfspace. The positive direction also holds without the norm stopping rule. |
| [Ordinary tanh training](majority/) · [PDF](majority/paper.pdf) | With the usual average of neurons, squared loss learns the values of signed three-bit majority, and hinge loss learns the signs of every odd majority and every regular homogeneous halfspace. Width and the ratio of sample size to dimension need only tend to infinity. |
| [Regular halfspaces under squared loss](regular-square/) · [PDF](regular-square/paper.pdf) | With the error-function activation and an ordinary average at the output, common-rate training learns the values of any regular homogeneous halfspace. A vanishing fraction of arbitrary label changes is allowed. The initial linearization has MSE at least $1-2/\pi-o(1)$ over the same interval. |

Regular means that the largest absolute coordinate of the unit normal tends to zero, counting the bias. A signed majority on a growing number of unknown bits is a basic example. Perfect classification by the sign of a linear score is much easier here than fitting the Boolean values.

## Fresh examples and logistic loss

| Paper | Result |
| --- | --- |
| [A sequential Gaussian calculation](sgd-gaussian/) · [PDF](sgd-gaussian/paper.pdf) | For error-function networks with fresh minibatches, a recursion using the first two moments of one neuron approximates the full observed score history and a test score in total variation. This gives a sign criterion over polynomially many ordinary SGD updates. The next Gaussian distribution depends on the earlier scores. |
| [Tanh with random example weights](sgd-tanh/) · [PDF](sgd-tanh/paper.pdf) | Small independent perturbations of example weights allow a relative-entropy criterion for sign prediction. The interval of weights can shrink as an inverse polynomial. Several consequences, including the bounded-parity criterion under a small cumulative noise budget, hold with ordinary equal weights as well. |

The asymptotic results state which limits are controlled. Vanishing error as dimension grows need not give a polynomial bound for an arbitrary prescribed accuracy. A guarantee above polynomial thresholds also leaves room for different behavior at a specifically chosen smaller width or sample size. The [verification notes](verification/README.md) describe the checks and their limits.
