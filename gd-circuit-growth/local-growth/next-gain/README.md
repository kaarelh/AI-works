# When does gradient descent find another feature?

[Paper](paper.pdf) · [Statement](source/paper.tex) · [History conditions](source/past.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

After one or more discoveries, do the local optimization and training tests still agree? For **fixed targets on a fixed number of bits, after regular earlier fits**, the answer is yes. Compute the residual after allowing the learned neurons and the linear part to adjust. The following are equivalent.

- The residual has a nonzero degree-three Walsh coefficient.
- An optimizer with the truth table can lower test squared error by a constant by moving each hidden row by at most $m^{-1/6}$ and refitting the readouts.
- Continuing ordinary gradient descent achieves a constant drop within a further $O(d^2/(\log m)^2)$ time.

Here $m=\lceil d^{2+\alpha}\rceil$ with fixed $0<\alpha\le0.01$. Training uses at least $d^{3+\epsilon}$ iid examples, one fixed training set, independent Gaussian fan-in weights, tanh, no biases and one small learning rate for all parameters. Time is the number of steps times the learning rate. The input bits are uniform. A zero cubic gives no further constant gain through time $d^2$.

A regular history has a bounded number of stable finite fits, with quantitative bounds on the approach and on the remaining neurons. No hypothesis about the next winner, gap, direction or final basin is required. Several neurons can grow together. The theorem concerns **whether** a gain occurs. It does not predict which feature wins or the size of the best gain.

Read [the recursive calculation](../regular-transitions/) for sufficient conditions for the history, [the local optimization formula](../stage-optimum/) for the value of the local gain and [the weak-signal example](../weak-trigger/) for a limitation when the target changes with dimension.

Build with `bash build.sh`. Run `python3 verification/check.py` to check a projected polynomial pair identity, the integrated error powers and the homogeneous lifetime scaling. The asymptotic estimates are written proofs.
