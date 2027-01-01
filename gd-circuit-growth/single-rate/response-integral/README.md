# A scalar response integral for deep networks at every width and sample size

[Paper](paper.pdf) · [Response table](source/table.tex) · [Gaussian density](source/density.tex) · [Finite estimates](source/proof.tex) · [Sign error](source/signs.tex)

Consider a fully connected tanh network with Gaussian fan-in initialization, an averaged readout and one common learning rate. All layers train simultaneously on squared loss, using the same sample for polynomially many steps. The paper gives a necessary and sufficient condition for small test error with high probability over data and initialization, **above independent polynomial thresholds on width and sample size**.

The criterion is an integral. A proposed table describes predictions and inner products between activations and derivatives at different times. It drives one random row of the network. The row's characteristic function enforces consistency of the table. A Gaussian likelihood factor accounts for using each matrix in both directions repeatedly.

The dimension of the integral is independent of width, although the width enters its integrand. This is a mathematical characterization. The integral can be expensive to evaluate, with rapid oscillations and very large factors. The theorem gives finite bounds with accuracy slack even when the sample has repeated inputs or the queries are linearly dependent. The sign-error extension uses an independent validation list and a limit.

[Uniform compression](../compression/) provides the test-error guarantee. The [alternative criterion using scalar probes](../probe-dynamics/) removes width from the test under a different confidence requirement.

Run `bash build.sh` with pdfLaTeX. Run `python3 verification/check.py` with NumPy 2 for [finite checks](verification/check.py) of the likelihood formula, triangular change of variables and Fourier identity. [Recorded output](verification/check.txt). No Lean formalization.
