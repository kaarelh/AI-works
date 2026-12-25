# Uncovering a chain of hidden parities one layer at a time

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [How a block becomes visible](source/gaps.tex) · [Finite-width proof](source/transfer.tex)

A fully connected network can use a computation learned on one part of the input space to learn another computation on a different part. Each successive hidden layer can do this again.

On each of several hidden blocks of bits there are two control bits. If they agree, return a majority. If they disagree, multiply the answer on all remaining blocks by this block's parity. The last block returns parity with two central Hamming levels reversed. The learner sees only independent uniform inputs and the final Boolean label. Even the locations of the controls are unknown.

**For every fixed number $H$ of blocks**, a network with $H$ hidden layers learns this function to any prescribed inverse-polynomial mean squared error. Width, sample size and training time are polynomial in dimension for each requested power. If only $r<H$ of the large updates are performed, in any positions, the error is at least $2^{-r}-o(1)$. This includes training a network with fewer than $H$ hidden layers under the same rule.

The network starts from independent Gaussians. Every step updates all the weights on the same squared loss. The initial hidden weights are small and the activation is ReLU with a fixed offset of one. The schedule takes one large step on each hidden layer in turn, then fits the readout. Other rates are positive but small enough to have negligible effects at large width.

The [population calculation](source/score.tex) encodes the successive sums at finer and finer resolution. A [corner in the probability that two gates fire](source/arc.tex) gives each new layer a detectable correlation with a previously hidden parity. The population description keeps a correction from the reuse of the same random matrices in forward and backward passes.

The comparison is between particular training schedules. The polynomial degree can grow rapidly with depth. The [two-block result](../two-gates/) allows ordinary fan-in input variance under a different schedule.

Run `bash build.sh` to regenerate the PDF. Run `python3 verification/check.py` with NumPy for [finite tests](verification/check.py) of the block moments, conditional means, alternation identity and gradients. See the [recorded output](verification/check.txt). The proofs have no Lean formalization.
