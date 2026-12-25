# A fixed learning rate teaches a tree of Boolean gates from its final labels

[Paper](paper.pdf) · [Model](source/paper.tex) · [Conditional signal](source/signal.tex) · [Finite widths and samples](source/precision.tex) · [Training](source/descent.tex) · [Tangent comparison](source/tangent.tex)

The input is a list of independent uniform signs. Each internal node of a known tree applies its own unknown odd Boolean rule to its children. Every gate above the bottom must correlate with each of its inputs. The bottom gates may even be parity. Only the final bit is labeled.

**One learning rate throughout training suffices.** With polynomially many examples and steps, simultaneous gradient descent learns every hidden bit exactly up to orientation. The final prediction is uniformly accurate. This holds at every width above a polynomial threshold, with one reused sample, and the total increases in empirical and population half squared loss can be made arbitrarily small. In a family of examples, polynomially bounded moves in the linearization at initialization leave test MSE near one.

Each site uses an ordinary tanh MLP, an additive linear shortcut and a hard-tanh scalar output. The lower sites have more channels, so they learn faster. The gradient reaching each site while its ancestors are still close to their shortcuts points toward its true bit, even for gates that are neither thresholds nor monotone. The rate is shared by all trainable parameters, and the algorithm never switches phases.

The theorem uses a small initial local readout and a large fixed width ratio between adjacent levels. The wiring is given. The internal tanh feature banks move little. The learned scalar outputs of the lower networks change the inputs of all higher ones. The result concerns this architecture and training rule.

## Verification

Run `bash build.sh` for the PDF and `python verification/check.py` with NumPy for the [finite checks](verification/check.py). The [recorded run](verification/check.txt) checks directional derivatives and trains on all 512 inputs of a nine-bit circuit. The three bottom gates compute parity, a single bit and majority. A single tanh hidden layer per site suffices in this example. The proof allows a larger constant number of layers. These checks are illustrations. The proof has no Lean formalization.
