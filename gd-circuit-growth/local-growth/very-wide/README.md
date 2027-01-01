# Interpolation and the degree cutoff in very wide tanh networks

[Paper](paper.pdf) · [Theorem and classification corollary](source/intro.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

**Which predictions survive training?** On independent fair bits, take a sample size between $d^k$ and $d^{k+2}$ for fixed odd $k$, with polynomial gaps, and a width polynomially above the square of the sample size. Every hidden layer uses tanh. All weights have independent Gaussian fan-in initialization, and one rate trains all entries by full-batch gradient descent on squared loss.

With high probability the training error goes to zero. From a specified step onward, including through interpolation, the test prediction in mean square combines

- the odd Fourier levels through $k$ of the target, and
- the remaining levels of the initial random function.

The second term persists **at every step**, so early stopping cannot eliminate its contribution to the squared error.

## Depth and task examples

At fixed depth the remaining initial variance is positive, precluding vanishing test mean squared error even for a single input bit. It can nevertheless be very small. On three-bit parity at $k=3$, the formula for a single hidden layer gives limiting test mean squared error about 0.00538. [Numerical quadrature](verification/check.txt) gives limiting classification error about $1.3\times 10^{-42}$. These are asymptotic values, with no comparable guarantee at a specific finite dimension.

If the number of hidden layers grows to infinity more slowly than $\log d$, the initial variance goes to zero. Vanishing test mean squared error is then equivalent to vanishing target Fourier mass outside the odd levels through $k$. For example, with $n=d^4$ samples, $m=d^9$ neurons per layer and $H=\lceil\log\log d\rceil$ hidden layers the network learns three-bit parity. Five-bit parity has test error at least $1-o(1)$ throughout.

## Regime and interpretation

For fixed $0<\delta<1$, assume $d^{k+\delta}\le n\le d^{k+2-\delta}$, $n^2d^\delta\le m\le d^B$ for fixed $B$, and $1\le H=o(\log d)$. The rate satisfies $0<\eta\le d/(8(H+1)m)$. For each fixed $\epsilon>0$ the prediction formula holds uniformly over steps $j$ with $j\eta\ge d^{k+\epsilon}/m$.

The proof controls the entire path by linearizing at initialization. It demonstrates a role for depth through contraction of the initial output variance and leaves open when feature learning can give a substantially better dependence on interaction order.

## Reproduction

Run `bash build.sh` with pdfLaTeX. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy to check the Jacobian formula, tabulate the limiting variance and calculate the classification example. These finite calculations do not certify the asymptotic arguments.
