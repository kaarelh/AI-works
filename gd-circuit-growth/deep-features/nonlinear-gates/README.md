# Learning nonmonotone gates throughout a deep convolutional network

[Paper](paper.pdf) · [Main theorems](source/paper.tex) · [Local gate learning](source/kernel.tex) · [Gradient calculation](source/signal.tex) · [Training](source/training.tex) · [Sampling](source/sampling.tex) · [Initial features](source/lower.tex)

Take the parity of five inputs. Reverse the answer if their sum is $1$ or $-1$. This rule has correlation $-1/4$ with each bit, yet a linear threshold cannot represent it. Apply this rule to successive groups of five bits, then to groups of five answers, and so on.

**A tanh convolutional network can learn every gate using only the final label.** With $d=q^L$ independent uniform input signs, a network of $L$ blocks predicts the correct sign on the whole cube after $L$ gradient steps. At each level a fixed choice of signs on the channels reveals the corresponding hidden bit on at least 99% of channels for every input. The exceptional channels can depend on the input. Another $L$ steps give mean squared error $O(1/L)$.

The result allows an arbitrary unknown odd gate at each level, shared across sites. Above the bottom, at least one input to each gate must correlate with its output. The bottom gate can be pure odd parity. The learner knows the grouping.

The training rule focuses on one block per step, from the inputs toward the output. The block expands its inputs into many nonlinear features, so one gradient can distinguish all the local input patterns up to sign. A smaller gain at the end of each untrained block keeps the later activations nearly linear, letting the weak correlations pass back through many levels. A normalized step amplifies this signal. All parameters receive positive rates, with small updates outside the selected block.

The initialization is Gaussian with variance proportional to inverse fan-in. The constants can be very large and the gains differ within a block. At all widths $m\ge L^4$ and with fresh independent batches the sample bound is polynomial in $d$, independent of width. For a single reused sample we give a polynomial bound when the width is bounded by a fixed polynomial. At polylogarithmic widths the best linear fit to the initial predictor and its derivatives still has mean squared error at least $1-o(1)$.

## Verification

Run `bash build.sh` to rebuild the PDF. The [finite checks](verification/check.py) use Python 3 and NumPy. They verify gradients by finite differences and the leading gradient formula by exact averaging, examine the five-bit gate, and train on the whole nine-bit cube for a tree with bottom parity and top majority. The small example illustrates the mechanism. It does not estimate a sample threshold. [Recorded output](verification/check.txt). The proofs have no Lean formalization.
