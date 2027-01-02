# When a near miss helps to learn a higher-degree feature

[Paper](paper.pdf) · [Theorem](source/result.tex) · [Examples](source/examples.tex) · [Uniform estimate](source/marks.tex) · [Training comparison](source/transfer.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

Can a neuron that narrowly missed an earlier discovery still help if the new residual polynomial and its gradient both vanish at the old winning direction? At the [same degree](../second-clock/) the answer is no under the stated first-fit conditions. After a [rise of degree](../changing-degrees/), the larger size of the neuron may outweigh its nearly perfect alignment with the old feature.

For a symmetric first peak on $p$ bits, a change from degree three to five and a quadratic zero give a speedup by a factor of order $(\log m)^{1/2-1/(p-1)}$ at width $m$. With a cubic zero the speedup disappears. Both examples use the same first teacher. In the accelerated case **every fixed losing rank has positive limiting probability of winning next**. The paper gives the exponent for general degrees and the random law of the delay.

The theorem uses a unique nondegenerate first peak, stable capture, the lower-coefficient conditions of the two-degree analysis and at least $d^{l+\epsilon}$ examples for the higher degree $l$. It requires a nonvanishing leading term on the slow angular eigenspace in the accelerated case and a critical-point condition in the unaccelerated case. The [boundary analysis](../singular-boundary/) studies equality of the competing exponents.

Build with `bash build.sh`. Run `python3 verification/check.py` to check exponent identities and the two-coordinate integral. The asymptotic estimates are analytic.
