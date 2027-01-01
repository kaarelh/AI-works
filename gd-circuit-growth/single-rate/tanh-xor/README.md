# How a wide tanh network learns XOR at one learning rate

[Paper](paper.pdf) · [Statements](source/paper.tex) · [Choice of triple](source/ode.tex) · [Finite network](source/finite.tex) · [Proof of the prediction curve](source/fit.tex)

A dense tanh network learns the value of a parity of three unknown bits on the uniform cube. A constant input gives the two-bit XOR case. Every entry in both hidden matrices and the readout receives a simultaneous gradient step of size one on the same sample at every iteration. The first-order Taylor approximation at initialization makes vanishing progress at this deadline.

The network has two equally wide hidden layers, independent Gaussian fan-in initialization and a small fixed output multiplier. Its first matrix moves very little. The second-layer neurons select signed majorities on the useful triple. Their four possible orientations have equal limiting fractions and cancel the unwanted linear terms.

## When multiple triples predict the label

Suppose the singleton Fourier coefficients vanish and the nonzero cubic coefficients belong to a fixed number of disjoint triples, with magnitudes bounded below. Assume also that no fifth-order coefficient containing any such triple is nonzero. All higher levels are unrestricted. Up to a sufficiently slowly growing multiple of $d^7$ steps, the paper identifies the test prediction curve. It ends at the degree-three Fourier projection up to vanishing RMS. For a majority vote of three disjoint three-bit XORs the limiting mean squared error is one quarter.

The proof gives a selection probability for each triple from a finite system of ordinary differential equations. Both the random initial cubic projection of a neuron and its subsequent movement enter the choice. Restricting that neuron to a random linear function of the bits would omit these terms.

When bit correlations are appreciable, a [different scaling](../tanh-escape/) of the two-hidden-layer model learns many voting rules much earlier.

## Scope and reproduction

For XOR the paper gives an explicit deadline of $\lfloor d^7\log(d)/\kappa\rfloor$ updates, where $\kappa$ is approximately $0.367$. For general labels the prediction formula holds through any fixed multiple of $d^7$ steps, with a diagonal argument for the slowly growing multiplier. Performance at substantially longer times is open. The width and sample thresholds are independent and polynomial, with very large sufficient exponents.

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with NumPy to reproduce the [finite checks](verification/check.txt). The checks cover the signed-majority mixture, the three-gate example, the constants by quadrature, differential identities for the selection dynamics and one physical gradient update. The proof has no Lean verification.
