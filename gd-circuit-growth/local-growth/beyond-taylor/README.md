# Learning hidden gates beyond every fixed Taylor order

[Paper](paper.pdf) · [Source](source/paper.tex) · [Theorems](source/model.tex) · [Kernel comparison](source/kernels.tex) · [Example](verification/check.py)

A wide tanh network sees only the Boolean sign of a vote over disjoint hidden blocks. Each block has five strong inputs and a growing number of weak ones. Its vote is a tanh neuron with the linear part removed. Ordinary training recovers every input and sign of every gate. A stopping rule watches the first large row displacement. No gate parameters or extra labels are needed.

The trained sign has vanishing error, including with fixed independent label noise below one half. On clean training labels the squared error tends to $1-2/\pi$. A separate example compares raw squared error.

For any fixed polynomial width and expansion order, even the best linear combination of initial derivatives has sign error bounded away from zero. The result allows additional fixed-degree polynomial terms and standard deterministic kernel sections at polynomially many independent examples. The positive lower bound depends on the fixed choices and can be very small.

See [choice](../choice/) for the distribution of the discovery order. Run `bash build.sh` to build the PDF and `python3 verification/check.py` to compute limiting polynomial-threshold errors for one illustrative gate. The example does not certify that its choice of the weak weight lies in the learning theorem's neighborhood.
