# When adding a third hidden layer prevents learning

[Paper](paper.pdf) · [Theorem and mechanism](source/paper.tex) · [First gradient](source/first.tex) · [Fourth moments](source/spans.tex) · [Fresh Gaussian fields](source/reference.tex) · [Symmetry](source/symmetry.tex) · [Persistence](source/stability.tex)

Take a majority of any fixed odd number of hidden parity gates, each on a fixed even number of bits. Train a dense tanh network on squared loss with one reused sample, equal widths, independent Gaussian initialization and a single learning rate on all parameters.

- With **two hidden layers**, [the first projection result](../first-projection/) gives vanishing test mean squared error.
- With **three hidden layers**, the best test mean squared error in the same polynomial window is $1+o(1)$. A bounded linear readout of the second hidden layer would still achieve vanishing error.

Each update to a higher layer depends on the correlation between the previous layer’s features one step apart. A paired sign reversal of the first weights and the readout preserves one representation but flips the next. Their correlations vanish in the wide network. The learned second-layer distinctions then fail to reach the third layer.

The result covers a class of bounded Boolean juntas whose first nonzero Fourier degree is even. The global output scale is chosen using that degree. Other rates, longer training and classification by signs of small scores remain separate questions.

The [extension to every fixed depth](../all-depth-collapse/) uses a different argument to control later updates above the third layer.

Run `bash build.sh` with pdfLaTeX. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy to reproduce [the checks](verification/check.py) on the six-bit truth table. The script verifies the symmetry of the reference fields and finite differences of the actual gradient. [Recorded output](verification/check.txt). No Lean formalization.
