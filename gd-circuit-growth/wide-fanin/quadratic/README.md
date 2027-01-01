# Training three quadratic layers at equal width

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Algebra checks](verification/check.py) · [Output](verification/check.txt)

On independent fair bits, a network with three quadratic hidden layers produces a polynomial of degree at most eight. **Theorem 1** shows that training reaches the best such polynomial in mean square, up to vanishing error, for any sequence of signed Boolean labels. Consequently strong learning is equivalent to having vanishing Fourier mass above degree eight.

For example, the network learns parity of eight unknown bits. For parity on nine bits, every predictor of the network has squared error at least one.

## Training regime

Each layer uses $\phi(z)=(z^2+z-1)/\sqrt{3}$, which maps a standard normal to a centered variable of variance one. There are no biases. The three hidden widths equal $m$. All entries start as independent Gaussians of variance reciprocal to fan-in, including the linear readout. Full-batch gradient descent trains the entries simultaneously on half the mean squared error using one sample and one rate $\eta$.

- With input dimension $d$, take $m\ge Kd^8$ for a sufficiently large absolute constant $K$, and $n/d^8\to\infty$ examples in the sense that the ratio of sample size to $d^8$ diverges.
- Use $0<\eta\le m^{-5}$ with $m$ and $1/\eta$ at most polynomial in $d$. The bound holds from any deadline $T$ with $\eta T m/d^8\to\infty$ onward.
- The sample requirement scales with the dimension of the polynomial space. For example, one can take $m$ of order $d^8$ and $n$ of order $d^8\log d$, compared with a parameter count of order $d^{16}$.

The key estimate is a [lower bound on the gradient](source/basin.tex) throughout a ball of fixed radius around initialization. Some neurons can change a great deal along a path inside this ball. A Gaussian matrix preserves enough signal even after accounting for each possible set of exceptional neurons.

## What changes during training?

**Theorem 2** gives two different measures of feature change.

- On eight-bit parity the learned readout applied to the initial features has correlation at most $3/5$ in absolute value throughout the run. At late times the same readout on the learned features has correlation tending to one.
- Comparing runs on labels $X_1$ and $-X_1$ at the same initialization, the second and third hidden layers each develop a label-dependent difference visible to a unit linear readout. Each layer is tested with the input to that layer held fixed across the two runs. The comparison uses $n\ge d^8\log d$ and a polynomial-length interval of early updates with $t\eta$ of order $d/m$.

These changes coexist with agreement in the final test predictions of the network and its separately trained affine approximation at initialization. The theorem gives no advantage over that tangent model at the deadline.

## Reproduction

Run `bash build.sh` to rebuild the PDF. Run `python3 verification/check.py` with NumPy to check the finite Fourier covariance identities, gradient formulas and constants. The checks use small examples and do not certify the asymptotic proof.
