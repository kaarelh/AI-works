# Learning past an exponential shallow barrier with leaky ReLUs

[Paper](paper.pdf) · [Task and theorem](source/paper.tex) · [Network](source/net.tex) · [The new score](source/score.tex) · [Second-order term](source/expansion.tex) · [Cancellations](source/terms.tex) · [Finite-width proof](source/finite.tex)

**Two fully connected hidden layers learn a Boolean rule to arbitrary accuracy with polynomial resources. One hidden layer of leaky ReLUs with polynomially bounded parameters requires exponential width even for a constant improvement over predicting the mean.** The same leaky ReLU is used in both hidden layers. All weights start as independent centered Gaussians, with variance equal to reciprocal fan-in for each hidden matrix. Every gradient step uses the same training data and the same squared loss on a single zero-one label.

## Why learning both matrices matters

There are $k$ hidden switches on disjoint groups of four bits. Each chooses a payload bit and a sign based on two controls. A separate pair of bits supplies its product $u$. Write $S$ for the sum of the switches. The label usually asks for the product of all the switches, ignoring the last pair. On a vanishing fraction of inputs it instead asks for the sign of $S+u$.

Those exceptions give a weak correlation with degree-two products. A correlation score from a dot-product kernel can detect the sum $S+u$. Even knowing this sum exactly leaves nearly all the variance unexplained. To do better, the network needs to tell the last pair apart from the switches.

- A first step changes the second-layer biases, creating a range of thresholds.
- In the next step both hidden matrices learn. The second changes according to the label residual's correlations with the old first-layer features. It then operates on the updated first-layer features. The interaction yields a cube of a matrix of pair correlations. That cube gives different weights to the two kinds of blocks, revealing $S$ and $u$ separately.
- Further steps fit the output. Holding either hidden matrix at initialization leaves the test MSE at least $1/4-o(1)$, the loss of the mean up to a vanishing error.

The shallow lower bound allows unlimited training data. It bounds total output variation, so it also applies to many other activations. It concerns numerical error and leaves open sign classification at very small margins. The positive result uses a small output normalization, large initial steps, different layer rates and a specially chosen label signal. The polynomial degrees are very large.

[An alternative construction](../dense-separation/) uses different activations in the two layers. It gives a shorter score calculation with a common optimizer rate in rescaled coordinates.

Run `bash build.sh` to rebuild. The [finite checks](verification/check.py) enumerate all terms of the key quadratic Gaussian expansion on a six-bit cube with a linear block signal, and check overlap polynomials, the network derivatives and the last interpolation step. [Recorded output](verification/check.txt). No Lean formalization.
