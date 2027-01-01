# Random affine thresholds and two rounds of queries for deep networks

[Paper](paper.pdf) · [Theorems and training rule](source/paper.tex) · [Gate distribution](source/law.tex) · [Statistical query separation](source/angular.tex) · [Finite checks](verification/check.py)

**A circuit test characterizes which signed Boolean functions the network learns at each polynomial deadline.** The model is a fully connected tanh network of any fixed depth with at least two hidden layers. The first hidden layer is much narrower than all the others, and all widths can be polynomial in input dimension. Gaussian initialization, a single learning rate, ordinary squared loss and one fixed sample are used throughout. The precise fan-in normalization and width gap matter.

The test has two stages.

1. Measure correlations of the label with products of boundedly many input bits. These numbers specify a distribution over affine thresholds. Draw a collection of gates, each computing a product of independently drawn threshold signs.
2. Fit a linear readout on those gates. With the feature vector normalized to length one, charge the mean squared test error plus the squared length of the readout divided by the number of updates.

The network learns by that deadline exactly when the minimum cost tends to zero in probability for a sufficiently large fixed resource exponent in the test. Each gate uses at most $O((\log d)^2)$ affine thresholds, with a bounded expected count. If the question is whether *some* polynomial deadline suffices, [a simpler test](source/counts.tex) uses a uniform count up to a constant times $(\log d)^2$ and asks for a polynomial-length readout with vanishing error.

## Why the second round matters

Two rounds of statistical queries suffice for every target passing the test at a fixed resource exponent. For **each positive update exponent** there is a family that the network learns by that deadline, yet a learner placing all its queries in a single round needs at least $\exp(d^c)$ queries at polynomial precision even for a fixed classification advantage, for some $c>0$. A fixed feature space independent of the labels runs into a similar barrier even with the optimal linear readout.

In the [example](source/separation.tex), two hidden block sums give a point in the plane. Most labels alternate rapidly with its polar angle. On a vanishing fraction of examples, the label instead reveals a correlation between the blocks. This hint lets the network find the directions and learn the orientation of the alternating rule.

The proof uses the [first-layer kernel theorem](../gradient-kernel/) and builds on a [circuit test for networks with a narrow interior layer](../fourier-bank/). Equal hidden widths remain open. The lower bound concerns statistical queries and fixed features. A learner processing raw examples arbitrarily may have other options.

Run `bash build.sh` to rebuild the paper and `python3 verification/check.py` with NumPy to reproduce the [check output](verification/check.txt). These exercises cover finite Fourier and Gaussian tensor identities, the ridge objective, the angular construction and the averaging over signed permutations. They do not verify the asymptotic proof. There is no Lean formalization.
