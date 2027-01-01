# Checks and reproduction

The proof is mathematical. The two Python scripts provide numerical consistency checks. They do not certify the theorem or its asymptotic estimates.

- [gradient.py](gradient.py) compares the raw-coordinate updates in all four arrays with directional differences of the loss. It also computes the initial first-layer kernel on seven bits by Gaussian quadrature and checks the pairing of adjacent degrees.
- [product.py](product.py) checks the finite matrix invariants, then integrates the ideal equations in the product coordinate at two finite truncations of the shift. It compares the scaled crossing times at three feedback strengths with the limiting formula. The estimated blowup time is about 1.4740462.

Run `python gradient.py` and `python product.py` here with NumPy and SciPy. The recorded [gradient](gradient.txt) and [product](product.txt) calculations use NumPy 2.3.5 and SciPy 1.17.0. Small numerical differences can occur across platforms.

For the PDF, run `bash build.sh` in the [paper directory](../) with a standard TeX Live installation. The manuscript is a research draft and has no Lean formalization.
