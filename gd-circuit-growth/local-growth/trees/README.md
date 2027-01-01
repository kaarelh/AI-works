# Which inputs does gradient descent discover next?

[Paper](paper.pdf) · [The rule](source/statement.tex) · [Examples](source/applications.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

Suppose one neuron has begun to learn a product involving a known set of bits. A further interaction can pull it toward an unseen bit when all the other inputs to that interaction already have some weight. A sum over rooted trees quantifies the strength of this signal. The same calculation bounds what happens to squared error if we remove those inputs by averaging them out of the trained predictor.

For the anchored targets in the [model](source/model.tex), compatible interaction signs give upper and lower bounds. In a fixed interaction system the inputs with a nonvanishing benefit are exactly those reached by starting with singletons and repeatedly marking the last missing input of a term. Opposite signs can cancel this signal. One growing example allows order $\log d/\log\log d$ successive discoveries at inverse-polynomial resolution.

This result concerns the first moving neuron in an ordinary wide tanh network. For training that recovers many distinct gates, see [successive discoveries](../successive/).

Run `bash build.sh` for the PDF. The standard-library check verifies the order factor and shows a finite cancellation between two paths.
