# Which differences between examples can a deep network learn?

[Paper](paper.pdf) · [Structural test](source/paper.tex) · [Theorem](source/model.tex) · [Examples](source/examples.tex) · [Population updates](source/reference.tex) · [Matrix observations](source/gaussian.tex) · [Slope estimates](source/slope.tex) · [New signals](source/fresh.tex) · [Deletion argument](source/deletion.tex) · [One step](source/distance.tex) · [Two kinds of correlation](source/criterion.tex) · [Finite training](source/fit.tex)

**A recursive distance characterizes learning after each fixed number of feature updates and a readout fit.** It allows arbitrary near coincidences of the intermediate scores. An exponentially small difference can appear in the calculation without being useful for polynomial learning.

1. Start with distance zero between all examples.
2. Measure the difference in the linear score given by the mean of the input vector times the label.
3. On subsequent rounds, allow each example a weight in the interval from minus one to one. The weights on any two examples may differ by at most the distance already found between them. Recompute the weighted score, either including the label or omitting it. Use the largest absolute score difference as the new distance.

The precise version uses a kernel and linear programs over input types. At each fixed number of rounds, the achievable error is the best error of functions whose change is at most a polynomial times this distance, up to arbitrarily small inverse-polynomial tolerances. Every hidden layer in the trained stack encodes these distinctions. One draw of the common hidden rate prevents accidental cancellation between the two kinds of correlation.

## Scope

The data must admit polynomially many input types for the kernel averages in the [definition](source/paper.tex). A hidden circuit on independent bits can use arbitrarily many disjoint gates of bounded arity in a fixed number of banks, followed by any function of the bank vote counts. The types can be histograms of local inputs. The network does not receive these histograms or the wiring. The [one-bank result](../symmetric-circuits/) gives a simpler criterion under a homogeneity assumption.

The network is fully connected, uses leaky ReLUs and has at least two hidden layers of equal width. The first trained matrix in the stack starts small. An optional Gaussian feature layer may precede it. All parameters train on the same squared loss and sample. The readout moves slowly during the feature steps and faster than the hidden layers during fitting. At reduced output scale only label-weighted scores enter the test, and a deterministic rate suffices.

Run `bash build.sh` for the PDF and `python3 verification/check.py` with NumPy and SciPy for the [finite examples](verification/check.py). The script solves the distance linear programs on three small tasks and illustrates the matrix and deletion estimates. [Recorded output](verification/check.txt). No Lean formalization.
