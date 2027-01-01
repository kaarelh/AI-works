# Gradient descent learns every odd rule on four hidden bits

[Paper](paper.pdf) · [TeX](source/paper.tex) · [Computer-assisted proof](source/certificate.tex) · [Interval checker](verification/check.py) · [Output](verification/check.txt)

Suppose a label depends on four unknown bits among $d$ independent fair signs. A wide tanh network trained on squared loss learns the rule to vanishing test mean squared error in its **first nonlinear transition** exactly when the rule is odd under simultaneous negation of all inputs. The guarantee allows an arbitrary vanishing fraction of label errors.

Adding **a trainable bias to each hidden neuron** gives strong learning of every Boolean rule on three unknown bits. To see why, multiply each input, including the constant coordinate, and its label by an independent fair sign. This turns any rule on three bits into an odd one on four and preserves the sample loss for every choice of weights.

## A selector

If the third and fourth bits agree, output the first bit. Otherwise output the second. The last two bits have no individual correlation with the label. The best linear predictor misses half the squared signal.

The [first nonlinear feature theorem](../first-feature/) reduces the next stage to learning the residual with a single tanh neuron. In the selector, [two unwanted cubic coefficients](source/pairs.tex) must vanish while the other two stay nonzero. No finite weights solve this within the symmetry of the flow. Nevertheless the parameters leave every bounded set and the error tends to zero.

## Regime and proof

The learner has one hidden layer of width $\lceil d^{2+\alpha}\rceil$ for fixed $0<\alpha\le .01$. All weights have independent Gaussian fan-in initialization and a common inverse polynomial step size at most $d^{-600}$. Training uses full-batch gradient descent on a fixed sample of at least $d^{3+\epsilon}$ examples for fixed $\epsilon>0$. The sample size is polynomial. The stopping rule in Theorem 1 monitors the displacement of the hidden weights. Its time budget is of order $d^2/\log^2 d$ in units of steps times step size.

The proof reduces the odd four-bit functions to four new [small gradient flows](source/reduction.tex) plus previously studied cases. An interval calculation confines the flows to small neighborhoods at specified times. Analytic arguments then prove convergence, including an [argument near finite parameters](source/cases.tex) for the two asymmetric three-plus-one cases.

Run `bash build.sh` to rebuild the PDF. Reproduce the proof checks with `OPENBLAS_NUM_THREADS=1 python3 -B verification/check.py` using NumPy, SciPy, SymPy and python-flint 0.8.0. SciPy proposes approximate paths. Arb interval arithmetic checks the bounds independently of the solver's accuracy estimates. These calculations are part of the proof of the entry lemma.
