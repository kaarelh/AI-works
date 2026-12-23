# Gradient descent learns exponentially many bent functions under one near-uniform input law

[Paper](paper.pdf) · [Proof](source/paper.tex)

One training distribution works for a family of Boolean functions indexed by an unknown balanced vector of $k$ signs. Each target has a circuit of size $O(k)$. Any two disagree on exactly half the uniform cube. These are *bent functions*, meaning every Fourier coefficient has the same small magnitude $2^{-k/2}$.

The input is uniform except that with probability $1/k$ it is a string of equal bits with one bit reversed. Its label reveals one of the hidden signs. Finding all signs directly requires only $O(k^2\log k)$ examples at fixed confidence. The question is whether a fully connected neural network trained by gradient descent can use that information.

## What the network learns

At every finite width at least $C k^2\log k$, full-batch hinge-loss gradient descent on a two-layer tanh network learns to fixed accuracy and confidence under **uniform test inputs** using $O(k^{11}\log k)$ examples. A single gradient step creates neurons that test different thresholds of the hidden signed sum. These neurons stay saturated while both layers train to unit margin. The fitted network tolerates simultaneous preactivation disturbances of inverse-polynomial RMS.

The displacement from Gaussian initialization is polynomial in a weighted norm. By contrast the affine linearization at initialization needs exponential displacement to attain small uniform hinge loss. This comparison concerns prediction with margin.

## Scope

The construction uses $k$ congruent to two modulo eight, a large constant-in-time step in mean-field coordinates, initial bias variance one, and the rare informative examples in training. The law is independent of the target. The theorem gives a separate high-probability guarantee at each target and width. Training on entirely uniform bits is outside its scope.

The paper gives a mathematical proof without Lean verification. Run `bash build.sh` to rebuild the PDF.
