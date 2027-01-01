# Which symmetric Boolean rules does gradient descent learn first?

[Paper](paper.pdf) · [Source](source/paper.tex) · [Proof certificate](verification/check.py) · [Check output](verification/check.txt)

Choose any subset of the input bits, change any of their signs and count how many are positive. Suppose the conditional mean of a binary label is within vanishing root mean squared error of a function of this count. The learner knows none of the subset, signs or function.

In the [first nonlinear transition](../first-feature/paper.pdf) of a wide tanh network, the following three tests are equivalent.

1. Gradient descent learns the label to vanishing test mean squared error.
2. A single tanh neuron plus any linear function can approximate it to vanishing mean squared error.
3. Ties have vanishing probability and the label disagrees with one of the rules below on a vanishing fraction of examples. Either output sign is allowed.

| Subset size | Rules |
| --- | --- |
| Any | Majority of the signed bits |
| Three | Also parity |
| Five | Also majority with the answer reversed on both unanimous inputs |

For a growing subset only majority remains. The same characterization holds if one can choose the best iterate through the specified stopping time. The theorem concerns the prediction value against a fresh sign label, so vanishing noise is necessary.

The network has one hidden layer of width $d^{2+\alpha}$ rounded up, with $0<\alpha\le0.01$, independent Gaussian fan-in initialization, and one small step size for all weights. Training reuses at least $d^{3+\epsilon}$ independent examples on the uniform cube. The observation rule in the paper tracks the first hidden row to move a fixed distance, with an elapsed-time budget of order $d^2/\log^2 d$. Later features may change the conclusions.

## Proof and verification

The static converse uses [mixed derivatives on small restrictions](source/finite.tex) and [counts of alternating triples on arithmetic progressions](source/large.tex). The [training proof](source/positive.tex) applies results for [majority](../all-majority/paper.pdf), [parity](../single-neuron/paper.pdf) and [perturbations](../rigidity/paper.pdf). On the [five-bit exception](source/five.tex) the selected neuron has a limiting readout above six. The proof of convergence gives a local fit also for scaled versions of this rule.

Build with `bash build.sh` and pdfLaTeX. To verify the inequalities used for the five-bit flow, run the following from this directory using Python 3.10 or later with `python-flint==0.8.0` and a C++17 compiler named `g++`.

```sh
python3 verification/check.py
```

The [appendix](source/verification.tex) explains the rigorous Gaussian enclosures, adapted from [the five-bit tanh teacher](../five-signs/paper.pdf). The check builds a temporary table with [Arb](verification/make_table.py), verifies the [initial growth](verification/seed.py), and certifies the [trapping region](verification/check.cpp) with outward-rounded intervals. There is no Lean formalization.
