# Successive feature learning with a single fixed step

[Paper](paper.pdf) · [Learning criterion](source/paper.tex) · [How the groups form](source/groups.tex) · [Output bias and tanh variants](source/extensions.tex) · [Finite checks](verification/check.py)

**A bit with zero label correlation can still help after the network has learned to distinguish groups of inputs.** For a two-hidden-layer Gaussian network and a target depending on a bounded number of unknown bits, the paper characterizes strong learning by iterating a test of these correlations.

Start with one group containing all inputs. In each group, measure the label mean and its correlations with the individual bits. Multiply each number by the probability of the group. These coefficients give one affine function per group, evaluated on the entire cube. Two inputs stay together if all these functions take the same values on them. Repeat until the partition stops changing.

The resulting groups determine the residual variance $V$, the mean squared error of predicting each group's average label. In the main model the two numerical labels are $1/4$ and $1$. With a trainable random output bias, the test works for any fixed finite label alphabet in $[-1,1]$, including signed labels, by also using the group means of the bits.

* **Upper bound.** With high probability the average test error over the first $d^5$ iterates, and the test error at the iterate selected by minimum training error, are at most $V+o(1)$. Polynomial widths and sample sizes suffice.
* **Lower bound.** For every polynomial deadline there are arbitrarily large upper widths and samples at which no iterate through that deadline beats $V-o(1)$ with high probability. This leaves room for smaller sizes to help through fluctuations.

Thus uniform strong learning over all sufficiently large upper widths and samples holds exactly when the final groups determine the labels eventually. The [nested example](source/paper.tex) reveals one new triple of bits per round and can require any fixed number of rounds. Parity on two or more bits never leaves the first group.

## Training regime

All layers train together on one reused sample with squared loss and a single learning rate, fixed over time. The first layer starts nearly independent of the input. In the basic version its activation is a continuously differentiable clipped function, the upper activation is GELU or tanh, and at polynomial widths a logarithmic reduction from fan-in standard deviation suffices for the first-layer input weights. With tanh in both layers the result holds under either of two changes to initialization. One increases the variance of a vanishing fraction of the upper matrix columns. [The other](source/homogeneous.tex) treats all columns identically and increases the upper Gaussian scale by a power of the logarithm. Both permit logarithmic reductions from fan-in on the input weights. These results concern the specified scalings, including a much wider upper layer.

Run `bash build.sh` to rebuild the paper and `python3 verification/check.py` with NumPy to reproduce the [check output](verification/check.txt). The checks enumerate small Boolean examples, test the geometry of the final partition and compare exact simultaneous updates with numerical derivatives. They do not verify the asymptotic proofs. There is no Lean formalization.
