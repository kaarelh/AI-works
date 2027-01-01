# When a larger first gradient erases the signal in a deep network

[Paper](paper.pdf) · [Theorem and setup](source/paper.tex) · [Finite-rank first update](source/rank.tex) · [Signs](source/signs.tex) · [Later training](source/training.tex)

At a single choice of scale, a two-hidden-layer Gaussian tanh network can learn parity on $k+1$ hidden bits yet make essentially **no progress on parity of $k$ bits**. The two conclusions hold in a common polynomial training window on squared loss.

More generally, suppose a balanced Boolean rule has a fixed number of relevant bits, first nonzero Fourier degree $k$ and no ties in its [first projection](../first-projection/). With a gradient multiplier $D=d^{k/2+\delta}$ for $\delta>1/4$, at every fixed depth from two hidden layers onward all upper layers approach constant signs. The best squared loss in the window approaches the label variance. For unbalanced rules the same conclusion holds with $D=d^\delta$ for $\delta>1/2$. The theorem includes fixed effective readout step sizes. It leaves a gap between the positive and negative scales.

The first upper matrix changes have leading terms indexed by ways to split the bits of each lowest-degree Fourier monomial between the forward and backward fields. In the balanced case these large matrix terms have vanishing normalized response on the new features by readout symmetry. The bias update saturates every upper layer. The proof uses the [finite Gaussian calculation](../finite-directions/), [entropy bound](../all-depth-collapse/) and [sparse coding argument](../linear-signal/) to control later updates at all widths and sample sizes independently above polynomial thresholds.

Run `bash build.sh` with pdfLaTeX to rebuild the paper. Run `python3 verification/check.py` for the [finite tensor checks](verification/check.py) and [output](verification/check.txt). No Lean formalization.
