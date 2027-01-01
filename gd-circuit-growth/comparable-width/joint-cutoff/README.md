# A Fourier cutoff from joint learning in three equal-width tanh layers

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Checks](verification/)

Which Boolean functions can a network learn when two hidden matrices and the readout all have to change? For this family, the answer at a fixed odd cutoff $k$ is **exactly those with vanishing Fourier mass above degree $k$**. The test prediction approaches the entire low-degree projection, even when its error remains large. Allowing any fixed cutoff gives precisely the Boolean functions agreeing up to vanishing error with a function of a bounded number of bits.

The first layer has a trainable bias. The inputs are independent fair signs and the labels can be any signed Boolean function. All three hidden layers have the same width $m$. The first and third hidden matrices and the readout have independent Gaussian fan-in initialization. The **middle matrix starts smaller**, with standard deviation $1/m$. At $D=d^{k/2}$ and $L=\log\log d$, the final dot product carries a fixed multiplier $D/(L\sqrt m)$. All raw entries train simultaneously at one small learning rate on a single sample.

[A companion paper](../sine-cutoff/) obtains the same cutoff with ordinary Gaussian fan-in variance throughout, a sine first layer and two tanh layers.

## Why the last two hidden matrices matter

Consider a parity of $k$ bits, or any rule supported on the two highest levels $k-1,k$. The network fits it by the stated polynomial deadline. Freezing either of the last two hidden matrices or the readout prevents even a constant improvement in test MSE by then. So does training the initial linearization.

The upper tanh activations stay small on the data. The gain comes from three trainable arrays amplifying a direction together. The proof identifies a sharp transition in the combined two levels, at a time inversely proportional to the norm of the projection onto them. The same calculation gives an explicit profile of this transition.

## Scope

Both width and sample size can be polynomial, with either much larger than the other. The sufficient exponents are very large. The cutoff affects the learner's normalization as well as the resource bounds. These conclusions concern the stated time window and the small middle initialization. Whether they persist with fan-in variance in *every* matrix requires further analysis.
