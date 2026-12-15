# A local prior for gradient descent on two-layer ReLU networks

[Paper](paper.pdf) · [Source](source/paper.tex) · [Appendix checks](verification/appendix-audit.md)

Both layers train simultaneously by gradient descent on hinge loss. The starting distribution over neurons assigns each neuron its share of the squared parameter norm. A comparison distribution pays relative entropy for concentrating on useful neurons. The other ingredient is coverage, which measures the progress these neurons can make when an input has insufficient margin. The resulting guarantees apply to individual examples in arbitrary order, repeated passes on an IID sample and full-batch training.

**What counts as useful?** A neuron must stay active on the regions it covers and make progress in specified directions. The first theorem supplies geometric tests at initialization. These tests require that every pair of oppositely labeled inputs have nonpositive inner product. The appendix allows some positive inner products by tracking the largest readout reached by each neuron.

**A separation from training only the readout.** Take two nearly perpendicular lines in each of $K$ mutually orthogonal planes. Each line has the same label on both rays and the two lines have opposite labels. The appendix proves $O(K)$ mistakes for every order at sufficiently large width. In the symmetric tilted example every affine readout of the frozen initial hidden layer has error at least one quarter under the specified law. A squared-dot-product kernel perceptron can also solve the task in $O(K)$ mistakes.

The initial energy distribution is a prior over neurons. For probabilities on functions and a comparison to NAND size, see [the gated network result](../gated-prior/).

Run `bash build.sh` to regenerate the PDF and `python verification/check_constants.py` for exact rational checks of the numerical inequalities in the appendix. The proof has undergone AI-agent mathematical review. It has no Lean formalization.
