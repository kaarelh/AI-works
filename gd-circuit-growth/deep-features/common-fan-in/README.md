# A common feature rate at full Gaussian initialization

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Normalized updates](source/model.tex) · [Selected neurons](source/reference.tex) · [One-sample comparison](source/population.tex) · [Gaussian moments](source/hermite.tex) · [Query span](source/batch.tex) · [Restricted error](source/restriction.tex) · [Fitting and lower bound](source/fit.tex)

We train a fully connected leaky ReLU network with two hidden layers of equal width. The weights have ordinary Gaussian fan-in scaling. **Both matrices, both biases and the readout all take the same physical step size in both feature steps.**

Hide $k+1$ oriented bits among $d$ independent signs. Usually the target is the product of those $k+1$ signs. On a few vote margins of $k$ of the bits the answer is the remaining bit. The target agrees with parity with probability $1-O(k^{-1/2})$.

- With two feature updates and a readout fit, test MSE is at most $k^{-A}$ for arbitrary fixed $A$.
- With zero or one feature update, it is at least $1-O(k^{-1/2})$ through the same fitting deadline or any prescribed polynomial deadline in $k$.

## How the second update works

The first step distinguishes the remaining bit. The second uses this distinction to learn a vote sum. At the common learning rate the second matrix makes a very large update. Some of its rows change very little because they had particularly small initial readout coordinates. The proof shows that those rows retain enough information to predict the rule. Training uses all rows throughout.

The analysis builds on [Successive feature learning at Gaussian fan-in initialization](../fan-in-refinement/). The new argument tracks both the mean and the first Gaussian moment of the second gradient. This allows an approximation by a number of matrix products independent of width. We control how much an error involving those same matrices can concentrate on the selected rows.

## Scope

The proof uses many irrelevant bits, $d$ at least a sufficiently large polynomial in $k$, and all widths and sample sizes above polynomial thresholds in $d$. The common feature rate is large. The output averages over neurons with an additional factor $1/\sqrt d$. The subsequent fit has separate readout and hidden rates. Every step uses the same sample and the same squared loss. No monotonicity of loss is required. The proof does not establish that the large second-matrix movement is necessary.

Run `bash build.sh` to reproduce the PDF. The [finite checks](verification/check.py) use NumPy and cover the exact voting correlations, finite differences of the normalized updates, Hermite moment identities, conditional matrix decomposition and restricted subspace estimates. [Recorded output](verification/check.txt). There is no Lean formalization.
