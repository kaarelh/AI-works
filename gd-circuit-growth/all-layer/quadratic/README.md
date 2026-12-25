# What a wide tanh network learns in its quadratic phase

[Paper](paper.pdf) · [TeX source](source/paper.tex) · [Algebra checks](verification/check.py)

For any Boolean labels on independent uniform bits, a fully connected two-layer tanh network can learn the entire degree-at-most-two Fourier projection by ordinary full-batch gradient descent on squared error. Both layers and the hidden biases train together from independent centered Gaussians. The same data are used at every update.

One choice of output scale is $d/(N(\log d)^{1/4})$, where $d$ counts the bits and $N$ is the hidden width. With the specified step size, after order $d(\log d)^{1/4}$ updates the test mean squared error is the Fourier mass in degrees three and above, up to a vanishing additive error. The guarantee holds at every width and sample size above polynomial thresholds. The number of examples required by the proof may be very large.

This gives a criterion for vanishing squared error in the interval studied. The target must approach a Boolean polynomial of degree at most two. Later training could reveal additional features. Sign accuracy alone is a different question.

The proof tracks changes in the distribution of input weights. Opposite initial readouts generate inverse covariance matrices in an approximation to the dynamics. This keeps a usable gradient in every quadratic direction. On two-bit parity, feature learning produces a speedup over the tangent model at the same step. Theorem 3 gives the transition time and a second output scaling with a polynomial speedup.

Run `./build.sh` with pdfLaTeX to rebuild. Run `python verification/check.py` with NumPy to reproduce [the algebra checks](verification/results.txt). They test the covariance identity, the parity formula and the Hermite computation in the appendix on finite examples. They do not verify the asymptotic arguments.
