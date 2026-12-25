# One learning rate for a tree of unknown Boolean gates

[Paper](paper.pdf) · [Model and results](source/paper.tex) · [Gradient](source/branches.tex) · [Optimization](source/motion.tex) · [ReLU features](source/transition.tex) · [Loss comparison](source/descent.tex) · [Lower bounds](source/lower.tex)

**Which hidden gates can a network learn from one final label?** Take a known tree of fixed fan-in on uniform independent input signs. At each node allow a different unknown odd Boolean function. A residual network gets one squared loss at the root and uses a common small rate on all its Gaussian-initialized trainable weights. It learns every hidden bit up to orientation, with uniformly accurate final prediction, if each gate above the bottom is correlated with every one of its inputs. Arbitrary odd bottom gates work, including parity. A missing correlation above the bottom keeps the output bounded away from the labels throughout the training window.

The result applies to full-batch gradient descent on one polynomial sample and to online SGD. It holds at every width above a logarithmic threshold. At larger polynomial widths full-batch training also decreases both empirical and population loss at each update. At any of these widths initial tangent features have essentially no predictive power in mean squared error.

## How the architecture uses confidence

Each node has a fixed linear connection and a nonlinear branch. Once its children send signs, a local ReLU feature selects their pattern. A bank of trainable tanh channels learns the answer for that pattern. Before a child is confident its ancestors transmit gradients through the linear connections. On these examples the teaching signal reaching the child is the product of the relevant correlations along its path to the root.

This is a specialized architecture. It includes a fixed feature for each antipodal pair of local input patterns, a clip and a narrow transition region. A single randomly varying rate is shared by all layers at each step. The characterization is specific to this architecture and time window. It does not classify arbitrary fully connected networks.

## A sharp SGD example

In a tree of depth $L$, take five-bit negative parity except that on unanimous inputs the gate returns the common bit. Use this rule or its signed variants above the bottom. The magnitude of every singleton coefficient there is $1/8$. With the paper's rate proportional to $1/L$, order $L\,64^L$ online examples suffice for fixed accuracy and confidence. With $o(L\,64^L)$ examples the test mean squared error stays near one and sign accuracy stays near one half. This is a bound for that training algorithm.

## Verification

Run `bash build.sh` for the PDF and `python verification/check.py` for the [finite checks](verification/check.py) using NumPy. The [recorded output](verification/check.txt) includes directional derivative checks and a nine-bit example trained on the whole cube. Its moderate width is enough for exact hidden bits in that run. It exhibits small increases in loss along the way, illustrating the distinction between recovery and the separate large-width descent theorem. The proofs have no Lean formalization.
