# Two equally wide tanh layers at any fixed odd degree

[Paper](paper.pdf) · [Source](source/paper.tex) · [Numerical check](verification/check.py)

Fix an odd $k\ge3$ and use $m=\lceil d^{k+\beta}\rceil$ for $0<\beta\le1/4$. With $n\ge m d^\epsilon$ examples and a sufficiently small common step, training learns the odd part of the conditional mean in **raw squared error** whenever that function has vanishing Fourier mass above $k$. This covers odd Boolean functions on $k$ bits with arbitrary fixed independent flip probability below one half.

The guarantee holds at diverging elapsed times up to a power of $d$. It gives a sufficient condition. Its mechanism differs from the [one-neuron discoveries](../first-feature/) at smaller widths. See also the [obstruction below width in sample size](../sample-gap/).

Run `bash build.sh` to build the PDF and `python3 verification/check.py` for Gaussian quadrature checking the two high-degree variances in the reference flow.
