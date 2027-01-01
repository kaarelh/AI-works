# When can a sum of overlapping gates fit Boolean labels?

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Finite illustrations](verification/check.py) · [Recorded output](verification/check.txt)

Suppose a predictor adds arbitrary odd functions of groups of independent fair bits, plus a linear correction. Any two groups may share at most one bit. Groups can have arbitrary size, and each bit can be used arbitrarily many times.

If the predictor fits Boolean labels with mean squared error ε, it suffices to **keep one gate** and refit the linear term to get error at most a constant times √ε. Away from signed single-bit targets the bound improves to a constant times ε. Two overlapping tanh gates show the square root is sharp for retaining one of the original gates.

There is **one exception** up to symmetries. Label the edges of a tetrahedron by six independent signs. For each vertex multiply the three incident signs. Negate one product, add all four and divide by two. This always gives a sign. The exceptional case requires four blocks with six distinct intersections, and the label must be within a constant times ε of that rule in mean square.

For tanh networks the exception is exactly what this overlap pattern adds to the [one-neuron list](../necessary/). The theorem concerns representability in mean square. It gives a necessary condition at any training stage that admits such an approximation. Optimization and sign accuracy are separate questions. In particular, [many discovered groups can predict the sign of a vote](../beyond-taylor/) even with positive limiting squared error.

## Reproduction

Run `bash build.sh` with pdfLaTeX. Run `python3 -B verification/check.py` using the standard library for exact calculations on the seven-line configuration, the four-neuron representation and the sharpness example. The proof is analytic and does not rely on these checks. It has no Lean formalization.
