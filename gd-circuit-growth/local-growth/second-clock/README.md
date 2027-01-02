# Three time scales for the second feature in a wide tanh network

[Paper (PDF)](paper.pdf) · [Theorem](source/main.tex) · [Angular exponent](source/jet.tex) · [Singular zeros](source/passive.tex) · [Transfer to gradient descent](source/transfer.tex) · [Check](verification/check.py) · [Output](verification/check.txt)

The first feature takes order $(d/\log m)^{k-1}$ time to learn. How long is the additional wait for another constant decrease in test mean squared error? Form the degree-$k$ polynomial $B$ of the residual after the first fit. Evaluate it at the maximizing directions of the first competition.

| What happens at those directions? | Scale of the additional wait relative to the first |
|---|---|
| $B$ is nonzero somewhere among them | $1/\log m$ |
| $B$ vanishes at all of them, but a gradient is nonzero | $\log\log m/\log m$ |
| Both vanish at every first peak and $B$ is nonzero elsewhere | Constant order |
| $B$ vanishes identically | No such gain in any fixed multiple of the first time scale |

The theorem gives the limiting laws and relates the gain to [local optimization](../stage-optimum/). It assumes nondegenerate first maxima and a stable first fit. The second residual polynomial is unrestricted within the fixed signal model, and the second neuron need not converge for the result to apply. For longer sequences see [the recursion](../general-discoveries/).

The learner is a one-hidden-layer tanh network on uniform signs with Gaussian fan-in initialization, width slightly above $d^{k-1}$ for odd $k\ge3$, and a shared step size. Each update uses the same training set. The nonlinear target uses a fixed number of individual bits or spread-out weighted sums of bits, or both.

Run `bash build.sh` and `python3 verification/check.py`. The finite checks cover the min-over-marks law and exponent inequalities.
