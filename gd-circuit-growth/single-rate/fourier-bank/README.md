# A circuit test for what a deep network learns

[Paper](paper.pdf) · [Learning criterion](source/paper.tex) · [Gate distribution](source/gates.tex) · [Statistical query separation](source/rounds.tex) · [Finite checks](verification/check.py)

**Which Boolean rules can a deep tanh network learn in polynomial time?** For the scaling studied here, there is an exact test using one layer of random polynomial threshold gates and a linear readout. The distribution of the gates matters. For instance, parity on all the bits has a short representation by thresholds of the bit count, yet this network fails on it.

The test applies to any sequence of signed Boolean targets on independent uniform bits.

1. Measure the label correlations with products of boundedly many bits to inverse polynomial precision. A weighted sum of their squares must clear a threshold. The measured correlations determine a distribution of gates.
2. Draw polynomially many gates independently. Each computes the sign of a bounded-degree polynomial. Normalize their output vector to length one.
3. Fit a linear combination of the outputs. For a deadline of $T$ updates, minimize the mean squared test error plus the squared length of the coefficient vector divided by $T$.

The network learns by that deadline exactly when this minimum tends to zero in probability for a sufficiently large fixed resource exponent in the test. If the question is whether *some* polynomial deadline suffices, it is enough to ask for polynomially bounded coefficients and vanishing error.

## Why adaptive measurements matter

Two rounds of statistical queries suffice for all the rules that pass the test at a fixed resource exponent. The first determines the gates. The second estimates the moments for the linear fit.

[One family](source/rounds.tex) consists almost entirely of parities of unknown sets. On a vanishing fraction of examples, the label gives a hint about the set. The network learns exactly for update exponents above two. A one-round statistical query learner needs exponentially many queries at polynomial precision even for a fixed advantage over guessing. A label-independent feature space of subexponential dimension also fails on average, even with an optimal linear readout. Conversely, one round suffices for some rules that the network fails to learn.

## Scope and checks

The network has fixed depth with at least four hidden layers. Its third-to-last hidden layer is much narrower than the others. All entries start as independent Gaussians, with fan-in variances in the matrices. Gradient descent updates every layer simultaneously with one learning rate, using squared loss and one reused sample. All sizes can be polynomial in the input dimension. The proof relies on the [kernel theorem for a narrow interior layer](../raw-bottleneck/) and [Fourier estimates for the random mask](../raw-diffuse/). The [affine threshold test](../affine-bank/) treats a different model with a narrow first layer.

Run `bash build.sh` to rebuild the paper and `python3 verification/check.py` with NumPy to reproduce the [check output](verification/check.txt). The finite checks cover the threshold construction, several formulas for fitting the readout and both examples comparing one and two rounds of queries. They do not verify the asymptotic theorem. There is no Lean formalization.
