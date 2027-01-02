# The exact local gain at a higher degree and the cost of random features

[Paper](paper.pdf) · [Value theorem](source/model.tex) · [Sample bound](source/sample.tex) · [Transition](source/boundary.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

At a stable fit, let an optimizer adjust every hidden row by at most $r=u m^{-1/(2l)}$ to learn a degree-$l$ feature. For width $m=\lceil d^\beta\rceil$ with $0<\beta<l$ and fixed odd $l\ge3$, the optimum for targets on a fixed number of signs has a convex formula. It applies at successive fits, including a [change of degree](../degree-return/). The examples include old neurons with fixed readouts and a version with free readouts under an independence assumption.

The price of a new signal depends on how much of the random initial prediction the optimizer can cancel. For each lower odd level $t$ compare $mr^2$ with $d^{t-1}$.

- When the ratio tends to infinity by a polynomial factor, a vanishing fraction of the bank can synthesize any bounded-norm error on that level and cancel it.
- When it tends to zero by a polynomial factor, noise from that level contributes to the limiting cost even under adaptive row changes.
- At a constant ratio one must divide the available distance between signal and noise cancellation. The [parity example](source/edgeexample.tex) has a scalar optimization for this tradeoff.

For bounded labels the best training loss agrees with the best test loss to vanishing error if $n/(mdr^2)$ diverges. Every empirical near-minimizer then has near-optimal test loss. At initialization this last comparison holds for arbitrary bounded labels, without a finite-support assumption. At initialization this [sample threshold is sharp](source/sharp.tex) for the guarantee about all empirical near-minimizers. When the ratio stays bounded above and away from zero, parity on $l+2$ bits makes every such predictor suboptimal on fresh data. The [training dynamics](../general-discoveries/) and [minimax sample size](../stage-learning/) are separate questions.

Run `bash build.sh` and `python3 verification/check.py` to check the exponent partition, tensor constants and the scalar transition calculation. The proofs are analytic.
