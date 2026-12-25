# Learning a hidden Boolean circuit from nearly linearly many examples

[Paper](paper.pdf) · [The main results](source/paper.tex) · [Which gates work?](source/conditions.tex) · [Architecture](source/model.tex) · [Learning proof](source/proof.tex) · [Task families](source/examples.tex) · [Shallow lower bound](source/lower.tex)

How much of a hidden circuit can gradient descent discover if it only sees the answer at the last gate?

Take $d$ independent fair bits. Secretly permute and negate them, then group them in threes and take majorities. Group these signs and apply a new symmetric Boolean gate, then repeat. The learner knows the arity at each level, the type of the first gate and how to bin each subsequent sum. It has to identify the grouping at each level, orient the leaves and learn the values of all the higher gates. These can be highly nonmonotone.

**For explicit families with growing height $H$, the learner recovers the circuit in $2H-1$ full-batch gradient steps from $d^{1+o(1)}$ examples at fixed confidence.** With high probability the prediction is exactly right on every input, even with independent training label flips at rate up to a quarter. Each update uses the same final squared loss and the same optimizer rate.

On these tasks, any network with one hidden layer needs exponential total output variation even for a fixed improvement over predicting zero in mean squared error. This implies exponential width for ReLUs with polynomially bounded weights. The [variation paper](../tree-variation/) gives the general principle behind this comparison.

## A three-step example

Suppose there are just two levels. The final gate almost always multiplies the majorities. A thin band of changes to the rule supplies a weak label correlation.

1. Orient each input by the sign of its correlation with the label.
2. Given a query bit, attend to pairs of other bits. The gradient contains the correlation between the label and the product of all three signs. It identifies the two siblings. Each position now holds the correct majority.
3. Learn the final rule from the sum of the majorities.

At fixed confidence, $O(d\log d)$ samples times an arbitrarily slowly diverging factor suffice. Exact recovery requires $\Omega(d\log d)$ samples even for an unrestricted learner. This lower bound concerns recovering the rule everywhere.

## Scope

This model has a trainable scalar for every ordered triple at each routing layer. It uses $O(Hd^3)$ parameters, clipping with flat intervals, small Gaussian initialization, a large step and layer-dependent positional scaling. The flat intervals make the updates occur in sequence. The [pairwise head](../attention/) uses fewer parameters and has a different sample bound on recursive majority. The [dense leaky-ReLU paper](../leaky-separation/) makes an exponential comparison for a fully connected network with larger sample bounds.

Run `bash build.sh` to rebuild. The [checks](verification/check.py) verify the attention derivative, sibling scores and all three updates on the entire nine-bit cube with a ternary root. This is a small illustration where the gap can be checked directly. The asymptotic examples use growing root arity. [Recorded results](verification/check.txt). The proofs have no Lean formalization.
