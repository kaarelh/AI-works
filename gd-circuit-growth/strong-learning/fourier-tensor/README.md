# What the first nonzero Fourier tensor can teach a network

[Paper](paper.pdf) · [Main theorem](source/paper.tex) · [All-target extension](source/general.tex) · [Proof of the approximation](source/tracking.tex)

Can the first nonzero Fourier degree of the label tell us what a network learns? Start by adding a bias bit and extending the labels by odd symmetry. Write $p$ for the homogeneous multilinear polynomial at the first nonzero degree. Draw a standard Gaussian vector $G$. Each draw gives the threshold

$$
x\longmapsto \operatorname{sign}((x,1)^\top\nabla p(G)).
$$

In the small-initialization regime of Theorem 1, **strong learning is equivalent to approximating the target by these thresholds with polynomial RMS coefficient cost**. The theorem gives both an inverse-polynomial accuracy version and a version with polynomial dependence on dimension and inverse accuracy together. The first degree must be bounded, its signal detectable, and the displayed projection must have at least inverse-polynomial RMS in $G$ at every input.

## Why a nonlinear threshold appears

The lowest nonzero degree controls the direction of the first hidden gradient when the initial weights are tiny. Its effect on the readout in the same update is smaller by a factor of the initialization scale. The first step amplifies the hidden gradient enough to saturate most units on most inputs. They remain close to their new thresholds throughout the later updates.

All steps use the same optimizer rate on the readouts, hidden weights and biases. This is a deliberately large initial step followed by polynomially many ordinary steps on the squared loss. The learner reuses one sample and averages its neurons. Initial hidden weights are Gaussian with an inverse-polynomial scale. Initial readouts are standard Gaussian.

The [all-target extension](source/general.tex) uses a small random rescaling of the input coordinates and normalizes the first rate by the measured gradient size. This handles ties and arbitrarily weak leading levels. It gives a spectral criterion for arbitrary families of Boolean labels. Results for a network initialized at ordinary unit scale are [separate](../threshold-kernel/).

Run `bash build.sh` with pdfLaTeX or `python3 verification/check.py` with NumPy. The [finite checks](verification/check.py) compare the Taylor term with the actual tanh gradient for parity and check the kernel iteration. [Recorded output](verification/check.txt).
