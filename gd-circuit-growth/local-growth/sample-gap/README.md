# When a hidden layer is wider than the sample

[Paper](paper.pdf) · [Source](source/paper.tex) · [Example](verification/check.py)

For one hidden layer with width polynomially larger than the sample size, the low-degree part of the label is fitted and the high-degree part of the initial prediction persists. The result determines the limiting test error and rules out vanishing sign error even if the stopping time is chosen in hindsight. For two equal layers it gives a squared-error obstruction in a restricted width range. See [sign-floor](../sign-floor/) for additional depths and widths.

The scale that matters here is the number of neurons per layer. [Positive two-layer results](../two-powers/) allow the number of weights to exceed the number of examples by a power.

Run `bash build.sh` to build the PDF and `python3 verification/check.py` for the limiting errors of example targets at a degree-three cutoff.
