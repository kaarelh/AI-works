# Two feature updates in an equal-width Gaussian network

[Paper](paper.pdf) · [Test and main result](source/paper.tex) · [Application to hidden voting circuits](../hidden-triples/) · [Finite checks](verification/check.py)

For every Boolean rule on independent fair bits, a calculation on the labeled sample predicts the test mean squared error of a three-hidden-layer network through a polynomial training deadline. The same criterion applies to the best iterate. The calculation is independent of the training width and avoids simulating gradient descent.

## How to apply the test

1. Form a random sign from label correlations with a Gaussian field and the initial feature kernel. The pairwise averages of these signs define a kernel $K$.
2. Draw a Gaussian field with covariance $K$ and add the [feedback term](source/feedback.tex). Use its derivative weights in a second label correlation, now with $K$. The signs of these correlations define the final kernel and the starting prediction.
3. Apply a matrix power on the training sample. [The formula](source/paper.tex) also gives the score on an independent test input.

Strong learning is equivalent to vanishing test mean squared error of this predictor. The test still involves the random sample, Gaussian integrals and test averaging. For [an explicit family of hidden circuits](../hidden-triples/) it simplifies to a question about polynomials in one scalar vote.

The middle layer learns signs in the first update. The last hidden layer uses these new features in the second. At equal widths the reverse and forward passes share a non-negligible random contribution. Also, only a small fraction of middle neurons are near their thresholds, but their contribution is multiplied by a large gain. Dropping either term can change the calculation.

## Training regime

The hidden layers have common width $m$. Every physical entry, including the readout, is initialized independently at Gaussian fan-in variance and trained on the same sample at one fixed rate. There is an optional first-layer bias. The general theorem uses two tanh layers followed by $(2/\pi)\arctan$. For tanh throughout, the [transfer proposition](source/persistence.tex) gives a sufficient condition on the second scores. It holds in the hidden vote application.

Take $L=4m^{1/200}$. Divide the final dot product by $L\sqrt m$ and train on half squared loss at rate $L^2/4$. Equivalently use a dot product divided by $\sqrt m$, scale the labels up by $L$, take steps of size $1/4$ and divide predictions by $L$. The small output and large step are substantive assumptions.

The proof uses $d^{10000}\le n$, $n^{10^7}\le m$ and $T\le n^{1/1000}$, where $d$ is dimension, $n$ sample size and $T$ the number of simultaneous updates. The resources are polynomial in $d$ with fixed, potentially very large exponents. Any prescribed polynomial update budget fits by increasing the sample and width exponents.

## Proof and reproduction

[Training geometry](source/geometry.tex) · [Generalization of first signs](source/transfer.tex) · [Feedback calculation](source/feedback.tex) · [Persistence and readout](source/persistence.tex)

Run `bash build.sh` for the PDF and `python3 verification/check.py` for the [recorded calculations](verification/check.txt). The script checks the physical-coordinate updates by finite differences, the two feedback mechanisms by Gaussian calculations, and the matrix power on a singular training Gram matrix. There is no Lean formalization.
