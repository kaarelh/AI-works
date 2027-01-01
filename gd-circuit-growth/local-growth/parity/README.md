# How a tanh neuron learns parity

[Paper](paper.pdf) · [Theorem](source/introduction.tex) · [Proof of selection](source/early.tex) · [Finite check](verification/check.py) · [Output](verification/check.txt)

A wide tanh network learns a product of three unknown signs on the uniform cube even though **every predictor in the initial tangent space has asymptotically unit error or worse**. Around elapsed time $(d/\log d)^2$ one row specializes in the three bits. The other rows compensate the linear terms of that neuron. All entries start at Gaussian fan-in scale and use a single learning rate on squared loss.

For any fixed odd degree $k\ge3$ the corresponding time scale is $(d/\log d)^{k-1}$. At width $d^{k-2+\beta}$ with $2/3<\beta<1$ the test mean squared error improves by a constant there. The proof gives vanishing error for all these degrees at sufficiently small fixed tanh slope, and for three bits at any slope. At unit slope [the interval proof](../monotonicity/) also gives vanishing error for five and seven bits.

This paper uses a very large polynomial sample to isolate the dynamics. For a smaller sample near width $d^{k-1}$, see [the reused-sample theorem](../sample-size/).

Run `bash build.sh` to rebuild the PDF. The Python 3 check uses only the standard library and tests the correction on the finite cube and the scalar time integral for equal squared coordinates.
