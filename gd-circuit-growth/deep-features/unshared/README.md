# Learning an unshared Boolean tree by aligning the layers of a neural network

[Paper](paper.pdf) · [Main results](source/paper.tex) · [How alignment arises](source/alignment.tex) · [Nonlinear network](source/transfer.tex) · [Lower bounds](source/majority.tex)

Give a network $d=3^L$ independent uniform signs. The label comes from recursively taking majorities of triples, with arbitrary unknown sign changes at every edge. The network knows the grouping of the inputs. Its matrices are separate at every node, including at nodes in the same layer. It has $L$ tanh layers, independent Gaussian weights in fan-in coordinates, and a trainable linear readout. All parameters train simultaneously on the same sample and the same scalar squared loss.

**Three gradient steps learn the hidden gates and every label on the cube.** The required number of examples is of order $4^L\log d$ at any width above a large polynomial threshold. Each step uses one rate for all parameters, with a different rate at each step.

1. The first step still predicts almost zero. It aligns two vectors at each node, one obtained by passing the bit correlations forward and one obtained by backpropagation.
2. The larger second step saturates the hidden units. Each channel now computes the intended vote up to a channel sign. The alignment from step one lets the next node interpret those signs correctly.
3. The third step fits the output. The network retains the solution through polynomially many updates.

Omit step one, and test mean squared error stays at least $1-o(1)$ even with unlimited data. The same lower bound holds with the full schedule when the sample size falls below a small constant times $4^L\log d$. The low-sample bound holds for any fixed number of updates, and through polynomially many updates for odd sample sizes. At polynomial widths the initial affine linearization fails even with arbitrary coefficients.

## A criterion for arbitrary Boolean labels

Score each bottom gate using the individual input correlations with the label. At every subsequent gate, weight a child by the sum of **squared** bit correlations over the leaves below that child. Take the sign of each vote. Under an inverse-polynomial margin at every gate, the final prediction approaches the least-squares fit of the label to this single circuit output. Vanishing MSE is equivalent to vanishing disagreement with the circuit or its negative.

The result concerns a specified tree of connections, very wide layers, a small input scale and large polynomial learning rates. It leaves open what happens with standard small steps or an unknown graph.

## Verification

Run `bash build.sh` to rebuild the paper. The [finite checks](verification/check.py) use NumPy to verify alignment derivatives, all neural gradients and the Fourier branching law on nine bits. They also compare two training runs on the whole cube from the same initialization. Width six and a steeper second step were chosen to display the mechanism in this small example. This is an illustration, not a success-rate estimate. [Recorded output](verification/check.txt). The proofs have not been formalized in Lean.
