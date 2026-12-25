# A deterministic description of how wide tanh networks learn Boolean functions

[Paper](paper.pdf) · [Statements](source/paper.tex) · [Squared loss](source/square.tex) · [Hinge loss](source/hinge.tex) · [Polynomial times](source/long.tex)

What information about a random neuron survives training? For a wide network on uniform bits, we can replace its random initial input direction by **one additional Gaussian coordinate**. The coefficient of this coordinate is trainable. It tracks how much random variation the neuron retains as its weights become aligned with the target.

Take $X=(x,1)$ on $d$ bits, $D=d+1$, and average $m$ tanh neurons. The hidden weights start as independent Gaussians of variance $1/D$, the readouts as standard normals. Use full-batch gradient descent with the same learning rate on every parameter, reusing one training sample.

## Squared loss with an ordinary average at the output

Theorem 1 gives a deterministic recursion for the full predictor on any Boolean target. The only remaining initial parameter to average over is a scalar normal readout. Each step updates all features using the shared current residual. The result applies up to a small constant times the square root of $\log\min(D,m,n/D)$ in accumulated mean-field learning rate. This includes a growing number of constant steps and polynomially many smaller ones.

## A single curve for the first stage of hinge training

Divide the output by $R$ and train just long enough for the total absolute readout weight to reach at most one, the minimum needed for accurate Boolean values. All hinges stay active with high probability over this interval. With $G$ an independent standard normal, form

$$
H(v,r)=\mathbb E[f(X)\tanh(v^\top X+rG)].
$$

Follow gradient ascent in continuous time on this one function, starting at $(0,1)$. Call its value at time $s$ the correlation $h(s)$. Theorem 2 says that **vanishing mean squared test error is equivalent to $h(\theta R^2)\to1$ for every fixed $\theta>0$**. Width and $n/D$ must grow, and $R$ grows with $R^2=o(\log\min(D,n/D))$. The optimizer takes about $R^2 D^{1/8}$ updates.

For a fixed rule on $k$ unknown bits this test reduces to whether $h(s)\to1$ on a path in $k+2$ dimensions. The [longer-time theorem](source/long.tex) permits $R=D^{\alpha_k}$ for some positive exponent with $n\ge D^2$. For a halfspace it identifies a limiting Boolean rule $M$ and proves convergence of the score to $(\mathbb E fM)M$. The proof bounds the accumulated expansion along the path by controlling the positive eigenvalues of its Hessian.

- [Signed majority and regular halfspaces](source/examples.tex) pass. Even changing an arbitrary vanishing fraction of labels preserves this positive result. The [extension to longer deadlines](source/stable.tex) removes the upper bound on $R$ for these examples.
- [Some halfspaces fail](source/counterexample.tex). Take $k\ge16$ fixed and follow bit $x_0$ unless all $k$ other bits disagree with it. This is the sign of $(k-1)x_0+x_1+\cdots+x_k$. Training reinforces the main bit and the other weights stay too small. The score approaches $(1-2^{1-k})x_0$, giving sign error $2^{-k}$.

These are statements about the prescribed training regime. After the hinge turns off on part of the sample, the update directions change.

Run `bash build.sh` to rebuild with pdfLaTeX. The [finite checks](verification/check.py) reproduce the bounds and counts in the halfspace example with `python3 verification/check.py`. [Recorded results](verification/check.txt) are included.
