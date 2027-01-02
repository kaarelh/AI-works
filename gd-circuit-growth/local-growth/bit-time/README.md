# Fluctuations of the time to learn a noise bit

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Checks](verification/check.py) · [Local growth guide](../)

In the [bit-selection model](../bit-selection/), a neuron that has already grown can concentrate part of its diffuse noise on one random input bit. The waiting time is of order `d/log d`. After subtracting the drift identified here, its fluctuations have a reflected Gumbel law at scale `d/(log d)²`.

For the examples in [retained noise](../retained-noise/) and [the next discovery](../noise-feature/), the favored sign can be computed explicitly. Orient the neuron to have positive initial aggregate projection. The bit it picks has the most negative coordinate of its original noise direction. In the latter example, the waiting time fluctuation is asymptotically independent of the arrival times of the first neuron and its runner-up after their respective centerings and scalings.

The training theorem assumes width `ceil(d^(2+ζ))` for `0 < ζ ≤ 0.0001` and at least `d^6` examples on one fixed training set. It uses the mixed fit condition and quantitative bounds of the bit-selection paper.

Run `bash build.sh` to rebuild and `python3 verification/check.py` to reproduce the [recorded checks](verification/check.txt) of the series coefficients and Hermite identities. These checks cover only the indicated calculations.
