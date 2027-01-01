# Which Boolean rules does a deep tanh network learn first?

[Paper](paper.pdf) · [Results](source/paper.tex) · [Normalized updates](source/reduction.tex) · [Initial signal](source/initial.tex) · [Delay](source/escape.tex) · [Alignment](source/alignment.tex) · [Fitting](source/energy.tex) · [Fixed votes and linearization](source/extensions.tex)

Among Boolean functions on independent fair signs with vanishing maximum absolute correlation with any bit, **the fastest class consists exactly of targets approaching regular halfspaces**. Equivalently, add up the squares of all the bit correlations. This sum must tend to $2/\pi$. The class includes majority on any growing unknown subset with arbitrary sign changes, even when a vanishing fraction of the labels have been changed.

## What “fastest” means

The network has two hidden tanh layers at Gaussian fan-in initialization. It uses learning rate one on every entry, one reused sample, squared loss, and a small fixed output multiplier. At width $m$ the output dot product is multiplied by $\sqrt{\kappa}/(R\sqrt{md})$, where $\kappa\approx0.367$ and $R$ diverges more slowly than $\log d$. For instance $R=\sqrt{\log d}$ works.

The earliest leading budget giving vanishing test mean squared error within this class is approximately $2.24\,dR\log d$ updates. Any fixed fraction less gives vanishing progress. The paper calculates the precise constant and the prediction throughout the transition. The thresholds on width and sample size are polynomial but very large.

The initial readout of a neuron and the projection of its random input onto the label direction are both small. They amplify one another. After this delay the second hidden layer aligns with the vote and its neurons saturate. Fitting the output scale then takes order $dR^2$ updates for each fixed fraction of the remaining amplitude. The first matrix moves little. The initial linearization makes vanishing progress throughout this interval.

No readout norm restriction or special stopping rule is used. These results classify the first transition. They leave open what general labels can be learned at later polynomial times. The paper also treats majority on a fixed odd number of bits and the fastest class without a restriction on the bit correlations, which consists of targets approaching a single signed bit.

With [three hidden layers](../three-layer-votes/) two square matrices amplify the bit correlations. In this model one can [allow extra training time for targets with weaker initial correlations](../moving-ridge/) and characterize success for monotone rules with small influences.

Run `bash build.sh` for the PDF and `python3 verification/check.py` with NumPy for the [finite checks](verification/check.py). They cover gradients, Gaussian constants, the bias transformation, spectral estimates, readout identities and a three-bit example of the limiting dynamics. [Recorded output](verification/check.txt). There is no Lean formalization.
