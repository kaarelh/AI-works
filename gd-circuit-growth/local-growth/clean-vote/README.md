# Learning a Boolean vote from its final label

[Paper](paper.pdf) · [Source](source/paper.tex) · [Exact check](verification/check.py)

Each unknown block of five signed bits contributes an integer score. The score is −289 times the sum of its ten triple products plus 531 times its five-way product. The only training label is the sign of the total. The same score arises by subtracting the linear part from a tanh neuron and rescaling.

A single hidden layer discovers a growing number of these gates in succession. At the specified time the sign error tends to zero and the mean squared error tends to $1-2/\pi$. The distinction matters because the output approaches a rescaled vote total.

Compare the [initial tangent space](../tangent-sign/), or see [larger gates](../beyond-taylor/) for a separation from expansions of every fixed order.

Run `bash build.sh` to build the PDF and `python3 verification/check.py` to check the integer identity on every input.
