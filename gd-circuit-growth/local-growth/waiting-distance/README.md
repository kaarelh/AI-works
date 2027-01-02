# How waiting for a feature changes the value of a local move

[Paper](paper.pdf) · [Results](source/results.tex) · [What the optimizer does](source/critical.tex) · [What training does](source/exit.tex) · [Change of degree](source/change.tex) · [Numerical checks](verification/check.py) · [Output](verification/check.txt)

Consider an ordinary Gaussian-initialized tanh network learning its next degree-$k$ feature. Compare gradient descent at its first exit from a ball with the best improvement available inside. Measure Euclidean distance within each neuron and take an $\ell^p$ norm over neurons.

**Two different transitions occur as the exponent approaches $2k$.** At radius $m^{1/(2k)}/\sqrt d$, suppose gradient descent selects a globally best direction and has a waiting time of order $(d/\log d)^{k-1}$, as at the first nonzero stage. Write $h=m^{1/p-1/(2k)}$.

| Range of $h$ | Fraction of the best possible gain achieved by training |
| --- | --- |
| $h$ grows faster than $(\log d)^{k-1}$ | Tends to zero. The wait uses the entire budget. |
| $h$ diverges more slowly than $(\log d)^{k-1}$ | Tends to one. Almost the entire budget goes to the incoming neuron. |
| $h$ has a fixed finite limit | Strictly less than one. An optimizer can profitably move many other neurons as well. |

The paper gives the limiting fractions between these cases, for both the original training data and fresh examples. It also compares at smaller and larger radii and covers the [second discovery on a slower clock](../changing-degrees/), when the same network changes the degree it is learning.

The theorem assumes the setting and arrival hypotheses of [successive discoveries](../general-discoveries/) or the separate mixture results. It combines the [critical-radius calculation](../critical-distance/) and the [comparison over a whole discovery](../phase-distance/). The comparison concerns small improvements that vanish with dimension.

Run `bash build.sh` to rebuild and `python3 verification/check.py` with NumPy for numerical checks of three-bit parity. The numerical integration has no certified error bound. The mathematical results have no formal verification.
