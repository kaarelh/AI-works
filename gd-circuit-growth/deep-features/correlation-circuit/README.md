# What circuit does gradient descent build in a deep pooling network?

[Paper](paper.pdf) · [Learning theorem](source/paper.tex) · [Gradient updates](source/dynamics.tex) · [Tree classification](source/trees.tex) · [Examples](source/examples.tex)

A layered graph specifies which inputs each hidden node can use. Starting with the raw bits, compute each subsequent feature as the sign of a weighted sum of its incoming features. Give each incoming feature weight equal to its correlation with the **final label**. Different nodes can reuse features.

Under a margin condition this rule predicts the hidden messages and the final answer of a network trained with ordinary squared loss. All rows start as independent Gaussians and train at a common rate on one reused sample. After each update another layer sends its learned messages to the next layer. The only supervised value is the final label.

**Repeated gates.** Consider a complete tree on uniform random bits. Each parent applies the same unknown odd Boolean gate to its input signs, with arbitrary sign changes on the edges. Assume the linear Fourier part of the gate has no ties. The network learns exactly if the sign of that linear part agrees with the gate on every input. Otherwise test MSE stays at least one up to a vanishing term as the tree grows.

- On signed recursive ternary majority with $d=3^L$ leaves, $L$ updates and $O(d^{\log_3 4}\log^3 d)$ examples suffice at fixed confidence. Even arbitrary coefficients on the initial tangent features leave MSE at least $1-(3/4)^{L-1}$.
- The threshold with weights $(1,1,1,2,2)$ is learned. For weights $(1,1,1,1,3)$ the learned tree uses only the fifth input to each gate and has label correlation $(7/8)^L$.
- The [examples](source/examples.tex) include unknown subsets at each node and a graph where two learned intermediate features each feed multiple parents.

**Scope.** The graph, clipping, soft thresholding and weak output skips are architectural choices. Gradients through the transmitted messages vanish during these dynamics. The skips carry the gradients while the messages carry information forward. The result leaves open whether similar behavior occurs without those skips. The general characterization requires each local score to have a margin everywhere on the input support or to have all coefficients zero.

Rebuild with `bash build.sh`. Run `python3 verification/check.py` with NumPy for [finite checks](verification/check.txt) of the two-level gradients, the shared-feature example and all odd gate truth tables through five bits. The mathematical proofs have no Lean formalization.
