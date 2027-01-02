# When angular fluctuations decide the next feature

[Paper](paper.pdf) · [Selection law](source/result.tex) · [Escape calculation](source/escape.tex) · [Numerical checks](verification/check.py)

A near miss on the first feature has already gained substantial weight. What if the next residual has **zero cubic correlation in exactly that direction**?

We study the small-neuron differential equation used to analyze wide tanh networks. Suppose the first cubic has a unique nondegenerate peak and the next cubic vanishes there with nonzero gradient. Under the paper's angular hypotheses, the runner-up goes on to make the next discovery. At width $m$ the additional delay is a fraction of order $\log\log m/\log m$ of the first waiting time. Its limiting law is exponential. This is longer than the $1/\log m$ scale for a [nonvanishing correlation](../memory-law/).

The neuron has a small random angular displacement from the peak. The new field amplifies it until one of two paths emerges. For fixed coefficients and the stated simple zero, the two signs are equally likely. Perturbations on a scale calculated from the previous curvature give a transition to biased selection. A [multilinear example](source/illustration.tex) illustrates this effect. The joint theorem covers a fixed finite sequence of such switches.

This paper treats the comparison dynamics and their stability. A training result requires control of how the large neurons fit their respective features.

Use `bash build.sh` to rebuild the PDF. Use `python3 verification/check.py` with SciPy to check a scalar time calculation and simulate the limiting spacing and sign formulas. The [recorded output](verification/check.txt) illustrates the limiting law.
