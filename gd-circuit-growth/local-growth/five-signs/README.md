# Recovering a five-bit tanh teacher at every readout scale up to one

[Paper](paper.pdf) · [Source](source/paper.tex) · [Verification driver](verification/check.py) · [Recorded output](verification/check.txt)

A teacher outputs a random sign whose conditional mean is $c\tanh((\log 2)S)$, where $S$ sums five unknown signed bits. For every fixed $0<c\le1$, full-batch gradient descent on a one-hidden-layer tanh network recovers the conditional mean in test mean square. Up to a joint sign change, one neuron recovers the teacher's readout and input weights.

* **Theorem 1** proves convergence of a projected one-neuron flow with a Gaussian coordinate, uniformly after a fixed small displacement as its initial signal tends to zero. The projection represents an optimal linear fit adjusting throughout the evolution.
* **Corollary 4** uses the [first-feature theorem](../first-feature/) to transfer the result to a wide network with Gaussian fan-in initialization, one rate for all weights and a single training sample. The network can have more parameters than examples.

The proof uses interval bounds. A [related analytic result](../five-analytic/) treats large teacher weights and sufficiently small readouts.

## Reproduction

Build the manuscript with `./build.sh` and pdfLaTeX. Run `python3 verification/check.py` with Python 3, `python-flint` (tested with 0.8.0) and a C++17 compiler available as `g++` with 128-bit integers.

The [table generator](verification/make_table.py) encloses Gaussian averages of tanh derivatives with Arb. The [small-signal check](verification/seed.py) removes vanishing factors by Taylor expansion. The [remaining checks](verification/check.cpp) use integer interval arithmetic and affine forms. All generated files are temporary. These computations verify inequalities across the regions in Section 2. No numerical solution of the differential equation is required.
