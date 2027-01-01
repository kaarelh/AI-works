# An exact test for learning with deep Gaussian networks at one learning rate

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Scalar law](source/scalar.tex) · [Linear statistics](source/dual.tex) · [Lower bound](source/lower.tex) · [Finite-width upper bound](source/upper.tex) · [Test error](source/learning.tex)

Take an arbitrary Boolean target on random bits, a dense tanh network with Gaussian fan-in initialization and an averaged readout. Train every parameter simultaneously at a common rate on squared loss for polynomially many steps, reusing one sample. The paper gives an **implicit necessary and sufficient condition for learning with exponential confidence in width on typical samples**.

The criterion has no width variable. It asks how much one must change the laws of scalar Gaussian observations to make a bad outcome consistent. One can instead test linear combinations of entries of a proposed table, using a nested Gaussian integral to price improbable outcomes. For fixed depth the table has order $k^2(T+1)^2$ entries, where $k$ is the number of distinct training inputs and $T$ the number of gradient steps. Evaluating the test can be computationally expensive.

The key dependence comes from querying the same weights in both directions throughout training. Each probe explores a new orthogonal direction. Its answer has a fresh Gaussian part and a correction for earlier probes on the opposite side of the matrix. The proof works even when some queries nearly coincide and when training amplifies small errors very strongly.

The finite guarantee allows width at least $k^2$ times a polynomial in dimension and inverse precision. Its confidence convention differs from ordinary joint high probability above independent polynomial thresholds on width and sample size. [Uniform compression](../compression/) transfers the criterion from the final training error to test error.

Run `bash build.sh` with pdfLaTeX. Run `python3 verification/check.py` with NumPy for [finite checks](verification/check.py) of the adaptive matrix simulation, entropy inequality and nested integral identity. [Recorded output](verification/check.txt). No Lean formalization.
