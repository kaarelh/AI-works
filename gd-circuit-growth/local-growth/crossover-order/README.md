# When do earlier discoveries change the time of the next one?

[Paper](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

**The order of learning changes at correlations of order $(\log m)^{-1/(2k-2)}$.** A neuron that came close to learning the first rule may learn a later one before any neuron specializing in that later rule from initialization would arrive. Several groups of close competitors can coexist.

Take a sum of a fixed number of hidden tanh rules with diffuse directions and distinct strengths. Use a one-hidden-layer tanh network of width $m$ slightly above $d^{k-1}$ at fixed odd $k\ge3$. Train all parameters by squared-loss gradient descent from Gaussian fan-in initialization with one learning rate and one training set reused throughout.

Theorem 1 gives the joint limit of the record times and order when the pairwise correlations are $\rho H_{ij}$ and $\rho(\log m)^{1/(2k-2)}\to a<\infty$. Training recovers all the rules. After each fit, a constant gain from local optimization is possible exactly when continued training can make a constant gain.

- **At $a=0$**, each rule arrives at its independent time. Distinct strengths suffice.
- **At positive finite $a$**, Section 2 gives the limiting competition for any fixed signed overlap array, for almost every choice of the coefficients. A simpler condition for a specified coefficient vector allows each rule to have correlations of one sign with the weaker rules, including zeros, with distinct nonzero scores for those rules.
- **With three rules**, the probability of the weakest rule arriving second can be $1-\exp(-C a^{2k-2})$. In the numerical example at degree three that probability rises from 7% to 69% as $a$ rises from 1 to 2.
- **For correlations above this scale**, see [the signed order law](../signed-overlaps/) for correlations still tending to zero and [the fixed positive overlap results](../random-order/) for sufficiently small fixed correlations.

The proof uses the [aggregate training comparison](../aggregate-directions/) and the [signed fit calculations](../signed-overlaps/). Section 6 explains how earlier discoveries change the distribution of the initial projections of later winners.

Run `./build.sh` with pdfLaTeX and `python3 verification/check.py` with standard Python. The script computes the three-rule example and checks the leading change in a two-rule homogeneous timing calculation numerically.
