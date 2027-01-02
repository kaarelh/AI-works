# When a vanishing signal triggers a constant gain in gradient descent

[Paper](paper.pdf) · [Target](source/target.tex) · [Delay](source/race.tex) · [Growth](source/growth.tex) · [Boolean version](source/boolean.tex) · [Exact checks](verification/check.py) · [Output](verification/check.txt)

A neuron that almost made the first discovery can use a weak signal to reach a much stronger one. This limits the [next-gain equivalence](../next-gain/) when the target changes with dimension.

Write $L=\log m$ for width $m$. After the first fit the remaining cubic has strength $\varepsilon_d\to0$ bounded below by an inverse power of $L$. An optimizer moving each hidden row through distance at most $m^{-1/6}$ can improve the test square by only $\Theta(\varepsilon_d^2)$, even with arbitrary readouts. Continued training achieves a constant improvement. The additional time in units of the first-discovery scale, multiplied by $L\varepsilon_d^2$, converges to a constant times an exponential random variable.

Thus if $\sqrt L\,\varepsilon_d$ diverges the gain occurs quickly, if it goes to zero the gain takes longer than any fixed multiple of the original scale, and at a positive finite limit the delay remains random. The example uses a ten-bit regression target or a deterministic Boolean function on $O(\log\log m)$ bits. A degree-five correlation drives the later part of growth.

Build with `bash build.sh` and reproduce the tangent determinant and cubic checks with `python3 verification/check.py`. The estimates for the training path are analytic.
