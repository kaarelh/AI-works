# From the paper to the Lean proofs

[Paper](../paper-projection/linear-paulsen-projection.pdf) · [Real and complex theorem statements](README.md#theorem-statements) · [Verification](README.md#verification)

The upper bounds follow from the projection estimate in Theorem 3.1 and the reduction in Theorem 2.1. The lower bounds in Theorem 1.3 use a separate construction in Section 5.

| Theorem | Where the proof comes together |
| --- | --- |
| [1.1](../paper-projection/linear-paulsen-projection.tex#L156-L163) | [Equal norms](Paulsen/Dec23/PrintedReduction.lean#L86). The projection constant $17$ gives $2\cdot17+5=39$. |
| [1.2](../paper-projection/linear-paulsen-projection.tex#L179-L194) | [Prescribed row norms](Paulsen/Dec23/PrintedReduction.lean#L113). With $\eta=1-\max_i a_i$, the same reduction gives $2(8/\eta+1)+5=16/\eta+7$. |
| [1.3](../paper-projection/linear-paulsen-projection.tex#L216-L252) | [Prescribed row norms](Paulsen/Dec23/Sharpness.lean#L93), [integer sums](Paulsen/Dec23/Sharpness.lean#L131) and [the three equal-norm cases](Paulsen/Dec23/OneColumn.lean#L151). |
| [2.1](../paper-projection/linear-paulsen-projection.tex#L317-L335) | [From projections to frames](Paulsen/Dec23/PrintedReduction.lean#L72). A bound $C\delta d$ for projections gives $(2C+5)\varepsilon d$ for frames. |
| [3.1](../paper-projection/linear-paulsen-projection.tex#L462-L469) | [Projection bound](Paulsen/Dec23/Prescribed.lean#L39) for an arbitrary input projection, including [targets with zero entries](Paulsen/Dec23/ZeroTargets.lean#L47). |

## Reading the statements

Lean numbers the rows from zero, so `i.val < n₁` selects the first $n_1$ rows. The hypothesis `X.rank = d` says that the rows span the ambient space. The two positive semidefinite inequalities in [`IsNearlyParseval`](Paulsen/Dec23/FrameBasic.lean#L22-L24) express $(1-\varepsilon)I\preceq X^{\ast}X\preceq(1+\varepsilon)I$.

The [minima](Paulsen/Dec23/Minima.lean#L19-L26) $F_a$ and $G_a$ are `frameMin` and `projectionMin`. Both use the full squared Frobenius distance. Lean proves [feasibility](Paulsen/Dec23/Seed.lean#L78) from the target entries and their sum, then proves that the minima are attained for [frames](Paulsen/Dec23/Minima.lean#L51) and [projections](Paulsen/Dec23/Minima.lean#L81). The [variational objective](Paulsen/Dec23/TangentCheck.lean#L54) uses half this distance internally, with the coefficient adjusted accordingly.

## Section 2 and Appendix A

| Claim | Lean proof |
| --- | --- |
| 2.2 | [Distance between projections](Paulsen/Dec23/Reduction.lean#L33) gives the uniform bound $2d$. |
| [2.3](Paulsen/Dec23/PrintedReduction.lean#L121-L126) | [Parseval normalization](Paulsen/Dec23/Polar.lean#L178) gives a single frame satisfying both the row estimate and the $3\varepsilon d$ bound. |
| [2.4](Paulsen/Dec23/PrintedReduction.lean#L131-L137) | [Factorization and diagonal](Paulsen/Dec23/PrintedReduction.lean#L138-L142) and [the two inequalities](Paulsen/Dec23/PrintedReduction.lean#L18-L41) give $F_a(U)\le G_a(UU^{\ast})\le2F_a(U)$ for every Parseval factor $U$. |
| 2.5 | [Rank reduction](Paulsen/Dec23/RankReduction.lean#L90) passes to the complementary projection when $2d>n$. |

**[Claim 2.3](../paper-projection/linear-paulsen-projection.tex#L1247-L1293).** A [change of basis](Paulsen/Dec23/Polar.lean#L43) preserves $F_a$. Write $X_0V=U\Sigma$ using the [thin singular value decomposition](Paulsen/Dec23/Polar.lean#L70). The [coordinate bounds](Paulsen/Dec23/Polar.lean#L79) on $\sigma_k^2$ give the [row estimate](Paulsen/Dec23/Polar.lean#L88) without division by $1-\varepsilon$. For a minimizer $W$ at $U$, the [column expansion](Paulsen/Dec23/Polar.lean#L106), [bound](Paulsen/Dec23/Polar.lean#L133) on $\lVert I-\Sigma\rVert_F$ and [Cauchy–Schwarz estimate](Paulsen/Dec23/Polar.lean#L158) give $F_a(X_0)\le F_a(U)+3\varepsilon d$. Returning to the original coordinates gives the witness $UV^{\ast}$.

**[Claim 2.4](../paper-projection/linear-paulsen-projection.tex#L1295-L1337).** [Factor a minimizing projection](Paulsen/Dec23/Rectangular.lean#L32) as $WW^{\ast}$. [Independent basis changes](Paulsen/Dec23/Appendix.lean#L85) make $(UA)^{\ast}(WB)$ diagonal. The [projected column norms](Paulsen/Dec23/Appendix.lean#L98) give $0\le\sigma_k\le1$, so [the two distances](Paulsen/Dec23/Appendix.lean#L126) satisfy $2\sum_k(1-\sigma_k)\le2\sum_k(1-\sigma_k^2)$. For the reverse inequality, take a minimizing frame $X$. Using [Claim 2.2 in trace form](Paulsen/Dec23/Appendix.lean#L65), Lean proves the [exact identity](Paulsen/Dec23/Appendix.lean#L75)

```math
\lVert UU^{\ast}-XX^{\ast}\rVert_F^2
=2\lVert U-X\rVert_F^2-2\lVert I-U^{\ast}X\rVert_F^2.
```

Dropping the subtracted square gives $G_a(UU^{\ast})\le2F_a(U)$.

## Sections 3 and 4

The key step is to show that a [minimizer](Paulsen/Dec23/Compactness.lean#L81) of $\Phi$ has $H(P)=0$. If $H(P)>0$, the [tangent inequality](Paulsen/Dec23/Tangent.lean#L77) makes $P$ a minimizer of $\Psi$ as well. The rest of the proof studies $\Psi$ along [plane rotations](Paulsen/Dec23/Rotation.lean#L30).

| Passage | Lean proof |
| --- | --- |
| Claim 3.2 | [Positivity of the diagonal](Paulsen/Dec23/DiagonalPositivity.lean#L119) follows by comparing the two directions of rotation at a zero entry. |
| Claim 3.3 | [Stationarity](Paulsen/Dec23/Stationarity.lean#L120) gives the [gradient bound](Paulsen/Dec23/GradientBound.lean#L40) and hence the [estimate](Paulsen/Dec23/Contradiction.lean#L13) $\Gamma\le\eta H(P)$. |
| Claim 3.4 | The [sampling laws](Paulsen/Dec23/SamplingCheck.lean#L14-L40) give the expectations in [both averaging estimates](Paulsen/Dec23/SamplingCheck.lean#L113). |
| Section 4.1 | For the [linear term](Paulsen/Dec23/LinearTerm.lean#L96), the [Cauchy–Schwarz estimate](Paulsen/Dec23/PairEnergy.lean#L73) controls the sum over pairs. |
| Section 4.2 | For the [overlap term](Paulsen/Dec23/Overlap.lean#L127), the [variance inequality](Paulsen/Dec23/SamplingScalar.lean#L23) bounds the product of the positive and negative moments. |
| (3.4a) and (3.4b) | The [expected difference of the sampled weights](Paulsen/Dec23/MassBounds.lean#L97) and the [estimate for the two normalizing constants](Paulsen/Dec23/MassBounds.lean#L112) put both terms on the same scale. |

Combining [the bounds in (3.5) and (3.6)](Paulsen/Dec23/Contradiction.lean#L29-L57) makes the [expected second derivative](Paulsen/Dec23/PsiMean.lean#L28) strictly negative. At a minimum every such derivative is nonnegative. This [contradiction](Paulsen/Dec23/ProjectionBound.lean#L30) forces $H(P)=0$.

## Section 5

The construction moves as much squared norm as possible into a chosen set of rows while respecting the bounds on each row. A zero block then forces the resulting frame to be far from every frame with the prescribed squared row norms.

| Claim | Lean proof |
| --- | --- |
| 5.1 | [Distance between frames](Paulsen/Dec23/Blocks.lean#L108) uses the [block identity](Paulsen/Dec23/Blocks.lean#L36). |
| 5.2 | [Prescribing block norms](Paulsen/Dec23/MoveMass.lean#L51) requires splitting at most one column. |
| 5.3 | [Prescribing row norms](Paulsen/Dec23/Redistribute.lean#L117) uses rotations of pairs of rows. |
| 5.4 | [Preserving the zero block](Paulsen/Dec23/Capacity.lean#L104) amounts to applying Claim 5.3 separately to the two sets of rows. |

The [maximum transfer](Paulsen/Dec23/Capacity.lean#L47) is $\Delta$. If the targets in the chosen set sum to an integer $z$, the lower bound is $\Delta/2$ for $0<\varepsilon\le1$. For $0<\varepsilon\le\eta$, the [formula](Paulsen/Dec23/Sharpness.lean#L121) for $\Delta$ simplifies to $\varepsilon\min(z,d-z)$.

For equal norms and $d\ge2$, the [choice](Paulsen/Dec23/GcdChoice.lean#L38) of $n_1$ depends on $\gcd(d,n)$. The [coprime estimate](Paulsen/Dec23/EqualLower.lean#L33) uses $r<d/n$. For $d=1$, the [explicit unit vector](Paulsen/Dec23/OneColumn.lean#L62) gives the [bound](Paulsen/Dec23/OneColumn.lean#L139) $\varepsilon^2/6$.

## Section 6

The proofs over the two fields share the same code. Over $\mathbb C$, [varying the phase](Paulsen/Dec23/Stationarity.lean#L91) gives the full stationarity equation, and [bounding the squared real part](Paulsen/Dec23/Comparison.lean#L18) gives the required second derivative inequality. The [real examples](Paulsen/Dec23/RealWitness.lean#L26) also give lower bounds against complex comparison frames.

Choosing [orthonormal coordinates](Paulsen/Dec23/Coordinates.lean#L58) gives the [frame bounds](Paulsen/Dec23/PrintedHilbert.lean) and the [prescribed lower bound](Paulsen/Dec23/HilbertLower.lean#L31) in finite-dimensional Hilbert spaces.
