# A finite-dimensional procedure for successive discoveries in a wide tanh network

[Paper](paper.pdf) · [Procedure and theorem](source/procedure.tex) · [Entrance into a new fit](source/entrance.tex) · [Transfer to gradient descent](source/transfer.tex) · [Random tree](source/branch.tex)

Two calculations predict how the learned features change.

1. Compute a cubic from the current residual. Evolve the small candidate neurons under this polynomial, keeping the positions they reached in earlier competitions.
2. Take the arriving direction and follow a joint population gradient flow of the new neuron and *all* the old ones. This uses the relevant bits and one extra Gaussian input. If the fit settles, compute the new residual and repeat.

Theorem 1 gives sufficient conditions under which the result of this calculation describes ordinary full-batch training with one fixed training set. The number of stages is bounded. The hypotheses include separated arrivals, a growth bound, a limiting local maximum and capture by a stable finite fit at each completed stage. The maximum may be degenerate, even nonisolated. With additional conditions the [law of the near misses](../memory-law/) gives a limiting distribution on branches and delays.

After each such stage the [next-gain equivalence](../next-gain/) applies without requiring any separation or capture at the *next* discovery. A drift condition extends the equivalence to some changing targets. The [weak-signal example](../weak-trigger/) shows why that condition uses the radii of the retained neurons.

Run `bash build.sh` and `python3 verification/check.py`. The [finite checks](verification/check.py) cover the seven-bit example and an identity in the one-ray delay calculation. See the [recorded output](verification/check.txt).
