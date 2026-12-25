# Sharp training times for parity and other transitive Boolean rules

[Paper](paper.pdf) · [TeX source](source/paper.tex) · [Identity checks](verification/check.py)

On uniform bits, some targets have enough symmetry to reduce the network output to a scalar multiple of the target throughout population gradient descent. This includes every parity and certain nonparity Boolean rules. Each neuron can still learn a different feature. The first useful neurons come from a small part of the Gaussian initialization.

For this class, a two-layer tanh network in the exact population mean-field model reaches low squared error in polynomial time if and only if the Fourier degree stays bounded. Theorem 1 gives sharp time scales, including logarithmic factors. Its upper bounds train all parameters together.

Theorem 2 gives a finite-network separation at output scale $d^\gamma/N$ for fixed $0<\gamma<1$, where $d$ counts input bits and $N$ is hidden width. With the specified step and sufficiently high polynomial width and sample size, the network learns degree two in order $d^\gamma(\log d)^{5/2}$ updates at fixed accuracy. The tangent model takes order $d(\log d)^2$ updates at the same step. Rules of degree at least three still have test squared error close to one at the earlier time.

The sharp upper bounds above degree two apply to the population model. The lower bounds measure real-valued prediction error. In this symmetric population model, even an arbitrarily small positive multiple of the target already has the correct signs.

Run ./build.sh with pdfLaTeX to rebuild the PDF. Run python verification/check.py with NumPy to reproduce [the checks](verification/results.txt). The script tests finite algebraic identities on small cubes using symmetric orbit averages. It does not test the asymptotic rates or certify the proofs.
