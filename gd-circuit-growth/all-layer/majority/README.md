# Learning majority by ordinary gradient descent in wide tanh networks

[Paper](paper.pdf) · [TeX source](source/paper.tex) · [Algebra checks](verification/check.py)

The network uses the average of $N$ tanh neurons as its output, independent centered Gaussian initialization and a common optimizer step on every parameter. One sample of uniform bits is reused for every update. The results hold as $N$ and the ratio of sample size to input dimension both tend to infinity, at arbitrary relative rates.

**Squared loss.** The network learns the values of signed three-bit majority to vanishing test mean squared error. This includes AND and OR on two bits by using the constant bias coordinate. The initial tangent model still has mean squared error at least $1/4-o(1)$ over the same training interval. Its linear part can already give the right signs. The extra progress consists in fitting the cubic term.

**Hinge loss.** The network learns every odd-size signed majority and every regular homogeneous halfspace to vanishing test hinge loss. A halfspace is regular here if the largest absolute entry of its Euclidean unit normal tends to zero, counting the constant bit. This guarantees vanishing sign error and vanishing squared error after clipping to the label range. Unclipped hinge predictions may overshoot.

Both conclusions allow changing the labels on a vanishing fraction of inputs. Training takes polylogarithmically many updates with a schedule that does not use the target or the fraction changed. The proof gives no practical estimate of the constants at a specified accuracy.

Run `./build.sh` with pdfLaTeX to rebuild. Run `python verification/check.py` with NumPy to reproduce [the checks](verification/results.txt). They test finite identities used in the proof. They do not certify the convergence theorems.
