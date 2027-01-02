# A learned feature that keeps its Gaussian noise

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Interval certificate](verification/check.py) · [Local growth guide](../)

Can a newly discovered neuron keep depending on its initial noise, even for a teacher using only one signal? In the projected fitting problem for a single Gaussian signal, the answer is yes. A finite sum of sines yields a stable mixed fit with nearly all the original Gaussian noise weight. The prescribed small-signal entrance converges to this fit. A single noise coefficient in the prediction carries variance of the same order as the improvement in loss.

The theorem concerns the limiting gradient flow of the readout, a signal weight and a noise weight. It leaves open how the noise direction evolves over a full interval between discoveries in a wide network. The [sign-coordinate case](../capture-minima/) has a different behavior at strict minima.

Run `bash build.sh` to rebuild and `python3 verification/check.py` to reproduce the [recorded bounds](verification/check.txt). The curvature certificate uses outward rounding and analytic Taylor and tail bounds described in the appendix.
