# Learning a symmetric function of hidden majorities

[Paper](paper.pdf) · [Theorem and learner](source/paper.tex) · [Finding pairs](source/pairs.tex) · [Reconstructing group sums](source/histogram.tex) · [Fourier criterion](../fourier-circuits/)

Split independent fair bits into unknown disjoint groups of a fixed odd size. Take majority after unknown sign flips inside each group, then apply **any Boolean rule** to the number of positive majorities. Neither the grouping nor any intermediate label is given. Assume both final labels have probability bounded away from zero.

For the fully connected leaky ReLU learner in the paper, the following are equivalent.

- Some product of a bounded positive number of bits has inverse-polynomial correlation with the label in magnitude.
- With a bounded number of feature updates and a polynomial fit the learner beats the best constant by an inverse polynomial in test MSE.
- **Four feature updates and a polynomial fit** suffice for any inverse-polynomial test MSE with high probability.

The same holds if all groups use any one fixed odd symmetric gate. Each local rule can mix Fourier degrees. The result concerns the specified schedule, including a Gaussian random feature layer, a small second matrix and different rates for feature learning and readout fitting. All layers train on squared loss with one reused sample. The width and sample bounds are polynomial, with large exponents.

## How the network can use the grouping

The [general characterization](../fourier-circuits/) lets us reason about which statistics are available to gradient descent. By squaring an accessible score and taking its degree-two part one can assign different coefficients to bit pairs in the same group and bit pairs in different groups. From this statistic, a further round gives the distribution of its changes under flips of one or two bits. Those changes reveal the histogram of group sums up to simultaneous negation. A last round can resolve opposite labels. The theorem guarantees prediction and does not require recovering a unique set of wires.

## An example requiring two updates

For an even number of hidden ternary majorities, divide their signed vote sum by two. Give label one just when the resulting integer is one modulo three. No bounded number of feature updates gives even an inverse-polynomial improvement in MSE. Now **also give label one at a perfect tie**. This changes only a vanishing fraction of inputs. One feature update with an optimal polynomial fit gives $1/6+o(1)$ test MSE, but two suffice for inverse-polynomial MSE. A single hidden layer with polynomially bounded parameters needs exponential width for any fixed improvement. [Example and lower bound](source/periodic.tex) · [Reconstructing the histogram up to sign](source/reflection.tex) · [Explicit degree bound](source/ties.tex) · [Optimal one-update limit](source/optimal.tex)

Both the general characterization and the example permit independent training label flips below one half with an inverse-polynomial gap, using calibrated numerical predictions as in the [noise corollary](../fourier-circuits/source/noise.tex).

Run `bash build.sh` and `python3 verification/check.py`. The [finite checks](verification/check.py) verify coefficient counts, the higher-degree example and reconstruction on small histograms. [Recorded output](verification/check.txt). No Lean formalization.
