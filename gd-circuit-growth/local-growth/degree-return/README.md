# A wide tanh network can return to a lower degree after learning a feature

[Paper](paper.pdf) · [Boolean example](source/return.tex) · [General recursion](source/tree.tex) · [Construction](source/construction.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

A neuron that improves the prediction of a fifth-degree signal can introduce a third-degree error. The network can then learn to correct its own mistake. We construct deterministic Boolean targets with this behavior for every pair of fixed odd degrees $3\le k<l$. The three opportunities for improvement occur at degrees $k,l,k$.

For $k=3$ and $l=5$ the sequence looks like this. The time column gives the scale of the delay from each fit, counting updates times step size. The last delay has an explicit random leading factor.

| What is left to learn? | Critical radius per neuron | Training time |
|---|---|---|
| First tanh rule | $m^{-1/6}$ | $(d/\log d)^2$ |
| Degree-five signal on a different block | $m^{-1/10}$ | $(d/\log d)^4$ |
| Cubic error introduced by fitting that signal | $m^{-1/6}$ | $(d/\log d)^2/\sqrt{\log d}$ |

The neuron that came second in the degree-five competition wins the final race with probability tending to one. The last two neurons point along the same block with opposite readout signs. The theorem gives three constant improvements. It leaves the eventual fit to the entire truth table open.

A second theorem extends the [fixed-degree recursion](../general-discoveries/) to changes in either direction. At a stable fit, a nonzero residual component at some degree from $k$ through $i$, a constant local gain at radius $m^{-1/(2i)}$ and a constant gain from training for $O((d/\log m)^{i-1})$ additional time are equivalent under the [tests](source/tree.tex). These include exact cancellations among low levels, conditions on critical directions and attraction to stable joint fits. The example verifies the required competition and capture estimates directly.

The width is $m=\lceil d^{k-1+\alpha}\rceil$ with $0<\alpha\le0.01$. This result needs $n\ge d^{l+\epsilon}$ examples, **more than the parameter count**. The same data, Gaussian initialization and small common step size are used throughout.

Run `bash build.sh` to rebuild and `python3 verification/check.py` for finite identities used in the construction. The analytic proof of the training result builds on the [change-of-degree analysis](../changing-degrees/).
