# Learning a recursive Boolean circuit in one gradient step

[Paper](paper.pdf) · [Main theorems](source/paper.tex) · [Gradient calculation](source/gradient.tex) · [Learning curve](source/transition.tex) · [Lower bounds](source/comparisons.tex)

A depthwise convolutional network learns **every level** of a signed recursive majority tree from the final labels alone. There are $d=3^L$ independent fair input bits. Each level groups neighboring triples and applies the same majority gate with unknown sign changes on its inputs. The signs can differ between levels.

The learner uses $L$ tanh layers and a fixed average over channels. Every channel has its own stride-three filter at each layer, with independent Gaussian entries of variance $1/3$. The full input has unit norm. One ordinary full-batch step on squared loss updates all the filters simultaneously. The step is large enough to saturate gates.

## The sample threshold

At odd depth and width $m=\lceil d^{4/3}\rceil$, with step $md^3$, the critical sample exponent is

$$
\alpha_*=\log_3(4e^2/3)=2.08233796\ldots
$$

| Number of examples | Limiting test MSE after the first step |
| --- | --- |
| A fixed power of $d$ below the critical exponent | 1 |
| $\lfloor d^{\alpha_*}\rfloor$ | 1/4 |
| A fixed power above the critical exponent | 0 |

The [full transition](source/paper.tex) has a Gaussian profile in log sample size. The conclusions persist through any polynomial number of later steps. At even depth, random orientations of the channels' answers cancel, so test MSE stays near one even above threshold.

**Both the weights and the representation matter.** Freezing even one entire level at initialization prevents vanishing test MSE, with arbitrary choices of filters elsewhere. The initial linearization at the indicated width has test MSE at least one up to a vanishing term for any polynomially bounded coefficients.

## Why the circuit appears

Each input correlation with the final label is a product of signed factors, one per level. The initial gradient of a shared filter contracts the correlation tensor with the other levels' random filters. The remaining direction identifies the desired gate at this level. A product of random scalar overlaps determines whether this signal rises above sampling noise. Analyzing two channels on the same training set explains why the channels dominated by noise average away.

The [general theorem](source/paper.tex) covers repeated odd gates whose linear Fourier part has no ties. For suitable polynomial sizes at odd depth, learning succeeds exactly when the sign of the linear Fourier part agrees with the gate. The input scaling and learning rate can depend on the gate class. Spatial weight sharing is essential to the argument. The example gives an exact description of one optimizer, and a direct search over the shared teacher signs would use far fewer samples.

Use `bash build.sh` to rebuild the PDF and `python3 verification/check.py` with NumPy to reproduce the [finite checks](verification/check.txt). These include the two-level gradient identities, a small three-level training experiment, and the channel statistics in the transition. The proof has no Lean formalization.
