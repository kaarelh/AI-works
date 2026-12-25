# Two learned features with the same shifted ReLU in both layers

[Paper](paper.pdf) · [Theorem and network](source/paper.tex) · [Label construction](source/pilot.tex) · [Score separation](source/score.tex) · [Finite training](source/transfer.tex)

A dense network learns a Boolean function of two unknown sums. The first gradient step discovers the first sum. On the next step, the derivative of the new feature selects examples on which the other block of bits has a detectable correlation with the label. The trained mixing matrix turns both sums into one scalar from which a readout can recover the answer.

The label depends only on the first sum outside a band of fixed positive probability. Inside the band it asks for the parity of both blocks, reversed at the two central levels of the second block. The reversals affect a vanishing fraction of inputs. Dropping them leaves a constant mean squared error for the same training rule through every polynomial horizon.

**Both layers use the same activation** `max(−1, z)`. Every parameter starts as an independent centered Gaussian and receives the same optimizer rate at each step. The training rule uses one sample, supervised only by the final label. It learns the modified target to every accuracy at polynomial cost at every width and sample size above polynomial thresholds.

The label family and scales are deliberately chosen. There is a fixed layer-dependent parameterization, the hidden matrices start small, and the first two rates are large. The input scale uses one moment equation for the target family, independent of the hidden bit locations. It cancels a leading contribution from the reuse of a Gaussian matrix in the forward and backward passes. The [later training argument](source/later.tex) controls the remaining random fluctuations and growing readout norm.

Run `bash build.sh` to rebuild the PDF. Run `python3 verification/check.py` with NumPy and SciPy for [finite checks](verification/check.py) and compare with the [recorded output](verification/check.txt). The script checks gradients, conditional moments and representative scalar estimates. The large dimensions use a one-dimensional binomial calculation truncated at twelve standard deviations. These checks are illustrative. The proofs have no Lean formalization.
