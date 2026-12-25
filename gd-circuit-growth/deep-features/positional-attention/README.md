# How positional attention discovers a hidden majority tree

[Paper](paper.pdf) · [Model](source/model.tex) · [Where the signal comes from](source/signal.tex) · [Learning proof](source/learn.tex)

A pair of bits reveals nothing about whether those bits are siblings in a hidden majority tree. The joint distribution of the two oriented bits and the label is identical for every pair. How can gradient descent learn where the wires go?

A position attends to the other positions using softmax and passes a combination of its own value and the attended value through tanh. Initially it sees the average of all the bits. The derivative of tanh depends on the product of the local bit and that average. Consequently the gradient of a positional score contains information about **three** bits, enough to tell a sibling from every other position.

For a tree of height $H$, the learner uses $H+1$ steps on the same squared loss and the same examples. One step orients the leaves. Each of the next $H$ discovers another level of the tree. With high probability it recovers the grouping at every level and gives the right sign on the whole cube, even with independent label flips at a rate up to a quarter.

- For $d=3^H$ leaves and groups of three, $O(d^{1+\log_3 4}\log^3 d)$ examples suffice.
- Different levels can have different odd arities, even growing ones. The learner knows these arities.
- The scores use centered positional queries and keys, with independent Gaussian initialization at any sufficiently large polynomial width. Training a score matrix directly also works, using $O(Hd^2)$ parameters.

This is a smooth model with a schedule that gives each layer one large step. The [earlier pair model](../attention/) has a common rate for ternary majority and uses a particular content-dependent score. The [triple model](../tensor-attention/) uses more parameters and can learn the later gates too.

Run `bash build.sh` to rebuild. The [finite checks](verification/check.py) compare both query and key gradients with finite differences, check the triple correlation formula, and train the ideal direct matrices on the nine-bit cube. [Recorded output](verification/check.txt). These checks use NumPy. There is no Lean formalization.
