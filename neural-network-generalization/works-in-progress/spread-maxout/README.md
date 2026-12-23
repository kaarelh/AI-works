# Learning Boolean circuits with a normalized maxout prior

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Numerical checks](verification/check.py)

A maxout neuron takes the larger of two linear forms. With true encoded as $+1$, the NAND of two bits is the maximum of their negatives. This lets a network compute a layered Boolean circuit exactly, with any extra width used to make copies of each wire.

For a teacher with $H$ stages, width $C$ and $d$ input bits, a sufficient number of independent examples is, up to logarithms,

$$
\frac{H^5 C + H^4(d+1)/C + \log(1/\delta)}{\varepsilon}.
$$

With probability at least $1-\delta$, the posterior gives the right label with margin above $1/4$ and probability above $2/3$ on all but an $\varepsilon$ fraction of test inputs. The same sample works for all learner widths $N\ge C$ and Gaussian scales $0<t\le1$. Training requires signed margins above $1/2$. An additional prior restriction to absolute margins above $1/2$ everywhere is optional.

**What changes in the model?** The prior draws Gaussian weights, gives all internal rows in a layer a shared Euclidean radius and clips every row to unit $\ell_1$ norm. This keeps errors from growing through the layers and favors rows that spread their weight over many inputs. The learner needs neither the teacher width nor a grouping of neurons into copies. The teacher uses NAND, copy and negation gates, counting any constant and delay wires within its width.

Theorem 1 covers every fit with the specified row norm bounds. Theorem 2 explains why the posterior concentrates on such fits. The argument leaves efficient training and generalization under unnormalized Gaussian weights open.

Run `./build.sh` with pdfLaTeX to rebuild the paper. Run `python3 verification/check.py` with NumPy to reproduce the [small checks](verification/check.txt). The mathematical proofs have no Lean formalization.
