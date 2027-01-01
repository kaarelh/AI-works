# A growing sum of hidden gates

[Paper](paper.pdf) · [Source](source/paper.tex) · [Theorem](source/model.tex) · [Example](verification/check.py)

A wide tanh network recovers $q$ disjoint five-bit gates in separate neurons for $q\to\infty$ up to $(\log d)^{1/100}$. The proof specifies which correlations of the labels drive the training. A residual can be large as long as it is almost invisible to those correlations. The theorem predicts the learned component, which may leave residual error.

The [clean Boolean vote](../clean-vote/) needs a different argument because it perturbs the relevant correlations. For a construction using modified labels see [margin-vote](../margin-vote/).

Run `bash build.sh` to build the PDF. Run `python3 verification/check.py` to enumerate the required Fourier coordinates on three blocks and check a residual example.
