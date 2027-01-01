# Every stage of a hidden decision list improves the prediction

[Paper](paper.pdf) · [LaTeX source](source/paper.tex) · [Numerical checks](verification/check.py) · [Recorded output](verification/check.txt)

Training sees only the final label of a Boolean decision list on hidden signed bits. The first block is the only one that appears in cubic correlations with the label. At the first fixed, sufficiently small displacement of any hidden row, the network's own prediction benefits from **every stage**, including the terminal bit. We measure the effect by averaging selected stages out of the prediction while keeping the test labels unchanged.

For example, if we erase stages 4 and 7, the first erased stage is 4. The test mean squared error increases by an amount bounded above and below by positive constants independent of the ambient dimension. In general the increase is $e^{-\Theta_\varepsilon(3^{j-1})}$ for first erased stage $j$, where $\varepsilon$ is the stopping displacement. The constants may be small. The list has $L=\lfloor\log\log d/(10\log 3)\rfloor$ ordinary stages and a terminal bit, so even at the end the effect is $d^{-o(1)}$.

## What the dynamics establish

- Each ordinary stage looks at the sum of eight signs. It can stop, pass along the next answer, or negate that answer. The probability of stopping is $7/16$. A fixed prefix therefore gives a good approximation for any fixed desired precision.
- One row in a fully connected tanh layer grows in the first visible direction. Earlier weights then create forces on later blocks. An integral estimate shows that the resulting alignment with unobserved stages pays for the added variance.
- The paper gives a limiting test-error equation and a constant improvement over the zero predictor at this stopping rule. The error is still close to one. Accuracy at much later times remains open for this family.

The network has one hidden layer of width $\lceil d^{7/4}\rceil$, Gaussian fan-in initialization and an unscaled linear output. Every weight trains by full-batch gradient descent on squared loss with one fixed step size. The powers of $d$ in the sample and step counts are very large. This is an asymptotic feature-learning result.

The [decision-list decoding paper](../chain/) treats a different family with rare stopping events and an explicit decoder. This proof draws on its initial symmetry argument and the [parity paper](../parity/) for selection and separation of one neuron.

## Reproduction

Run `./build.sh` to rebuild the PDF with pdfLaTeX. Run `python verification/check.py` with NumPy and SciPy to enumerate the local rule, compare the characteristic-function formula with direct expectations, and test the variance identity for all nonempty sets in a three-stage example. The illustrative weights are specified directly. These checks do not simulate the training theorem or verify its proof in Lean.
