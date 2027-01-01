# The learning time for votes of hidden five-bit parities

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Checks](verification/check.py) · [Finite-network theorem](../two-kernels/) · [Three-bit gates](../fan-in-gates/)

The network sees independent bits and a label determined by $r$ disjoint five-bit parities. Assume that each parity has the same label correlation $\mu/\sqrt r$ after orientation, with $\mu$ bounded below. Write $U$ for the sum of the oriented parities divided by $\sqrt r$.

Theorem 1 identifies the predictor in test RMS over a polynomial window. From update two onward, at effective readout time $\tau=(t-2)\eta$ up to $r^{2.01}$, it is asymptotically

$$
\mu(1-\exp(-\rho\tau/r^2))U.
$$

The characteristic time in these units is proportional to $r^2$. For majority of the parities the best mean squared error through this deadline tends to $1-2/\pi$, although classification error can vanish. This contrasts with the behavior of [three-bit gates](../fan-in-gates/), where the network can fit a nonlinear function of the parity sum on a shorter time scale.

The model uses two fully connected tanh hidden layers, independent Gaussian fan-in initialization, one training sample and a single full-batch gradient descent step size on all entries. The proof assumes very large, unequal polynomial widths. It does not determine what happens at later times or in other width scalings.

Run `bash build.sh` to rebuild the PDF and `python3 verification/check.py` to reproduce the [checks](verification/check.txt). These include exact Gaussian moment polynomials and finite Walsh counts. Numerical quadrature gives $\rho\approx1000.44$. This estimate is for orientation and has no certified error enclosure. The proof uses the integral definition of $\rho$.
