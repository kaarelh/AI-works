# Strong learning by gradient descent as a local test on label correlations

[Paper](paper.pdf) · [The test](source/test.tex) · [Proof](source/proof.tex) · [Limits of low-order measurements](source/degrees.tex) · [Hidden parity](source/parity.tex)

What is the shortest training schedule that gives a desired accuracy with high probability? The same schedule may have to work for many targets, widths and sample sizes.

Consider a statistic on distributions of weights and unlabeled training samples. Require it to equal one at Gaussian initialization and zero whenever the networks already satisfy all the desired test guarantees. Measure the **largest drop** the statistic can have across one legal update, starting from any collection of states. The infimum over these statistics is exactly the reciprocal of the shortest successful schedule length.

The theorem allows any prescribed compact set of rates, including a single constant rate. The optimizer updates all layers on ordinary squared loss. The condition uses linear correlations of the labels with network scores and derivatives. It needs no list of past errors and is exact even for a joint guarantee over the randomness in the sample and initialization.

The difficulty is the complexity of the statistics. Clipped polynomials in finitely many moments suffice, but their degree and size are unrestricted. In fact any fixed order of the transformed weight moments can miss even the obstruction for full parity. The formula supplies a way to prove lower bounds and a local characterization of learnability. It does not give a simple classification of individual circuits.

Run `bash build.sh` with pdfLaTeX or `python3 verification/check.py` with Python 3. The [finite checks](verification/check.py) exercise the joint budget calculation on a finite graph, a Legendre polynomial identity and matching moments under permutations. [Recorded output](verification/check.txt).
