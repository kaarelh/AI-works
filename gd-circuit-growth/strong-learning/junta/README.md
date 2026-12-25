# When does gradient descent learn a Boolean function at every accuracy?

[Paper](paper.pdf) · [Main theorems](source/paper.tex) · [Boolean argument](source/boolean.tex) · [Gradient descent](source/training.tex) · [One prescribed width](source/onewidth.tex) · [Vanishing error](source/vanishing.tex)

For a family of Boolean rules on independent fair bits, ask whether a wide network can learn the values of the labels by gradient descent on squared loss. A **bounded junta** is a function of at most $K$ bits, where $K$ is fixed across dimensions. The learner does not know which bits they are.

Use a two-layer tanh network with independent standard Gaussian parameters. Divide the input, including the constant bias bit, by $\sqrt{d+1}$. Divide the sum of the $m$ neurons by $m^{1-\gamma}$ for fixed $0<\gamma<1/2$. Update every parameter at the same rate $10^{-3}m^{1-2\gamma}$ on a single sample. Require success above polynomial thresholds on both width and sample size.

**Theorem 1 gives three exact criteria.**

| Required test RMS | Necessary and sufficient agreement with a bounded junta |
| --- | --- |
| Tends to zero in polynomially many updates | The disagreement probability tends to zero. |
| At most $d^{-P}$ for every fixed $P$, with polynomial bounds allowed to depend on $P$ | Disagreement is smaller than every inverse power of $d$. |
| At most $\epsilon$ for every tolerance with one polynomial in $d$ and $1/\epsilon$ | Disagreement is at most $\exp(-c d)$ for some constant $c>0$. |

For example, an AND on $\lceil\sqrt d\rceil$ bits passes the second test but fails the third. Learning its rare positive cases to RMS half the square root of their probability takes $\exp(\Omega(\sqrt d\log d))$ updates at sufficiently large widths. An AND on all $d$ bits passes the third test because the accuracy needed to resolve its single positive input already permits an exponential number of steps.

## Where feature learning enters

Theorem 1 has a self-contained proof. Its necessity direction can use very large widths where the linearization is accurate. **Theorem 3** gives an all-accuracy version for just one prescribed polynomial width and sample size. With a time budget of $(d+1)^k$ times a polynomial in inverse accuracy, the approximating Boolean function must have degree at most $k$. Here $k$ is a fixed positive odd integer and the theorem specifies the relation between width and the time budget.

At this width and fixed accuracy there can be genuine nonlinear acceleration. Theorems 2 and 3 use the estimates in [Fourier approximation and a nonlinear speedup](../critical-scale/). Section 6 explains why the time allowed matters. A [separate parity calculation](../parity-speedup/) identifies a later transition even for the same architecture and multiplier.

None of these criteria classifies arbitrary polynomial training for the plain average of neurons. They concern the prediction of the values $-1,+1$ before taking signs.

Run `bash build.sh` with pdfLaTeX or `python3 verification/check.py` with Python 3. The [finite checks](verification/check.py) cover all three-bit Boolean functions, the eigenvalue calculation on small cubes and examples of the rare-exception inequality. [Recorded results](verification/check.txt).
