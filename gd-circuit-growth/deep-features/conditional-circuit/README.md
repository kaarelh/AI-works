# How gradient descent builds a circuit of conditional decisions

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Gaussian conditioning](source/exposure.tex) · [Gradient dynamics](source/dynamics.tex) · [Addressing examples](source/examples.tex)

A bit can be useless for prediction overall and decisive inside a particular group of examples. This network learns how to split the examples into groups, then which decisions to make in each group. It has dense hidden-to-hidden connections and also receives the raw input in each hidden layer. A single squared loss at the output trains all layers simultaneously.

## A test using only the rule and the input law

Start with the entire input support. In each current cell $C$, split by the sign of

$$
\mathbb E[YX\mid C]^\top x + \lambda\,\mathbb E[Y\mid C].
$$

Use $\lambda=1$ on the first split and $2$ thereafter. Keep the nonempty children and repeat.

Under a margin condition, the first gradient step gives the first hidden layer a different code on each child. At step $l$ the $l$th layer acquires the corresponding code for the cells after $l$ splits. Those codes are stable. With further training the output learns the mean label inside each final cell. This gives an exact test for vanishing test MSE. It works for any input law on signs, subject to the margin and cell mass bounds.

## Two hidden addressing tasks

- One family asks for the product of a switch and a bit chosen by an unknown address, with a weak signal for each address bit supplied by changes on a small fraction of inputs. The choice of payload bit can vary arbitrarily with the address. The network recovers all decisions and reaches vanishing test MSE. **Holding any one hidden layer fixed at initialization leaves MSE at least $1-o(1)$.** This freezes both the input connection and the mixing weights in that layer.
- In the second family each layer receives a designated block of inputs. After discovering a signed bit in each address block, the last layer learns an unknown majority for every address. A specified tie convention supplies the signals for the address bits. The network recovers the labels exactly in sign at logarithmic depth.

The rates are fixed throughout training. The proof uses hard tanh, strong saturation, very small Gaussian initial input weights, layerwise rate scaling and an extremely large polynomial width. The smallest initialization and some step sizes can be below inverse polynomial at growing depth. The rule is specific to these choices.

Run `bash build.sh` to rebuild. The [finite checks](verification/check.py) verify the conditional scores and the squared-loss gradient on small instances. [Recorded results](verification/check.txt). These checks do not simulate the very large widths of the theorem. The paper has no Lean formalization.
