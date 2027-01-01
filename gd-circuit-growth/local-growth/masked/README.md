# When does one emerging feature suffice for strong learning?

[Paper](paper.pdf) · [Main theorem](source/paper.tex) · [Criterion](source/criterion.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

The label is a Boolean rule $g$ multiplied by two unknown additional bits. Suppose $g$ has a nonvanishing amount of linear Fourier mass. At the first nonlinear transition one neuron specializes and the network's test mean squared error decreases by a constant. **The error vanishes at this stage exactly when $g$ approaches a signed input bit.** For a large majority inside the product the improvement is real, but a positive error remains.

This result applies around width $d^2$ on either side of that power and allows independent label flips, measuring error against the conditional mean. The proof reduces the trained network to one neuron with a linear correction. [A broader converse](../rigidity/) treats any rule with vanishing linear mass at widths just above $d^2$.

Run `bash build.sh` for the PDF. The standard-library Python check compares two formulas for the length of the majority coefficient vector.
