# A linear signal survives every fixed depth at unit Gaussian gain

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Two-pattern law](source/scalar.tex) · [Contrast](source/contrast.tex) · [Induction over depth](source/tail.tex) · [Integration bounds](source/quadrature.tex) · [Growing votes](source/growing.tex)

Take a balanced Boolean label $f$ on independent uniform signs. Its least-squares linear prediction is $p(x)=\sum_i \mathbb E[X_i f(X)]x_i$. Suppose $|p|$ has a sufficiently large margin and its sign has correlation $\mu$ with the label bounded away from zero in magnitude.

**The network learns $\mu$ times the sign of $p$ at every fixed depth, with unit Gaussian gain.** Strong learning in test mean squared error occurs exactly when the sign recovers the label up to vanishing probability. This includes majority on any unknown odd subset of up to $d^{1-\xi}$ bits, for every fixed $0<\xi<1$. The previous [linear-signal theorem](../linear-signal/) allows a discrete set of possible exceptional gains at each depth. The present paper excludes one from those sets.

The network has tanh activations, equal hidden widths, independent initialization with variance equal to the reciprocal of fan-in in each hidden weight matrix, and unit bias variance. The fan-in factors for the upper matrices are explicit in the forward pass. All parameters receive the same step size on squared loss using one reused sample. A dimension-dependent output normalization sets the first-update scale. Width and sample size may vary independently above polynomial thresholds. The first theorem covers a fixed rule on a bounded number of bits with no ties in the linear prediction. The second allows the label to depend on all $d$ bits. It requires $|p|\ge d^{-b}$ outside a set of probability at most $\exp(-d^\xi)$ for some fixed $b<1/2$ and $\xi>0$. The first-update exponent must satisfy $(1+b)/3<\nu<1/2$. The second theorem covers **polynomial effective time**. At effective readout step one the sum of the squared errors against the projected label is bounded independently of $d$. For majority, after a constant number of steps the classification error is exponentially small in a power of $d$ for the rest of the window.

The proof divides each contrast by its incoming signal before estimating it. It bounds a finite list of Gaussian integrals, then treats **all** subsequent layers together using an analytic induction and a single interval bound. The interval estimates include both signs of the label correlation. The growing-vote proof combines the transfer estimates for the [two-pattern law](../linear-signal/), [training for polynomial time](../long-window/) and [bias-free weighted votes](../learned-vote/).

## Reproduction

Run `bash build.sh` with pdfLaTeX to build the manuscript. The [verification script](verification/verify.sh) takes a few minutes and writes the [bounds](verification/bounds.txt) to standard output. Run `bash verification/verify.sh` on x86-64 Linux with g++ and python-flint 0.9. The C++ interval routines assume ordinary rounded arithmetic with at least 64 significand bits in `long double`. The manuscript gives the quadrature errors and arithmetic assumptions. No Lean formalization.

- [Old moments and forward law](verification/forward.py)
- [Large-index integrals](verification/tail.py)
- [Joint forward and reverse integrals](verification/moments.cpp)
- [Reverse bounds for all terminal depths](verification/reverse.py)
- [Sign bounds](verification/signs.cpp) and [interval arithmetic](verification/ball.hpp)
