# Learning odd cubics with two equal hidden widths

[Paper](paper.pdf) · [Source](source/paper.tex) · [Flow check](verification/check.py)

A tanh network of width $d^{13/4}$ in each hidden layer learns any Boolean label close to its degree-one and degree-three projection in mean square. The result holds with $n\ge d^{25/4}$ examples and one small learning rate on every entry. The second matrix moves a nonvanishing Frobenius distance, even after the fast fit of the low degrees.

The proof derives a matrix flow for high-degree components of the initial prediction. The [general-degree extension](../two-powers/) also reduces the sample requirement.

Run `bash build.sh` for the PDF and `python3 verification/check.py` to check dissipation of the reference energy on a small matrix.
