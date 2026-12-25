# When does a quadratic signal start feature learning?

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Label derivatives](source/fourier.tex) · [Descent](source/descent.tex) · [Lower bound](source/negative.tex) · [Escaping the initial state](source/positive.tex) · [Uniform history argument](source/histories.tex)

Given a Boolean label $f$ on independent uniform signs $X$, take the largest of three quantities.

* The absolute label mean.
* The Euclidean norm of the vector of correlations with individual bits.
* The operator norm of the matrix of correlations with pairs of distinct bits, with zero diagonal.

**This score is at least inverse polylogarithmic exactly when gradient descent can reduce test mean squared error below one by an inverse polylogarithm in polylogarithmically many steps.** The same equivalence holds for a gain of $d^{-o(1)}$ in $d^{o(1)}$ steps.

The simplest model is a dense network with one hidden layer of $m$ tanh neurons. The input weights have Gaussian fan-in variance, and biases and readout coefficients start as independent standard Gaussians. Average the neuron contributions. Train every parameter on squared loss with a common rate on one reused sample. The proof also works for an average of $m$ fully connected networks of any fixed hidden sizes. It requires $m\ge d^3$ and $n\ge d^2$ examples, with no upper bound on either.

For the product of two bits an inverse-logarithmic gain in test MSE is attainable in this regime, while the initial linearization needs a polynomial displacement to do as well. The product of three bits stays near MSE one even for a small power of $d$ steps. So does majority of disjoint pairs' products, which has substantial total squared pair correlation but tiny operator norm.

Even when the initial gradient is tiny, the update can have an expanding direction. The proof counts how many neurons can stay near initialization despite this expansion. It first treats the shared predictions on the sample as prescribed, then makes the conclusion hold uniformly over their possible histories. Descent converts this escape into an improvement in test MSE.

The conclusion concerns the onset of numerical learning. It leaves high accuracy, vanishing-margin signs and longer polynomial schedules open. For [dense networks with several growing widths](../quadratic-obstruction/) a related obstruction covers both MSE and signs under a stronger assumption on pair correlations.

Rebuild with `bash build.sh`. Run `python3 verification/check.py` with NumPy for the [finite checks](verification/check.py) of the examples, gradients, Hessian, expansion and approximation argument. See the [recorded output](verification/check.txt). The proof has no Lean formalization.
