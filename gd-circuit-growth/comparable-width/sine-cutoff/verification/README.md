# Reproduction and numerical checks

Run `pdflatex -halt-on-error paper.tex` twice from [source](../source/) with TeX Live to rebuild the manuscript.

Run `python check.py` here with NumPy and SciPy. The [recorded output](check.txt) used NumPy 2.3.5 and SciPy 1.17.0.

[The script](check.py) independently computes the sine kernel on seven signs and checks the eigenvalues in adjacent pairs of Fourier levels. It compares the update in each trainable array to a directional finite difference. Finally it integrates the product equations on a small instance with one active direction, checking both matrix invariants and comparing the full system with three frozen runs. For that illustration the initial readout has been projected off the starting feature to make the initial prediction zero. The last check concerns the reduced equations. It does not simulate the full network at the theorem's resource scales.

These consistency checks do not certify the mathematical proof. The paper is a research draft, with no Lean formalization.
