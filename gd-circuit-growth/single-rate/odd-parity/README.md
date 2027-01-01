# Which parities survive depth in a Gaussian network?

[Paper](paper.pdf) · [Statement and reduction](source/paper.tex) · [Reciprocal Gaussian integral](source/reciprocal.tex) · [First bias calculation](source/bias.tex)

**Every fixed odd parity can be learned at every fixed depth.** Use a dense equal-width tanh network, independent Gaussian initialization, simultaneous gradient descent on squared loss, one learning rate and one reused sample. The output normalization depends on the size of the parity. No relevant bits are revealed.

At three or more hidden layers choose a sufficiently small common positive initialization factor for the upper matrices. All bias variances can equal one, at every fixed odd parity size. The same result holds if the first bias standard deviation is changed to any positive value outside a countable exceptional set. Classification error is exponentially small in a power of the dimension after a constant number of updates and remains so through a polynomial window. The cumulative training and test mean squared errors stay bounded independently of dimension. Width and sample size can be arbitrarily large above polynomial thresholds that depend on the parity size.

Even parity behaves differently. At two hidden layers all fixed parities are learned. From three hidden layers onward the best squared loss for an even parity is essentially one through the window of the [failure theorem](../long-window/). This window is shorter than a polynomial for parity sizes above two at the effective readout step used here.

The proof uses the [small-variance criterion](../three-gates/), [finite direction test](../finite-directions/) and [readout estimates](../long-window/). The proof establishes a nonzero correlation by averaging the full parity coefficient of a random threshold. At five bits even the sign of the coefficient depends on the weights. The proof uses the sine transform of a reciprocal half-normal variable to resolve the average.

The unit bias calculation requires an exponentially small sign imbalance to survive averaging. We count sign changes of [a Gaussian-smoothed derivative](source/bias.tex) through degree 49. At every higher odd degree a [complex contour estimate](source/saddle.tex) proves the required sign uniformly.

[Interval checks](verification/certify.py) · [Output](verification/certify.txt) · [Unit bias certificate](verification/unit.py) · [Output](verification/unit.txt) · [Uniform bound constants](verification/saddle.py) · [Output](verification/saddle.txt)

Run `python3 verification/certify.py`, `python3 verification/saddle.py` and `python3 verification/unit.py` with python-flint 0.9. The interval checks establish the finite inequalities used in the proof. No Lean formalization. Run `bash build.sh` with pdfLaTeX to rebuild the paper.
