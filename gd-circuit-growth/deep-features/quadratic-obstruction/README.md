# A quadratic moment obstruction to learning in a dense network

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Derivatives](source/local.tex) · [Bit flips](source/flips.tex) · [Label Hessian](source/hessian.tex) · [Reused sample](source/comparison.tex) · [Signs](source/sign.tex)

Suppose $f$ labels independent uniform signs and is orthogonal to all polynomials of degree at most two. For example, $f$ can be the parity of **any three or more bits**, including all the bits. The conclusion still holds if the RMS projection onto degrees zero through two is at most $d^{-.8}$.

Train a dense tanh network of any fixed hidden depth with independent Gaussian fan-in initialization on a single reused sample by full-batch gradient descent on squared loss. All layers are trainable and share a rate. In the following range, **test mean squared error stays at $1+o(1)$ and sign accuracy at $1/2+o(1)$ with high probability**.

| Quantity | Range |
| --- | --- |
| Hidden width $m$ | $d^{4/3}\le m\le d^{7/5}$ |
| Examples $n$ | $n\ge d^{5/2}$ |
| Updates | At most $d^{1/1000}$ |
| Common normalized rate | Any prescribed schedule between zero and a sufficiently small positive constant |

The number of parameters can exceed the sample size. The polynomial time exponent is small, and this leaves open whether longer training, fewer samples or larger steps can change the answer.

A first derivative that barely correlates with the target can still develop quickly near an unstable trajectory. The proof bounds the second derivative of the correlation, too. For any three input bits, freeze the hidden fields and retain only the explicit dependence of the parameter derivatives on the input. A second derivative is then at most quadratic in those bits. We control the cost of freezing, which limits how quickly gradient errors can grow. An additional argument handles the signs of very small scores.

A [different obstruction](../fan-in-parity/) gives a much longer time horizon when the label's Fourier mass lies mostly on levels containing very many subsets. The [junta result](../fan-in-juntas/) gives a positive result on a shorter horizon when repeated affine refinements recover the target.

Rebuild with `bash build.sh`. Run `python3 verification/check.py` with NumPy and SciPy for [finite checks](verification/check.py) of the derivatives, covariance mass, bit freezing, symmetry, matrix moments and exponents. See the [recorded output](verification/check.txt). The proof has no Lean formalization.
