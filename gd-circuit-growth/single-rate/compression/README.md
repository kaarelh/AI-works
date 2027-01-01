# Compressing trained Gaussian networks to constant-depth majority circuits

[Paper](paper.pdf) · [Results and assumptions](source/paper.tex) · [Approximating kernels](source/kernel.tex) · [Uniform compression and gradient descent](source/uniform.tex) · [Converse and counterexample](source/converse.tex)

How complicated can a predictor become when gradient descent trains an extremely wide network? For a fixed number of hidden layers with Gaussian fan-in initialization, a polynomial number of simultaneous gradient steps on squared loss gives a predictor that **a polynomial-size, constant-depth majority circuit can approximate uniformly on every Boolean input**. Circuit size is independent of network width. The theorem uses tanh, one common rate, an averaged readout and the parameterization in the paper.

The argument covers arbitrary training methods within the same movement budget. Each matrix between hidden layers may move a polynomial Frobenius distance from its Gaussian initialization. The first layer, biases and readout have polynomial root mean square budgets. No margin checks or constraints on individual neurons are needed.

- **Statistical consequence.** A polynomial number of IID examples suffices to make training and test root mean squared errors close. The proof does not show that training reaches a small error.
- **Converse for representation.** With these budgets, tanh networks can implement every polynomial-size majority circuit of fixed depth. Thus the Boolean functions reachable with an inverse-polynomial margin, allowing arbitrary fixed depths, are exactly nonuniform TC⁰. Efficient optimization is a separate question.
- **Why Gaussian initialization matters.** One specially chosen matrix of operator norm at most one between two tanh layers can support every Boolean truth table without any change to the matrix. This example takes doubly exponential width.

The compression proof conditions a Gaussian matrix on its action on the few leading directions of the preceding features. Empirical averages over the remaining random directions concentrate strongly enough to allow the trained parameters to depend on the entire matrix.

Run `bash build.sh` with pdfLaTeX. Run `python3 verification/check.py` with NumPy for [finite checks](verification/check.py) of the activation kernels, gradient formulas and deterministic construction. [Recorded output](verification/check.txt). No Lean formalization.
