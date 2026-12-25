# When the first Fourier tensor separates the labels

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Gradient descent theorem used here](../fourier-tensor/) · [Finite checks](verification/check.py) · [Recorded output](verification/check.txt)

The first nonzero Fourier level of an odd Boolean label defines a polynomial $p$. Each input $X$ determines a directional derivative $q_X(G)=X^\top\nabla p(G)$. A two-layer tanh network trained from a tiny Gaussian initialization can amplify that gradient in its first update. Which labels does the resulting representation let it learn?

## Structural criteria

**Polynomially many directions.** Two inputs with proportional derivative polynomials must receive equal predictions for a positive ratio and opposite predictions for a negative ratio. Under a polynomial bound on the number of directions and the integer coefficients needed to describe each one up to scale, these are the only constraints on nonzero derivatives. Theorem 1 gives a polynomial bound on the cost of realizing every compatible bounded predictor. It allows polynomials with shared factors.

**Weighted blocks.** Suppose $p$ factors as a product of linear forms on disjoint blocks. Compute their values on each input, with each form normalized to unit coefficient norm, and normalize the resulting vector to the unit sphere. Theorem 6 asks whether oppositely labeled points on this sphere have inverse-polynomial separation after discarding arbitrarily small inverse-polynomial mass. This criterion allows exponentially many distinct directions and arbitrary real weights.

The training corollaries above use a nondegeneracy condition. The leading polynomial and every directional derivative on the cube must have inverse-polynomial RMS under a standard Gaussian.

**Ties.** Theorem 8 gives an exact criterion for *every* rule on logarithmically many unknown bits under a small random rescaling of the inputs. The leading degree must stay bounded, and nonzero derivatives must obey the same proportionality test. At degree one, ties preclude strong learning. At higher degrees, tied patterns need only be labeled using the bits that occur in $p$. The rescaling is shared by all neurons and examples. The first step is normalized by the measured gradient size.

## Examples

- For a rule depending on logarithmically many unknown bits at fixed first degree, with every derivative nonzero, proportionality gives an exact test.
- A product of majorities on a fixed odd number of growing odd-sized blocks is learned. Changing the labels at small margins in just one block can force constant test error despite keeping the same leading polynomial up to a positive scalar.
- A rule returning the first agreeing pair of bits, multiplied by two independent bits, is learned with exponentially many distinct directions. A hidden-selector rule with similarly many directions has test MSE at least $2/3-o(1)$.
- In a ten-bit example the leading derivative vanishes on one input in 32. Random rescaling makes the labels learnable there. Changing only those labels to depend on other bits makes strong learning impossible with the same leading polynomial.

## Scope

Both layers train on ordinary squared loss over uniform bits, with identical rates and the same sample at every update. The result uses a polynomially small Gaussian initialization of all hidden parameters, a single large common step and polynomially many subsequent ordinary steps. Strong learning means inverse-polynomial test RMS error and failure probability of every prescribed order, at all sufficiently large polynomial widths and sample sizes and above. The proofs use the [first Fourier tensor theorem](../fourier-tensor/paper.pdf) for this specific schedule.

Run `./build.sh` with pdfLaTeX to rebuild. Run `python3 verification/check.py` for exact finite checks of the alternating sign construction, hemisphere eigenvalues, decision rules and the ten-bit tie example. These illustrate identities in the proof. The asymptotic results have no Lean verification.
