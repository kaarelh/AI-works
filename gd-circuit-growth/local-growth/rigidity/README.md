# Which Boolean rules can a wide tanh network learn in its first nonlinear transition?

[Paper](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

**Theorem 2 gives an exact characterization for targets with vanishing linear Fourier mass.** At the first nonlinear transition, gradient descent learns a Boolean rule to vanishing test mean squared error exactly when it agrees with a signed product of three bits on a fraction of inputs tending to one. This covers arbitrary sequences of truth tables in growing dimension. For stochastic labels, agreement is measured against a fresh label.

The input is uniform on the sign cube. The network has one tanh hidden layer, no biases, independent Gaussian fan-in initialization and a common step size for every entry. The width is slightly larger than the square of dimension. The sample size may grow more slowly than the parameter count. Theorem 2 specifies the rate, sample requirement and stopping rule. Later stages of training and other width ranges remain outside this characterization.

**Theorem 1 is an approximation result independent of gradient descent.** Subtract a tanh neuron's best linear approximation and give the residual any scalar coefficient. The only Boolean functions that can be approximated arbitrarily well in mean square this way are those approaching a signed three-bit parity. This remains true for arbitrarily large readouts and weight norms.

The training proof combines that result with the [first-feature theorem](../first-feature/) and the [one-neuron parity convergence theorem](../single-neuron/). Near parity, the degree-three polynomial has four possible limiting maximizing directions. A local stability argument works at all four, including when the target approaches parity arbitrarily slowly.

Run `./build.sh` to rebuild with pdfLaTeX. Run `python3 verification/check.py` with NumPy to reproduce the discrete, algebraic and numerical examples. These checks illustrate steps in the argument. The mathematical proofs are in the paper.
