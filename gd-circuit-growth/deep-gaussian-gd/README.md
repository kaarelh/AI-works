# Gradient descent reaches stable fits in deep Gaussian tanh networks

[Paper](paper.pdf) · [Proof](source/paper.tex) · [Gradient concentration](source/spread.tex)

Consider a fully connected network with $H$ tanh layers of equal width $N$ on $d$ Boolean inputs. Use independent centered Gaussian weights of variances $1/d$, $1/N$ and $1/N^2$ at the first layer, internal layers and readout respectively. Train every parameter on hinge loss with the same step, a small constant times $H/N$.

Suppose the target admits a margin-one separator of squared norm $B$ in the **one-hidden-layer Gaussian tanh kernel**, on the support of the data. This includes fixed-degree polynomial threshold functions with polynomial coefficient cost.

- With high probability, at width at least a constant times $H^{10}B^2(d+\log(2H/\delta))$, the sum of the fractions of each batch violating unit margin is $O(B)$ in any order. Online learning makes at most this many mistakes.
- Cycling through $O((B+\log(1/\delta))/\varepsilon)$ IID examples until a pass without updates gives population violation probability at most $\varepsilon$ with high confidence.
- Squared displacement in the Gaussian energy metric is $O(HB)$. Any unit-margin fit tolerates arbitrary preactivation errors of RMS up to a small constant times $H^{-7}/\sqrt B$ in **every** layer simultaneously.
- A stronger width hypothesis with $H^{12}$ in place of $H^{10}$ guarantees that the [clean Jacobian checks](../../neural-network-generalization/works-in-progress/clean-gradients/) hold with polynomial cost at every iterate.

The number of examples has no depth factor. The width, step and stability guarantee depend on depth. The proof shows that depth preserves enough of the initial signal and the hidden weights barely move. A small circuit need not have small $B$. For instance parity on $k$ designated bits on the full cube requires $B$ at least the binomial coefficient $\binom{d}{k}$.

This gives a restricted class where the optimizer attains the hypotheses of the [local generalization theorem](../../neural-network-generalization/works-in-progress/training-stability/). For learning new features see [parity](../tanh-parity-anchors/) and [bent functions](../bent-functions/).

Conventional mathematical proof with AI review. No Lean formalization. Rebuild with `bash build.sh`.
