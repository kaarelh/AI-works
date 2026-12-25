# Two hidden computations from gradient descent with common step sizes

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Two-block example](source/score.tex) · [Finite network](source/transfer.tex) · [Later updates](source/later.tex)

For one family of dense neural networks we can read off learnability directly from the target. Calculate the label mean and its correlations with individual bits. These give an affine function of the input. Recalculate the same moments using only the contributions from below each threshold on this function. Those moments determine a second score.

**The network learns exactly when the second score separates opposite labels** by an inverse-polynomial gap outside a set of arbitrarily small probability. The theorem is for independent uniform bits, binary labels with mean at least a quarter, squared loss and polynomial training horizons. It holds at every width and sample size above polynomial thresholds.

One example uses two unknown blocks of bits and a pair of controls whose locations are also unknown. Equal controls ask for a majority on the first block and the controls. Unequal controls ask for the parity of both blocks, reversed at two central levels of the second block. The gradient of the first step discovers the first sum. The gradient of the second uses the first sum to uncover the second. Removing the two reversals makes the second block invisible to both steps and leaves constant test error.

All trainable parameters start as independent centered Gaussians and use the same optimizer rate at each step. The first two steps are large. A fixed layer-dependent parameterization produces different effective rates across layers. The hidden weights start small and the activations are clipped absolute value and shifted ReLU. The proof tracks a growing readout component that has negligible effect on both predictions and subsequent updates.

Run `bash build.sh` to regenerate the PDF and `python3 verification/check.py` with NumPy for [checks](verification/check.py) of the effective updates, clipping, block moments and score separation. See the [recorded output](verification/check.txt). The proofs have no Lean formalization.
