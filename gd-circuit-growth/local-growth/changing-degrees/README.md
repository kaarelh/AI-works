# Successive discoveries at different degrees in one tanh network

[Paper (PDF)](paper.pdf) · [Theorem](source/main.tex) · [Examples](source/examples.tex) · [Local optimization](source/static.tex) · [Waiting times](source/arrival.tex) · [Check](verification/check.py) · [Output](verification/check.txt)

A single network can first learn a feature at degree three and then make a further constant improvement on a degree-five residual. More generally this holds for every fixed pair of odd degrees $3\le k<l$. The network keeps the same width, step size and training set, and all parameters continue to train.

The first discovery takes order $(d/\log m)^{k-1}$ time, in updates times step size. After the first neuron settles, the residual has a new leading degree $l$. An optimizer allowed to move each neuron a small distance can now detect the next constant gain at radius $m^{-1/(2l)}$. Training also makes this gain, with two different waiting times in the examples.

* **Fresh inputs.** A parity on $l$ previously unused bits takes order $(d/\log m)^{l-1}$ additional time.
* **Same direction.** The runner-up in the first competition has a head start. It learns the next feature faster by a factor of order $(\log m)^{(l-1)/(k-1)}$. The paper gives the limiting distribution.

The result requires a stable first fit and exact cancellation of specified lower coefficients. It proves the next gain and leaves the final fit open. The width is slightly above $d^{k-1}$ and the sample size is at least $d^{l+\epsilon}$, larger than the parameter count. For repeated discoveries at a single degree see [the general comparison](../general-discoveries/) and [three possible delays](../second-clock/).

Run `bash build.sh` and `python3 verification/check.py`. The exact arithmetic check constructs an orthogonal higher-degree residual in the same direction on finite cubes. The checks do not certify a range of slopes for the capture test.
