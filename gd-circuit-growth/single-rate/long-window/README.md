# Learning after a constant number of updates in deep Gaussian networks

[Paper](paper.pdf) · [Statements](source/paper.tex) · [Finite test and tail bound](source/classes.tex) · [Reliable neurons](source/stable.tex) · [Readout proof](source/readout.tex) · [Signed cancellation and input gains](source/extensions.tex)

Consider a balanced Boolean label on a fixed number of hidden coordinates. Suppose its first Fourier projection has no zero vectors and at least one direction has nonzero signed label mass. The [finite direction test](../finite-directions/) and its [degree-one case](../linear-signal/) identify a class of such functions learned by simultaneous gradient descent on squared loss. This paper shows how fast the predictions become accurate and how long they remain accurate.

**After a constant number of updates the classification error is exponentially small in a power of the input dimension.** This holds for every successful rule, through a polynomial number of further updates. The sums of the training and test mean squared errors are bounded independently of dimension. The test bound uses [uniform compression](../compression/). Examples include arbitrary fixed parities with two hidden layers and [products of three disjoint majorities](../three-gates/) at every fixed depth with suitable fixed initialization variances.

- The network uses tanh, Gaussian fan-in initialization, one common step and one reused sample. The width and sample size can be arbitrarily large above polynomial thresholds. The output normalization uses the first nonzero Fourier degree `k`. The constant-step conclusions use the effective readout step `η = 1`.
- The proof extracts one fixed set of reliable neurons using the [adaptive comparison](../all-depth-collapse/). A bounded readout supported on these neurons predicts the labels throughout the run. Comparing with that vector controls the norm of the actually trained readout even if the exceptional neurons change.
- For unsuccessful rules we prove a lower bound on squared loss through polynomial effective times when `k ≤ 2` or there is only one hidden layer. For larger `k` and multiple hidden layers the window extends through effective time `exp(c (log d)^(2/k))`. Longer training might recover additional features.

For `k ≥ 2` the [last section](source/extensions.tex) removes the assumption of nonzero signed mass on some direction. The case of complete cancellation uses [a different expansion for the second update](../deep-cancellation/). An arbitrarily small fixed random change of input units removes both projection conditions.

The [finite checks](verification/check.py) test the readout inequalities for fixed signs and moving exceptional features. Reproduce the [output](verification/check.txt) with `OPENBLAS_NUM_THREADS=1 python3 verification/check.py`. Rebuild the paper with `bash build.sh` using pdfLaTeX. No Lean formalization.
