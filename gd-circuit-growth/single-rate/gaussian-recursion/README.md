# How wide is enough to track deep gradient descent by a Gaussian recursion?

[Paper](paper.pdf) · [Network and result](source/paper.tex) · [Scalar recursion](source/program.tex) · [Finite derivatives](source/bounds.tex) · [Integration by parts](source/ibp.tex) · [Gaussian comparison](source/stein.tex) · [Learning](source/network.tex) · [Exponential confidence](source/confidence.tex) · [Finite cutoff](source/cutoff.tex)

Train every parameter of a dense Gaussian tanh network by simultaneous gradient descent on squared loss. Use one common rate and reuse one sample. What scores does the network produce?

There is a deterministic calculation using one scalar per field and Gaussian expectations. Every time an initial hidden matrix acts on a vector, its scalar response is a correlated Gaussian plus a sum of earlier queries in the opposite direction. The coefficients are expected derivatives. This accounts for reusing each matrix in both directions throughout training.

- **For any fixed sample**, a quantitative width bound guarantees that all scores, on every Boolean input through the deadline, are close to this deterministic calculation. The bound is independent of sample size. Queries may be repeated or arbitrarily close.
- **For IID data**, a similar threshold on sample size and width gives approximation by a deterministic calculation on the population. At fixed depth and step count these thresholds are polynomial in dimension and inverse precision, times log inverse failure probability.
- **For long runs**, the required polynomial exponent can grow exponentially in the number of steps. The result still bounds the range of widths and sample sizes one needs to test to certify a guarantee at all larger values, with accuracy and probability slack. The proof leaves open how long ordinary polynomial widths track the deterministic calculation.

The proof extends to smooth computations with many parallel nodes, repeated Gaussian matrix and transpose calls, scalar nonlinearities, products, and averages. Two Gaussian integration by parts identities identify the feedback without inverting covariance matrices.

Run `bash build.sh` with pdfLaTeX. For [finite checks](verification/check.py) with Python and NumPy run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py`. The script compares the scalar recursion with actual network predictions after a simultaneous all-layer update, including a repeated input. [Recorded output](verification/check.txt). No Lean formalization.
