# How the sign of a correlation changes the order of learning

[Paper](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

**A neuron close to learning one rule may have to reverse course to learn another.** This can make it arrive much later than other neurons. With three rules learned in a deterministic order, the initial rank of the third neuron can have a power-law tail with any prescribed positive exponent. In particular its expected rank can diverge even as the probability of recovering all three rules tends to one. Section 4 computes the tail. Section 8 also gives a class at fixed small correlations where every initial rank from three onward has positive probability of learning third.

Take a sum of a fixed number of tanh rules on diffuse directions, with pairwise inner products $\rho H_{ij}$ of either sign. The network has one hidden layer of width $m$ slightly above $d^{k-1}$, for fixed odd $k\ge3$. Start with independent Gaussian fan-in weights. Train both layers by gradient descent with one step size, reusing a single training set. Theorem 1 assumes $\rho\to0$ and $\rho(\log m)^{1/(2k-2)}\to\infty$ together.

- **Which rules are learned?** All of them, one per neuron. At each completed fit the availability of a constant gain by local optimization agrees with the availability of a constant gain by continued training.
- **In which order?** The leading law uses only the correlations with the strongest rule. Section 2 gives an experiment with one scalar state per competing neuron. Section 3 shows that changing just the first teacher direction can prescribe any limiting probability for the order of the last two rules in a four-rule example.
- **What comparisons must be strict?** One rule has the largest degree-$k$ strength. Its scores for the others are distinct. No nonempty subset of the remaining rules cancels the degree-$k$ contribution along the first direction.

The proof uses the [aggregate training comparison](../aggregate-directions/) and [first discovery law](../hermite-discoveries/). For fixed positive correlations see [recovery without an order condition](../arbitrary-overlaps/) and [the order criterion](../random-order/). Arbitrary fixed signed correlations remain open.

Run `./build.sh` with pdfLaTeX and `python3 verification/check.py` with standard Python. The numerical checks evaluate signed scalar fields and the initial-rank exponents at degree three. They use the same first teacher length throughout.
