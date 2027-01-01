# Learning parity of three hidden majorities at every fixed depth

[Paper](paper.pdf) · [Theorem and model](source/paper.tex) · [General criterion](source/criterion.tex) · [Propagation through depth](source/products.tex) · [Triangle calculation](source/triangle.tex)

Choose three disjoint groups of hidden bits. Take the majority vote in each group and return the parity of the three votes. Every group size can be any fixed odd number. The label has no signal at Fourier degrees zero through two.

A tanh network with independent Gaussian weights learns this rule **at every fixed hidden depth**, using one common gradient descent rate on all parameters and one reused sample on squared loss. All hidden widths are equal, and widths and sample sizes may be arbitrarily large above polynomial thresholds. The number of updates is polynomial with a polylogarithmic effective readout time.

At one or two hidden layers the ordinary unit variance factors work. At greater depths one common sufficiently small positive Gaussian standard deviation for all raw upper matrices suffices. This factor can depend on the fixed rule and depth, and stays fixed as input dimension grows. Whether the unit factor works at greater depths is open.

The same argument covers other odd local gates that equal the sign of their own least-squares linear projections. The proof reduces two correlations of a random polynomial sign to a triangle inequality. A [finite direction test](../finite-directions/) then transfers these signs through all hidden layers. The argument improves the variance choice for three-bit parity from successively chosen factors to a common one.

Run `bash build.sh` with pdfLaTeX to rebuild. Run `python3 verification/check.py` to reproduce the [exact checks](verification/check.py) of the triangle identity and a nine-bit example, with [output here](verification/check.txt). No Lean formalization.
