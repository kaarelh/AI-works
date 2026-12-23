# Gradient descent can learn a chain of hidden parities one step at a time

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Numerical checks](verification/check.py) · [Check output](verification/check.txt)

Choose one unknown signed bit in each of $k$ known blocks of $d$ independent uniform bits, with $k$ odd. Take successive products of the chosen bits. The only training label is the majority of these $k$ products. For three selected bits $a,b,c$, for example, the label is the sign of $a+ab+abc$.

**Gradient descent learns all the hidden choices from this one label per example.** With probability at least $1-\delta$, using $O(kd^2\log(kd/\delta))$ examples, the network computes the correct answer on the entire cube after $k$ full-batch steps. Every trainable weight receives an update at each step, using one step size and the same examples throughout.

After each odd step the prediction is exactly the majority of the products learned so far. From one odd step to the next accuracy increases by at least $1/(8k)$. Once a prefix product has been learned, multiplying it by the label gives a signal for the next bit. The transfer function keeps later blocks quiet until that signal is available.

Theorem 1 uses small independent Gaussian weights and works at every width, including a single row per block. Theorem 4 allows a Gaussian standard deviation within a logarithmic factor of fan-in scaling at sufficiently large polynomial widths. Both give a margin above $3/4$ under inverse-polynomial internal disturbances and polynomial weighted displacement from initialization. The initial linearization with polynomial displacement attains margin above $1/4$ on at most half the inputs up to a vanishing term.

**Scope.** The learner is a gated network with fixed block order, multiplication between blocks and a fixed vote. This architecture supplies the form of the circuit. The argument requires a signal for each successive choice, which would disappear if the label were just the final parity. The linearization comparison concerns a fixed positive margin. It leaves sign accuracy at arbitrarily small margins open.

Run `./build.sh` with pdfLaTeX to rebuild the paper and `python3 verification/check.py` with NumPy to check the gradient, small majority examples and full-cube updates. These are finite numerical checks. The proofs are mathematical and have no Lean formalization.
