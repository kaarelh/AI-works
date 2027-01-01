# High-degree Boolean votes learned from a cubic signal

[Paper (PDF)](paper.pdf) · [Statements](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

For every fixed odd integer $p\ge5$, there are Boolean votes that a wide tanh network learns with vanishing sign error even though **every polynomial threshold of degree below $p$ has a positive limiting error**. The same lower bound of positive error holds for the initial affine tangent space enlarged by all these lower-degree polynomials. The constant can depend on the gate and can be small.

## What is being learned?

Each hidden gate takes $p$ independent fair signs, applies a tanh to their weighted sum, then subtracts its linear projection. The label is the sign of the sum of $q$ copies on disjoint inputs. Training reveals just the inputs and labels. The copies can have unknown input sign flips and permutations. Their underlying weight vector is common and can be asymmetric.

* [Theorem 1](source/paper.tex) applies to every fixed vector in an open set near five equal weights and zero extra weights. Gradient descent recovers all but a vanishing fraction of the individual gates, and all of them for almost every vector in the set. The final prediction approaches $\sqrt{2/\pi}$ times the standardized gate sum in root mean square. For the clean labels this gives vanishing sign error and mean squared error approaching $1-2/\pi$. Independent flips below rate one half and [smooth links](source/label.tex) are also covered.
* [Theorem 2](source/gap.tex) applies whenever an individual gate has Fourier mass above the comparison degree. If $a$ is the second norm of the normalized gate projected through that degree, the least classification error among those polynomial thresholds approaches $\arccos(a)/\pi$. The top coefficient is nonzero for almost all weights when $p$ is odd. A [seven-input example](source/gate.tex) uses unequal weights on all seven bits.

## Training regime

The network has one hidden layer of width $m=\lceil d^{2+\alpha}\rceil$ for fixed $0<\alpha\le0.01$. The inputs have $d$ independent fair signs. Every entry has Gaussian fan-in initialization and receives the same learning rate in full-batch gradient descent on squared loss, on a single sample of at least $d^{3+\epsilon}$ pairs. The theorem allows fewer examples than parameters. It uses a small inverse-polynomial step and a [deterministic endpoint](source/timing.tex) of order $q d^2/(\log d)^2$ in step-size units. The time depends on the gate law. The number of gates tends to infinity with $q\le(\log d)^{1/100}$.

The [symmetric five-bit proof](../clean-vote/) supplies the empirical tracking and successive-discovery estimates. The extension treats arbitrary real vote levels, [local gate convergence](source/gate.tex) and the [remaining signal](source/fit.tex) after a neuron fits its assigned block. A residual signal can attract a second neuron, which is why the time gaps between candidates matter.

Run `bash build.sh` to rebuild the PDF and `python3 verification/check.py` to reproduce the finite identities with the Python standard library. The examples illustrate the size of Fourier coefficients and threshold errors. They do not give a certified radius for the open set of trainable weights.
