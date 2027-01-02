# How a diffuse noise weight picks a single input bit

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Local growth guide](../)

The [Gaussian fitting example](../retained-noise/) has a local minimum that retains a large independent noise component. What happens when the underlying input is actually a sum of signs?

For the projected population gradient flow of one tanh neuron, at any such minimum with positive definite Hessian in the readout, signal and noise weights, a fourth-order effect favors concentrating the noise on individual bits. Starting with a uniform noise direction, a single bit reaches constant weight in asymptotic time `d/(4α log d)`, with an explicit positive constant `α`. The loss falls by a constant. The theorem also predicts which input bit grows. It leaves open whether a full trained network follows this motion on the same time scale.

Run `bash build.sh` to rebuild or `python3 verification/check.py` for an exact fourth-moment calculation and a numerical check of the leading angular equation. [Recorded output](verification/check.txt).
