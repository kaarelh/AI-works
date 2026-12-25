# How attention learns the wiring of a Boolean tree

[Paper](paper.pdf) · [Network and pair scores](source/paper.tex) · [Training](source/fit.tex) · [Statistical cost](source/cost.tex)

If an unknown permutation of the bits is followed by recursive ternary majority, how can attention find a group of three? Once the signs are oriented, every pair of distinct bits has exactly the same joint distribution with the label.

The gradient has access to a more informative statistic. Differentiating the softmax subtracts the average value. With the paper's centered positional matrix, this produces the correlation of the label with two centered bits times the **average bit**. The expectation of that quantity tells us how far up the tree those bits first meet.

At $d=3^H$, a first update orients the signs. Each of the next $H$ updates groups siblings and computes their majority. The learner recovers the hidden tree and gives the exact answer everywhere, with high probability from $O(d^{1+\log_3 4}\log d)$ examples at fixed confidence. It uses one attention head per layer, one sample and a common gradient step on squared loss. It tolerates independent label flips of probability up to a quarter.

| Model | Parameters | Sufficient examples at fixed confidence |
| --- | --- | --- |
| [Lookup tables](../hidden-wiring/) | $O(d^3\log d)$ | $O(d^{\log_3 4}\log d)$ |
| Pairwise attention | $O(d^2\log d)$ | $O(d^{1+\log_3 4}\log d)$ |

The comparison is for recursive ternary majority. The attention paper gives the limiting chance of distinguishing two candidate siblings from the pair scores. The extra factor in sample size comes from averaging over possible third bits. There is also a result for arbitrary fixed odd arity with layerwise rates. The model has clipped activations, small Gaussian initialization, a large step and a particular tie between a positional parameter and the content score. Generalization to conventional Transformer training remains open.

Run `bash build.sh` to regenerate the PDF. The [finite tests](verification/check.py) use NumPy to check the loss derivative and pair scores, and run the simultaneous updates on all 512 inputs of a small ternary tree and all 32 of a five-input gate. [Recorded results](verification/check.txt). The paper has no Lean formalization.
