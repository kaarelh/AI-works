# Waiting times and generic directions at every odd degree

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Checks](verification/check.py) · [Local growth guide](../)

At width slightly above `d^(k−1)`, what is the law of successive discoveries for a fixed odd degree `k ≥ 3`? The first theorem gives the limiting competition among candidate neurons under changes of the degree-`k` polynomial. It includes the locations of the leading candidates left behind after the first fit, their waiting times and the order of the winners.

The second theorem verifies regularity of these competitions for almost every assignment of real conditional label means on sufficiently many fixed input bits. The claim is simultaneous across stable fitted centers satisfying a derivative test. No independence between the successive residuals is needed. For the actual training law the final section combines this with the [recursion for gradient descent](../successive-degrees/) and its separate test for capture by a new stable fit.

The [cubic crossing law](../memory-law/) and [cubic genericity theorem](../generic-discoveries/) give earlier special cases with additional details. The genericity results refer to densities of real labels and do not directly apply to Boolean truth tables.

Run `bash build.sh` to rebuild and `python3 verification/check.py` for exact checks of several finite rank witnesses. [Recorded output](verification/check.txt). The proofs for arbitrary degree are mathematical arguments.
