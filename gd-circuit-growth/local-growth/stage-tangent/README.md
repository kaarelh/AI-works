# When does gradient descent make the best local move?

[Paper](paper.pdf) · [Main results](source/results.tex) · [Estimates at a fitted state](source/plateau.tex) · [Training optimum](source/moves.tex) · [Population optimum](source/test.tex) · [Further training](source/training.tex) · [Numerical checks](verification/check.py) · [Output](verification/check.txt)

Consider a wide tanh network after fitting its lower odd degrees and possibly a few individual neurons. Compare ordinary gradient descent with an optimizer that can change every parameter by the same **total Euclidean distance** $s$. At which distances does gradient descent achieve the best possible loss decrease?

Let $k$ be the current odd degree, $m=\lceil d^{k-1+\alpha}\rceil$ the width, $p=\sqrt{dm}/d^k$ and $Q$ the polynomial of the degree-$k$ Walsh coefficients of the remaining residual, up to sign. Write $\lambda$ for its maximum absolute value on the unit sphere. The gradient scale is $pg$, where $g$ is within fixed factors of the total residual Fourier mass at degree $k$.

When $\lambda$ stays positive the largest improvement in training mean squared error at distance at most $s$ is asymptotic to

$$
\max_{0\le x\le 1}
\left(2pgs\sqrt{1-x^2}+\kappa\lambda^2s^{2k}x^{2k}\right).
$$

Here $\kappa$ is an activation constant. The first term comes from spreading the movement over nearly all neurons along the gradient. The second comes from moving one neuron in a maximizing direction of $Q$. The first exit of gradient descent reaches only the first payoff at $x=0$.

- The crossover distance is of order $d^{-(k-\alpha)/(4k-2)}$. At the crossover the optimal fraction of squared movement spent on one neuron jumps from zero to $1-(2k-1)^{-2}$, or 96% for $k=3$.
- The best improvement in test loss has an additional term $\xi m/n$, where $\xi$ is the mean squared error of the population fit. A population optimizer can undo readout fitting to the particular training sample.
- A sharper variational formula using individual neuron scores on the training data applies even when $\lambda$ vanishes. When $g$ stays positive this gives a necessary and sufficient test for whether ordinary gradient descent gets a constant fraction of the optimal gain.

The comparisons use one fixed training set of size $n\ge d^{k+\epsilon}$ and the [regular histories](../unrestricted-directions/) of a one-hidden-layer Gaussian-initialized network, with a bounded list of candidate fitted centers. They hold for $s=d^{-\beta}$ with $0<\beta<(1-\alpha)/2$. A comparison starting [late in the growth of a single feature](../stage-distance/) can give a different answer. Here the budget includes motion while waiting for a feature to grow.

Rebuild with `bash build.sh` and run `python3 verification/check.py` for the scalar transition and Gaussian moment checks. These are numerical checks of examples and identities. The argument is mathematical and has no formal verification.
