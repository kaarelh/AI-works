# The same residual can lead to arbitrary discovery preferences in gradient descent

[Paper](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

**Two wide tanh networks can reach the same remaining task and strongly prefer opposite next discoveries.** In one example two equally strong disjoint rules remain. The first wins with limiting probability above 99% in one learning problem and below 1% in the other. Changing only signs of weights in the already learned rules suffices.

Theorem 1 allows any finite collection of strictly positive probability vectors on the remaining rules. It realizes them using the same supports, readouts and weight magnitudes. All readout magnitudes may be arbitrarily close to equal. The earlier rules appear in the same deterministic order, with matching leading times and limiting test errors. At a common time between stages, the limiting residual is identical across problems. Each requested vector gives the distribution of the next discovery. The full order then follows weighted sampling without replacement, the Plackett–Luce law.

The comparison is between different regression functions. It does not condition on different random trajectories for a single fixed target. Inputs are independent fair signs. Each teacher uses five-bit tanh rules in groups, with one bit shared within each group. The learner trains every weight of a single hidden tanh layer by full-batch gradient descent from Gaussian fan-in initialization, using one step size and one iid sample. The labels can be binary. The number of rules stays fixed as the input dimension grows.

- Theorem 2 gives the order law for arbitrary relative strengths in this family. An earlier rule changes the distribution of nearly successful neurons even though it no longer contributes to the leading error function. The proof computes the effect of each such neighbor using the [joint timing theorem](../shared-order/).
- The [best local optimization gains](../stage-optimum/) also agree up to vanishing error at every fixed multiple of the critical hidden-weight radius $m^{-1/6}$, and even for subpolynomial changes in this multiple. This holds both on fresh inputs and on the training sample. After the earlier rules are learned, the agreement continues through every stage with equal numbers of rules remaining.

Run `./build.sh` with pdfLaTeX to rebuild. Run `python3 verification/check.py` with Python 3.10 or newer for exact rational checks of the five-bit coefficients and two polynomial identities, plus numerical illustrations of the order law. The example above uses 4,000 earlier gates with distinct readout ratios in $(1,2)$. The script evaluates the limiting formula. It does not simulate finite-width training.
