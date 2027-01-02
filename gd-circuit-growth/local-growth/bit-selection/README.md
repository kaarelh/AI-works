# A wide network concentrates its noise weight on one input bit

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Checks](verification/check.py) · [Local growth guide](../)

This paper follows a wide tanh network whose first growing neuron keeps a nonzero noise weight at its limiting Gaussian fit. It studies a label on the normalized sum of uniform signs. A finite sum of sines satisfying the fit condition is constructed in [A learned feature that keeps its Gaussian noise](../retained-noise/).

The next improvement comes from **one bit chosen by the initial noise direction of the same neuron**. This bit has vanishing individual influence on the teacher. Its weight reaches constant size after a further time proportional to `d/log d`. We calculate the leading time constant and which bit wins. A local population optimizer can also get a constant gain at the intermediate fit.

The learner uses independent Gaussian initialization, width `ceil(d^(2 + ζ))` with `0 < ζ ≤ 0.0001`, ordinary simultaneous gradient descent, and one fixed training set of at least `d^6` pairs. This sample assumption is much stronger than the one for the first discovery. The [one-neuron calculation](../noise-localization/) explains the fourth-order incentive to concentrate. Here we estimate the additional force of the rest of the trained network precisely enough to follow the bit selection.

Run `bash build.sh` to rebuild the paper and `python3 verification/check.py` to reproduce the [recorded output](verification/check.txt). The exact computations check the sign of the profiled-energy formula on a finite instance, the cubic identities and selected exponent margins. They cover only these steps.
