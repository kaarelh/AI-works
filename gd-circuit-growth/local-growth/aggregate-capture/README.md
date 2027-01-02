# Stable fits after a discovery on bits and Gaussian signals

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Checks](verification/check.py) · [Local growth guide](../)

For a label on one or more distinguished bits and one or more Gaussian signals, a newly growing neuron also has access to a fresh Gaussian noise direction. Can the fitting test in [successive learning](../aggregate-directions/) be simplified?

For smooth random perturbations of the label, seeing a strict local minimum as a finite accumulation point suffices. Such minima discard the fresh noise and have positive definite Hessian. A strict-saddle alternative also holds for active stationary points under the size conditions in the paper. At degrees three and five the derivative test is automatic. All statements use the same perturbation for arbitrarily many finite fits.

This conclusion requires an available sign coordinate. With [only Gaussian inputs](../retained-noise/) a neuron can retain noise. The results here leave open whether the selected fitting trajectories always remain bounded or avoid saddles.

Run `bash build.sh` to rebuild and `python3 verification/check.py` for finite arithmetic checks. [Recorded output](verification/check.txt).
