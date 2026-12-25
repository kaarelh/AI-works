# The first learning curve of a wide tanh network on any Boolean target

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Population proof](source/curve.tex) · [Finite-network transfer](source/transfer.tex)

How much can the first part of training tell us about a complicated Boolean target? For the normalization here, the entire leading-order test error curve depends on **one number**, the length $c$ of the vector of correlations of the label with the input bits and the constant function.

Write $D=d+1$ and feed $(x,1)/\sqrt D$ to an average of tanh neurons with independent standard Gaussian parameters. All weights train at the same constant rate in mean-field units, using full-batch squared loss on the same examples. For every Boolean target on uniform bits, through $D/\log^{32}D$ steps the network approaches a scalar multiple of the best affine predictor in population RMS. For fixed $\alpha$ between one half and one, after $D^\alpha$ steps the test mean squared error is $1-c^2+o(1)$.

If $c$ stays bounded below, a typical neuron undergoes a large change. The affine component emerges around $\sqrt D\log D$ steps, while the initial linearization would need order $D$. Learning the signs and learning the values differ even in this first phase. For majority of a growing number of bits the limiting sign error is zero, and the mean squared error tends to $1-2/\pi$.

## A finite-width comparison

![Measured and predicted mean squared errors on majority of 31, 127 and 511 bits](verification/majority.png)

Each curve uses one initialization, 192 neurons, $32D$ training examples reused at every step, 8,192 test points and mean-field rate 0.25. The dashed curve is the scalar recursion from the paper. The final test errors fall below the predicted errors by about 0.079, 0.036 and 0.019 respectively. These illustrative runs are far outside the quantitative guarantees of the asymptotic proof. The [data](verification/runs.csv) also include full parity and a rule that follows one bit three quarters of the time.

Run `bash build.sh` to build with pdfLaTeX. The [simulation](verification/experiment.py) uses NumPy. Run `python3 verification/experiment.py` to regenerate the data and `python3 verification/plot.py` with Matplotlib to produce the chart. Run `python3 verification/check.py` with NumPy and SciPy for [independent quadrature and curve checks](verification/check.py) against the saved data. See the [recorded output](verification/check.txt).
