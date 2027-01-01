# How many examples does a tanh network need to learn parity?

[Paper](paper.pdf) · [Main theorem](source/paper.tex) · [Decision lists](source/orders.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

Use one hidden layer with independent Gaussian fan-in initialization and update all physical weights simultaneously on squared loss. At width $m=\lceil d^{k-1+\alpha}\rceil$, $|\alpha|\le0.01$, the sample can be as small as $\lceil d^{k+\epsilon}\rceil$ for any fixed $\epsilon>0$. For $\epsilon<\alpha$ there are polynomially fewer examples than trainable parameters.

With ordinary tanh, training learns an unknown product of **three, five or seven bits** to vanishing test mean squared error, even at a fixed label flip rate below one half when the reference is the conditional mean. The five- and seven-bit cases use the [interval proof](../monotonicity/). At any fixed odd degree $k\ge3$ the network gains a constant in test accuracy measured by squared loss, and sufficiently small fixed tanh slope gives vanishing error. The deadline is the first small fixed displacement of a hidden row plus $\log\log d$ in step-size units, asymptotic to a constant times $(d/\log d)^{k-1}$. The theorem specifies the constant and a small common learning rate.

The same empirical argument applies to [decoding a list](../chain/) and [testing the contribution of each stage](../list-impact/). For first improvements on general Boolean rules see [the first nonlinear feature](../first-feature/).

Run `bash build.sh` to rebuild. The check uses NumPy and SciPy to evaluate two expressions for the Gaussian derivative and the time constant.
