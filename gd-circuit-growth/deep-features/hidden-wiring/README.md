# Gradient descent learns the gates and the wiring of a hidden Boolean tree

[Paper](paper.pdf) · [Learning rule](source/model.tex) · [Why the right group wins](source/tree.tex) · [Lower bounds](source/lower.tex)

Start with $d=3^H$ independent fair bits. Permute and flip them in an unknown way. Take the majority of each consecutive triple, then repeat until one bit remains. The learner sees only the original bits and the final label.

**In $H$ simultaneous gradient steps on squared loss, the network finds the whole hierarchy and predicts the correct answer on every input.** It needs $O(d^{\log_3 4}\log(d/\delta))$ examples for confidence $1-\delta$. The same conclusion holds with independent label flips at a fixed rate below a half.

Each position considers all triples containing it. A trainable table predicts the label from each possible triple, and a softmax selects tables with large total absolute weights. The first update gives a high score to triples whose best local prediction has high correlation with the final label. The true siblings win. After the update, every position holds the value of its own parent. The same mechanism then identifies groups of parents. There are no intermediate training labels, parameter resets or changes of step size.

## Scope

- For any fixed odd arity $q$, the result covers a repeated odd symmetric gate $g$ with squared single-bit correlation greater than $q^{-3}$. The gate is unknown. This includes a nonmonotone five-bit gate. Internal signs can be recovered up to their choice of orientation.
- For sufficiently large fixed arity, recursive majority takes $O(d^{1+\epsilon})$ examples at fixed confidence for any chosen $\epsilon>0$.
- The network explicitly tries every arity-$q$ group. It has $O_q(d^q\log d)$ parameters and uses a small Gaussian initialization, a residual connection, clipping and a large common step. The [attention result](../attention/) reduces the number of parameters at the cost of more training examples.
- The first grouping has a matching sample lower bound up to constants at polynomial confidence. This is a statement about recovering the groups with this update. The paper also gives a lower bound on the number of examples for exact learning by any method and comparisons with frozen layers, the initial linearization and lower-depth local computations.
- A separate theorem describes the network's answers on other input laws and Boolean rules when the local decisions have a gap.

Rebuild with `bash build.sh`. Run `python3 verification/check.py` for [finite checks](verification/check.py) of the correlations, gradients, hidden groups and all outputs on small cubes. [Recorded results](verification/check.txt). The mathematics has no Lean formalization.
