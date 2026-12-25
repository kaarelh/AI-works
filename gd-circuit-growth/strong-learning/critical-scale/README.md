# Fourier approximation and a nonlinear speedup in wide tanh networks

[Paper](paper.pdf) · [Main statements](source/paper.tex) · [Low-degree guarantee](source/approx.tex) · [Sharp time window](source/long.tex) · [Nonlinear speedup](source/speed.tex) · [Accuracy-dependent rule](source/budget.tex) · [Width-dependent scaling](source/discussion.tex)

How much of the Fourier approximation guarantee of a linearized network survives when gradient descent substantially changes the features? For example, one network normalization gives the **best affine predictor on every Boolean target** after $D\log D$ steps. The network stays close to this affine predictor up to a small constant times $D^2/\log D$ steps. At a larger constant times the same deadline, it [learns XOR](../parity-speedup/) to inverse-polynomial accuracy.

Use uniform bits, ordinary squared loss and a two-layer tanh network. Divide the input and the constant bias coordinate by $\sqrt D$, where $D=d+1$. Initialize all parameters as independent standard normals. Multiply the average of the neurons by $\Lambda$. Use a common optimizer step $10^{-3}m/\Lambda^2$ at width $m$, updating both layers throughout on one sample.

## Fixed multiplier as width increases

Fix an odd degree $k$ and write $\Lambda=H D^{k/2}$.

- **Approximation.** For every target, the test RMS after $D^k\operatorname{poly}(1/\varepsilon)$ steps is at most three times the Fourier tail RMS above degree $k$, plus the desired tolerance. The required $H$ is polynomial in inverse accuracy and independent of dimension. All functions of $k$ unknown bits are included, since the Fourier degree is then at most $k$.
- **Sharp time window.** Set $H=K(\log D)^{(k-1)/2}$ for a sufficiently large constant $K$. At degree one any constant $K>0$ works, including $K=1$ as in the opening example. From $D^k\log D$ through $c D^{k+1}/\log D$ steps, the predictor approaches the complete projection onto degrees zero through $k$. Vanishing error in that interval is equivalent to vanishing Fourier mass above $k$. The [parity result](../parity-speedup/) shows the upper time scale is sharp up to constant factors.
- **Faster progress on parity.** For three-bit parity at any fixed $H\ge1$, a fixed improvement in test MSE takes order $D^3/\log D$ updates. For five-bit parity it takes order $D^5/(\log D)^2$. The corresponding linearizations need order $D^3$ and $D^5$. The paper gives a range of $H$ and higher odd degrees as well. By odd extension to the bias coordinate the same results apply to parities on one fewer bit. This paper treats the first fixed improvement directly. The [companion paper](../parity-speedup/) establishes inverse-polynomial accuracy at these faster times.

## A criterion for learning at every accuracy

Use the same rule at all accuracies $\epsilon$. Multiply the average by $R D^{k/2}$ and allow $R D^k$ steps, with $R=(C/\epsilon)^b$. For a target family, some fixed $C,b\ge 1$ give test RMS at most $\epsilon$ at all tolerances if and only if, for some fixed $B$,

$$
\sum_{j>k,\ (j-k)\log(eD/j)>B\log(1/\epsilon)}\|P_j f\|_2^2\le\epsilon^2.
$$

Here $P_j$ projects onto degree $j$ after extending the cube by the sign of the bias bit. In particular the tail above degree $k$ must vanish at least polynomially in dimension. At fixed accuracy this rule allows the nonlinear speedup above. The converse uses the guarantee at smaller tolerances too. The [junta paper](../junta/) gives a simpler equivalent condition for Boolean targets. A degree-at-most-$k$ Boolean function must agree with the label outside an exponentially small fraction of inputs.

## Multiplier that grows with width

When $\Lambda=m^\gamma$ for fixed $0<\gamma<1/2$, requiring success at every width and sample size above polynomial thresholds leads to a simple criterion for arbitrary polynomial training times. The Fourier mass on extended-cube degrees with $j\log(eD/j)>B\log(D/\varepsilon)$ must be at most $\varepsilon^2$ for every tolerance, for some fixed $B$. At inverse-polynomial tolerance this inspects a bounded range of degrees. This last characterization uses the tangent regime at very large widths.

These results do not characterize unrestricted polynomial training at the mean-field average $\Lambda=1$. The polynomial thresholds on width and sample size in the proofs are conservative.

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with NumPy and SciPy. The [checks](verification/check.py) cover finite Walsh calculations, the Gaussian coefficient, the joint gradient, the growth equation and the affine transfer. The [recorded output](verification/check.txt) is included. They do not certify the asymptotic proofs.
