# How deep gradient descent learns trees of moments at Gaussian fan-in initialization

[Paper](paper.pdf) · [Setup and theorems](source/paper.tex) · [Growing-block hierarchy](source/examples.tex) · [Gaussian conditioning](source/gaussian.tex) · [Correlated copies](source/replicas.tex) · [Learning all the tree features](source/density.tex) · [Finite networks](source/finite.tex)

Which Boolean labels on uniform random bits can a wide network learn with linearly many examples at fixed accuracy? Take the best affine predictor of the label. Multiply several such scores together, optionally multiply by the label too, and take another best affine predictor. Repeat for $T$ rounds. The expressions are trees, and an early score can be used many times.

**For a dense tanh network with any fixed number of hidden layers at least two, $T$ simultaneous gradient steps followed by readout fitting attain exactly the approximation error by polynomials in those scores.** The size and coefficients of the expressions may depend on the desired accuracy and must stay bounded as dimension increases. Allowing any fixed number of updates gives a characterization with all layers training at every step.

- [Each step can reveal one new block](source/examples.tex) of a hidden decision rule. A block whose signed sum crosses a threshold passes on the answer on the remaining blocks, possibly reversing its sign. Otherwise it gives a fixed answer. The blocks can grow with dimension and even the number of blocks can diverge.
- Every hidden layer acquires all the distinctions in the tree criterion. Each use of a Gaussian matrix reveals new information in directions left unexplored by earlier uses. Backpropagation therefore gives the input layer nonlinear functions of the earlier scores. There is a rank guarantee for the changes to the interlayer matrices. The theorem leaves open whether freezing some of them would work just as well.
- The [input projections](source/replacement.tex) remain of order one as dimension grows. To track how they change during training, the proof compares [correlated copies](source/replicas.tex) of an auxiliary network. These copies are used only in the analysis.

## Scope

The input and interlayer weights start with independent Gaussian entries at variance equal to reciprocal fan-in. Biases start as standard Gaussians. The network averages its final neurons. The labels are equivalent to scaled one-hot vectors. Training uses ordinary squared loss, with one reused sample. All parameters use a common optimizer step in the stated parametrization during the first $T$ steps. For the unrestricted fixed-step result, further training uses a larger readout rate and a small positive hidden rate. There is no restriction on the relative growth of width and dimension. The constants can depend arbitrarily on accuracy. The result does not classify arbitrary polynomial training times.

Run `bash build.sh` with pdfLaTeX. The [finite checks](verification/check.py) use Python 3 and NumPy to test block formulas, update scaling, Gaussian matrix identities, Hermite projections and a moving-noise example. [Recorded output](verification/check.txt). The paper has no Lean formalization.
