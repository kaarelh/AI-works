# Successive discoveries at every odd degree in a wide tanh network

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [History and recursion](source/history.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

Choose a fixed odd $k\ge3$ and a width $m=\lceil d^{k-1+\alpha}\rceil$ for a fixed $0<\alpha\le0.01$. After the network has fitted earlier neurons and the lower odd degrees, these questions have the same answer at a regular stage.

- Can continued training achieve another constant improvement in test mean squared error within $O((d/\log m)^{k-1})$ time?
- Can an optimizer with the entire truth table achieve a constant improvement by moving each hidden row by at most $m^{-1/(2k)}$ and choosing readouts freely?
- Does the residual have any nonzero degree-$k$ coefficient?

The nonlinear target after projection uses a fixed number of unknown bits. Training uses one training set of at least $d^{k+\epsilon}$ examples. The [history conditions](source/history.tex) require earlier stable fits with quantitative bounds on the remaining rows. At higher degrees there is a condition on the maximum retained radius when we observe the fit. The next improvement needs no gap between competing arrivals.

The second theorem gives a recursive description under conditions on the winners and subsequent fits. [Several hidden tanh rules](../diffuse-degrees/) gives a family satisfying the conditions. This is a result for **successive discoveries at a chosen degree**. How a single training run can progress from one degree to a different one remains a separate question.

Build with `bash build.sh`. Run `python3 verification/check.py` for exact examples of the projected pairing formula, powers and clock checks. The proofs of the training estimates are analytic.
