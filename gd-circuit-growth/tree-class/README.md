# A tree criterion for Boolean learning with wide networks in linear sample size

[Paper](paper.pdf) · [Training rule](source/paper.tex) · [Upper bound](source/positive.tex) · [Gaussian comparison](source/gaussian.tex) · [Reference dynamics](source/tagging.tex) · [Lower bound](source/lower.tex) · [Gradient flow](source/time.tex) · [Examples](source/examples.tex)

Which sequences of Boolean functions on uniform bits can wide networks learn with $O(d)$ examples, at fixed accuracy and confidence? Here is a criterion without a bound on the number of relevant bits.

## The test

Start with the first correlation vector $v=\mathbb E[YX]$. Once several directions are available, form a new direction by taking the mean of $X$ on one label class, weighted by a product of projections onto those directions. Use unnormalized means. Every such calculation is a rooted tree. The children give the projections needed to compute the parent.

For $T$ rounds, ask how accurately a polynomial of projections from trees of height at most $T$ can approximate the target. For each tolerance the tree sizes, degrees and coefficients must be bounded independently of dimension.

**The best asymptotic root mean square error of a layerwise gradient learner is exactly this approximation error.** Each round takes Gaussian mixtures of previous input weights, initializes paired tanh neurons with opposite readouts, takes one gradient step on those input weights and retains both rows. The final predictor uses a scalar readout trained by gradient descent. It never receives a tree or a list of relevant variables.

The same **lower bound** applies to ordinary two-layer tanh networks with independent Gaussian initialization and all layers trained by full-batch squared-loss descent. It permits any width, a bounded number of mean-field steps, and even data-dependent final readouts with bounded RMS. A separate result gives a lower bound for adaptive schedules of bounded total time and for gradient flow. The sufficiency proof uses the mixing operation.

## What the criterion predicts

- A growing majority of hidden signed bits is learnable in one round. Its first correlation already specifies the correct direction.
- If the first correlation norm and the mean of the labels both tend to zero, the asymptotic squared error is one at every fixed round count. This includes parity on two or more bits.
- There is a strict hierarchy. On $k$ pairs of signs, stop at the first equal pair and output the product of preceding pair differences divided by two per factor. If no pair is equal, use the product over all pairs. The optimal squared error after $t<k$ rounds is $(3/4)2^{-t}$, dropping to zero at $k$ rounds.

The accuracy guarantee is required to persist with more samples and greater width. The classification statement uses a fixed positive test margin. The constants can be enormous. The paper gives no polynomial guarantee as accuracy tightens and no obstruction for total training time growing with dimension.

Rebuild with `bash build.sh`. Run `python3 verification/check.py` to reproduce [exact hierarchy checks and finite differences](verification/results.txt). The proofs are mathematical and have no Lean formalization.
