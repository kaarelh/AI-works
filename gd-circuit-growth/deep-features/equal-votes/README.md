# Equal widths can erase a learned tree of votes

[Paper](paper.pdf) · [Statement](source/paper.tex) · [Messages from the actual step](source/recursion.tex) · [Linear averaging](source/averaging.tex) · [Limit law](source/independence.tex)

**The bottom gates can all be learned in one gradient step while the final sign is asymptotically as accurate as a coin flip.** This happens when a growing number of consecutive levels immediately below the root have equal widths. It persists at arbitrarily large widths and sample sizes above polynomial thresholds.

Use the architecture of [One gradient step learns a tree of votes](../one-step-tree/README.md). The unknown gates are odd Boolean functions on bottom triples, followed by $H$ levels of signed majorities with a fixed odd arity. Inputs are independent uniform signs. The learner has the tree and the final labels. One gradient update of empirical squared loss trains all entries at the same rate, starting from independent Gaussian weights. The activation is tanh throughout or hard tanh throughout.

At depths $1$ through $J$ from the root the width is $m$. Beyond depth $J$, widths grow by a sufficiently large fixed factor per level toward the input. The extra wide bank on each raw triple and one small initial scale remain in place in every case.

- At $J=1$ the network recovers every sign on the whole cube with high probability.
- When $J\to\infty$ the test sign error tends to one half and the mean squared error tends to two. This includes equal site widths at every hidden level, $J=H$.
- Every site at depth at least $J$ still recovers its true bit on the whole cube, decoded along its initial backward vector. Taking $J=\lceil\sqrt H\rceil$ makes the number of these correctly learned levels almost the full depth.

## Why does this happen?

Two numbers per site describe the network after the step up to inverse-polynomial error. One measures activation along the backward vector and the other measures mean squared activation. The ratio of neighboring widths enters the recursion for the projected signal. In a long equal-width stretch the signal approaches linear averaging. After normalization, a Gaussian limit emerges independently of the desired bit, whose Fourier spectrum requires many distinct subtrees.

The result concerns the specified single update. It leaves open what further training can recover.

## Reproduction

Run `bash build.sh` with pdfLaTeX. Run `python3 verification/check.py` with Python 3 and NumPy and compare with [recorded output](verification/check.txt). The [checks](verification/check.py) use quadrature for Gaussian tanh expectations, verify finite moment identities and a voting margin for both activations, and enumerate the two-level ternary spectrum and characteristic function. They do not simulate the full training theorem. There is no Lean formalization.
