# A Gaussian description of polynomially many nonlinear SGD updates

[Paper (PDF)](paper.pdf) · [LaTeX source](source/paper.tex) · [Build script](build.sh)

Consider a two-layer network with independent Gaussian initialization, error-function activation and logistic loss. Both layers train by ordinary SGD with a fresh example or fresh minibatch at each update. No noise is added to the gradients or learning rates.

At polynomially large widths, **the joint law of every observed training logit and a fresh test logit is close in total variation to a sequential Gaussian calculation**. This includes polynomially many steps and arbitrarily small classification margins. Each conditional mean and variance is built from the first two moments of one randomly initialized neuron driven by the proposed scalar updates. These moments change with the preceding predictions. The calculation retains the movement of both layers.

Width enters this calculation only through a scalar noise amplitude. Vanishing sign error at all sufficiently large widths is equivalent to vanishing error in the calculation at a polynomial number of such amplitudes. There is an equivalent geometric test with no width parameter. It defines a measure using the first two moments of one neuron driven by prescribed updates. Training labels select an orthant of signed updates. The fraction of volume yielding an incorrect test sign must vanish uniformly at all sufficiently small radii. Evaluating the underlying integrals may be difficult.

When the sum of squared step sizes divided by minibatch sizes is sufficiently small, superpolynomially little Fourier weight at every bounded degree rules out even reliable sign prediction. In this regime the learnable parities are exactly those of bounded degree. For a noisy signed bit, one of the two parameterizations reaches near-optimal logistic risk in $O(\sqrt d\log d)$ units of accumulated step size, compared with $\Omega(d)$ for its initial linearization.

The proof uses a small fraction of neurons that stay close to saturation, providing independent Gaussian variation in the sequence of observations. Repeated use of the same examples and standard tanh initialization are outside the result.

## Verification and reproduction

The [finite checks](verification/check.py) verify the causal change of variables, its volume Jacobian and the width divergence identity on a small design, compare the second-order likelihood terms for particle and Gaussian responses, and check the reserve determinant and radial density. They test parts of the argument and do not prove the asymptotic theorems. [Recorded output](verification/check.txt) is included.

Run <code>python3 verification/check.py</code> with Python 3.9+ and <code>./build.sh</code> to rebuild the PDF with pdfLaTeX.
