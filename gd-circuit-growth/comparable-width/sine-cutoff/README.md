# Joint learning of Boolean rules at Gaussian fan-in initialization

[Paper](paper.pdf) · [Statement](source/intro.tex) · [Proof of the speed advantage](source/flow.tex) · [Checks](verification/)

A fully connected network with three equal hidden widths trains all four arrays at one rate on squared loss. The inputs are independent fair signs with one appended constant. Each label can be any signed Boolean function of the inputs. **Every array starts with independent Gaussian entries of variance reciprocal to fan-in**, including the readout.

For a fixed odd cutoff $k$, the prediction by a polynomial deadline approaches the entire Fourier projection onto products of at most $k$ input bits. No higher-degree component of nonvanishing size appears through that deadline. Thus

- vanishing test MSE for some fixed cutoff is equivalent to agreement up to vanishing probability with a function of a bounded number of bits,
- if each tolerance can use its own cutoff, the criterion is approximation to each such tolerance by bounded-degree polynomials.

## Why train two hidden matrices?

For a parity of $k$ bits, or any rule supported on degrees $k-1,k$, the full system learns the numerical labels. Freeze either of the last two hidden matrices or just the readout and there is no constant improvement over predicting zero by the same deadline. Training the initial linearization also fails.

The proof follows a trainable matrix product in the directions supplied by the target's Fourier components. As the product grows, the loss decreases faster. The two upper tanh layers have order-one random preactivations, so even their activation derivatives fluctuate substantially across inputs. The [joint estimate on those derivatives](source/masks.tex) controls reuse of the same random matrix in the forward and backward computations.

## Scope

The first activation is a sine whose frequency grows as $\sqrt{\log d}$ with a constant depending on $k$. This makes the initial features on two random examples nearly uncorrelated, while retaining inverse-polynomial signals at fixed Fourier levels. The next two activations are tanh. A fixed readout multiplier, the time budget and the sufficient resource exponents depend on $k$. Both sample size and width can be polynomial, with either much larger than the other. The powers are very large.

The conclusion is specific to this regime. The same analysis has yet to establish such a cutoff for three standard tanh layers with fan-in variance throughout.
