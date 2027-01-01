# Learning overlapping rules one neuron at a time

[Paper](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

**A wide tanh network trained on binary labels can recover several hidden rules even if the same bit matters for all of them.** For example, take several unknown groups of four private bits and a single bit shared by every group. A teacher averages tanh votes of the five bits in each group, giving each bit the same weight. Theorem 1 identifies the order and times at which gradient descent learns these rules. One neuron learns each entire weight vector and readout, up to simultaneous sign change.

The theorem covers two kinds of overlap, both with a fixed number of rules.

- In a **forest of five-bit votes**, the graph linking each vote to each of its five bits has no cycles. A shared bit can have full weight. The result allows arbitrary small fixed changes of all the weights and readouts around either of two specified families, including [votes with weights of magnitude `log 2`](../five-signs/).
- For a broader class of rules, each pair may share one bit and the overlap graph can have cycles. These rules must satisfy three conditions on their private bits, and shared weights must be small. Applications include the [analytic five-bit family](../five-analytic/) with larger private weights.

The inputs are independent uniform signs. The learner is a one-hidden-layer tanh network with independent Gaussian fan-in initialization. All parameters use one step size on squared loss on one reused sample. Width grows slightly faster than the square of input dimension and sample size can grow slightly faster than its cube. Test mean squared error against the conditional mean vanishes at a fixed stopping time. For a class of misspecified targets the paper also computes the residual error and proves a local optimality guarantee.

**An example with deterministic labels** uses an address to select one hidden Boolean rule on each input. Each address bit is the product of four other input bits. The network learns the average of all the rules and misses the address dependence at the stated time. Its test error still beats every linear combination of initial features and their parameter derivatives.

The proof extends the [successive discovery argument](../successive/). The challenge posed by a shared bit is that several neurons can nearly learn the same rule. After one succeeds, the others still have large weights on some of its bits. The paper shows why these competitors do not disrupt later discoveries.

Run `./build.sh` with pdfLaTeX to rebuild. Run `python3 verification/check.py` with NumPy for finite illustrations of the algebra and overlap conditions. The proof does not rely on these numerical illustrations.
