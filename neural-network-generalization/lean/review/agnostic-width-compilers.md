# Coefficient-independent Boolean compiler components

Both width-only papers use the Boolean compiler to replace their
arbitrary-coefficient ReLU comparison networks by bounded tanh
networks. The following proofs check components used by that
construction.

| Component | Lean declaration |
| --- | --- |
| Feasible finite real system with a spanning set of tight constraints | `exists_feasible_full_active_span` |
| Common denominator and uniformly bounded integer numerators from the tight constraints | `integer_feasible_bounded_of_spanning` |
| Exact preservation of an affine threshold, with ties assigned to false | `boolean_affine_integer_threshold` |
| Preservation of clipped affine values to precision `1/D`, with saturated values exact | `boolean_affine_clipped_rational` |
| ReLU preactivation path expansion and exact integer threshold for each activity bit | `BooleanFeatureExpansion.advance_evaluate`, `BooleanFeatureExpansion.activity_integer_encoding` |
| Exact embedding of affine biases, including the readout bias | `AffineReluTeacher.output_withConstantWire` |
| Boolean path expansion at the claimed size order for the entire affine teacher | `AffineReluTeacher.boolean_path_expansion` |
| Arithmetic carry lookahead and exact value of the resulting digits | `digitalCarry_eq_lookahead`, `digitalDigit_eq_lookahead`, `digitalDigits_partial_value` |
| Actual tanh realization of a layered threshold circuit, with exact constant wire and uniform raw readout envelope | `CountingCircuit.tanhWeights_raw_error`, `CountingCircuit.tanhWeights_raw_envelope` |
| Eight literal layers for weighted base-block addition with explicit width and fan-in | `countingBlockAdderLayers_run`, `countingBlockAdderLayers_width`, `countingBlockAdderLayers_fanIn` |
| Ten literal layers computing a signed affine comparison | `countedSignedComparisonLayers_correct` |
| Uniform-width padding for rectangular counting layers | `CountingLayers.uniformCircuit_run` |
| Tanh restoration with a common gain and explicit coefficient cap | `restoring_counting_gain`, `counting_tanhWeights_bounded` |
| Fixed-divisor dyadic approximation using a constant integer reciprocal | `fixedDivisorReadout_approximation` |
| Selected gamma gate marker mass proportional to precision divided by learner width | `gamma_marker_near_one` |
| Exact inactive gamma total and its small-ball lower bound | `gammaGate_sum_map`, `gamma_inactive_sum_small` |
| Polynomial interval mass for the actual Student factors | `centeredStudent_interval_lower` |

The integer encoding uses the determinant expansion to bound a unit
matrix determinant by a factorial. This retains the required
`O(k log(k+2))` bit length at dimension `k`. The rational output
encoding has the same bit bound plus the requested precision bits.
The carry construction uses base blocks, with an explicit
generate-and-propagate condition for the one-bit carry correction.

Parallel counting programs now compute every ReLU activity threshold
and carry the input features to a conjunction layer.
`AffineReluTeacher.counted_boolean_path_expansion` gives the complete
path-feature program in twelve layers per hidden layer plus one input
layer, with a coefficient-independent width and fan-in budget.
`modularAffineWeightedSum` and `countedWeightedSum_radix` compute digits
of signed affine values modulo a power of the radix. The Boolean compiler now realizes the complete clipped readout:
`AffineReluTeacher.boolean_tanh_compiler` has the paper's resource
bracket with numerical exponent 32 and depth threshold `32(h+1)`.
It gives uniform error at most `ε` on Boolean inputs, magnitude at
most `1+ε` there, and magnitude at most three on every real input.

The construction multiplies the signed rational numerator by a fixed
integer reciprocal in a modular word and retains high radix digits.
Thermometer bits make its signed linear readout have total coefficient
sum below two and offset magnitude at most one. The actual tanh
realization can copy those bits for arbitrary extra depth without
increasing its width or coefficient cap. The hierarchical-prior compiler now uses a binary decoder.
`AffineReluTeacher.counted_boolean_binary_compiler` has exactly
`t+1` output wires and error at most `5/2^t`. The raw counting trace
adds one permanently false wire and copies only those final wires
after the main computation.

`gamma_balanced_placement_mass` proves the width cancellation for
balanced placements in one gamma layer. For active width `m` and
marker precision `ε`, it bounds the mass of the union below by
`(k ε/(2m))^m (c/(m+1)) (ε/2)^θ`. The native readout now has its own complete comparison law in
`shared_raw_readout_comparison`. It conditions the actual latent prior
on the union of balanced readout windows, pays a width-independent KL
cost, and controls its uniform discrepancy from the desired readout
on the selected actual hidden features.
The native hidden layers also have verified joint windows.
`shared_raw_stack_window_mass` treats the original independent Student
and gamma factors, with disjoint placements at every selected layer
and a width-independent product lower bound.
`shared_raw_counting_comparison` conditions that joint law, verifies
uniform restoration on every Boolean input, and bounds the raw output
on all real inputs. It preserves the actual Gaussian bias and readout.
`shared_raw_boolean_affine_oracle` connects the compiler, the
hierarchical comparison and the actual square-root-temperature
posterior end to end. It covers every affine ReLU teacher on Boolean
inputs, with a coefficient-independent explicit window cost, a
label-tail term and additive padding at the final bit width.
The Boolean case of the manuscript's coefficient-free width oracle
is proved by `shared_raw_boolean_width_oracle`. It uses the paper's
sample-dependent range and accuracy, enlarges only numerical constants
in the resource bound, and takes the infimum over the full affine
teacher class. The sample threshold depends only on the labels and
fixed prior parameters.

For continuous inputs, `raw_native_quantizer_bits` verifies digit
recovery on the actual native hidden-layer windows, with one initial
layer and two layers per bit. It controls bounded affine row errors
and restores stored bits at each layer. `rawDyadicRounding_decode`
and `AffineReluTeacher.quantized_input_output` give the exact affine
decoding and teacher precomposition. `rawQuantizer_badSet_mass` bounds
the probability of quantizer strips from coordinate slab bounds.
The analog and digital parts are joined in
`raw_quantized_native_stack_approx`. This checks the full raw readout
on the good quantizer set under the native hidden and readout windows.
`rawQuantizedMarkerCount_le` separates the analog positions, switch
layer, and counting positions. `shared_raw_marked_stack_expected_oracle`
connects a population L² approximation on these windows to the actual
raw posterior.

For slab inputs, `rawAffineSignPatterns_card` proves the bound
`(C+1)^d` on the number of sign patterns of C affine tests. It assigns
ties to the nonpositive side and uses linear dependence of normals
and Sauer–Shelah. `AffineReluTeacher.affine_test_cover` then constructs
the bounded family of activation tests and final affine formulas.
`AffineReluTeacher.slab_rounding` checks the exceptional-set and
clipped-error bounds with the manuscript's test count. The grid and
strip choices are verified by `rawSlabGridExponent_bounds` and
`rawSlabGridStripRadius_bounds`. The slab case is now proved end to end in
`shared_raw_slab_width_oracle`. The proof uses the prescribed grid
exponent, width and depth, sample-dependent label range, and the
numerical infimum over teachers. The KL bound keeps the analog
and compact-copy costs separate, with only logarithmic dependence
on the auxiliary window parameters. Its statistical remainder has
the claimed inverse square-root and inverse-square sample powers.

The density case is now proved in `shared_raw_density_width_oracle`
with its smaller grid exponent and the same sample powers.
`AffineReluTeacher.coordinate_affine_forms` gives at most `(C+1)^h`
formulas for each coordinate line and
`line_crossing_near_affine_root` confines each level crossing to
the neighborhood of one of their roots. Fubini over independent
uniform coordinates and over the clipped levels gives the density
rounding estimate `AffineReluTeacher.density_rounding_l2`. The
proof uses an unshifted grid, and `RawDensityAtMost` expresses the
density bound as domination of the input law by the scaled uniform
cube probability.

## Student-hidden dictionary

The finite-variance comparison uses a deterministic dictionary for the
same native Student-hidden, normalized Gaussian-readout prior. Lean
checks the dictionary in `raw_student_dictionary_compression`. It is
independent of native width. At hidden depth `H` and budget
`L = H + q + 1 + log ((d + 1) / ε)`, its width is bounded by `C L`
and its log cardinality by `C (d H L² + H² L³)`. Each member uses
rational coefficients with a shared denominator and order `H L`
bits per coefficient.

The final pruning threshold acts on the original gamma variables. The
proof controls the total gamma mass from below and keeps the original
normalized weights on the retained vertices. The hidden-layer error
recursions use the Student first absolute moment. The gate and factor
banks factor under the native prior, so the factor cap pays only for
the number of retained rows, selected edges, and biases. One constant
tanh wire realizes the biases exactly before rounding.

`raw_sieve_finite_variance_oracle` proves the abstract comparison for
a finite dictionary, a centered prior, a fourth moment of the prior
envelope, and a finite second label moment. It computes the Gaussian
temperature from the sample and integrates the true raw posterior,
including its ordinary mean prediction. The proof combines an expected
logarithmic exponential bound for the dictionary squares with
Rademacher symmetrization for the label multiplier. The comparison
law is deterministic and requires finite KL and joint population
square-loss integrability.

The native-prior specialization is `shared_raw_student_finite_variance_oracle`.
It uses `n^(5/6) (1 + empirical_mean(Y^2))` and gives the
`D_n + D_n^2 + (n+1)^(-2)` remainder, with
`D_n = (d+H+1)^3 n^(-1/6)` for hidden depth `H`. The Boolean,
density, and slab finite-width bounds are
`shared_raw_boolean_finite_variance_width`,
`shared_raw_density_finite_variance_width`, and
`shared_raw_slab_finite_variance_width`. They use the original
architecture thresholds, the explicit compiler KL cost, and the
single second-moment label tail at `n^(1/24)`. The continuous
comparison construction is shared with the deterministic-temperature
width theorem.

The growing-width variants of these six theorems use the manuscript's
comparison widths `floor(n^(1/(24·32·h)))` and `floor(n^(1/(8·32·h)))`.
Lean checks that learner width `N ≥ n` suffices eventually and keeps
the paper's upper depth bounds `n^(1/36)` and `n^(1/4)`, respectively.
It uses depth at least `32(h+1)` for Boolean inputs and a constant
times `1 + log(n+2)` for density and slab inputs. The finite-variance
bounds give both expected risks at the sample-calibrated temperature,
with remainder at most `C(1+E[Y²])(1+log(n+2))^66/n^(1/12)` plus the
second-moment tail. The deterministic-temperature bounds give the
expected raw-mean risk with remainder at most
`C(1+log(n+2))^66/n^(1/4)`. In each case the coefficient of the
infimum over teacher risk is one. Lean also checks that the
finite-variance remainder and label tail vanish.


## Fixed-temperature population comparison

Lean checks the fixed-temperature expected-risk argument for a
centered conditional noise kernel with a sub-Gaussian moment bound.
`raw_fixed_temperature_expected_generalized_bound` applies entropy to
the posterior from the raw square loss, and
`raw_fixed_temperature_expected_density` bounds its expected density
relative to the prior using the comparison law's KL and population
squared error. Both use an exact sample likelihood product.
`raw_fixed_temperature_expected_cutoff` combines these bounds with
the envelope tail to control the posterior average of the squared
error to the conditional mean. This interface allows a population
approximation error and uses no uniform approximation error bound
beyond the comparison law's support cap. The native envelope has a Gaussian
squared-error tail by `shared_raw_fixed_temperature_square_tail`.
The cutoff schedule uses `K + 1 + log(n+2) + B²` and includes a
confidence allowance for the second-moment tail.

`shared_raw_boolean_fixed_temperature_width`,
`shared_raw_density_fixed_temperature_width`, and
`shared_raw_slab_fixed_temperature_width` apply the result to
the three compiler settings in the fixed-temperature theorem. They
retain the same prescribed widths and depths and the temperature
lower bounds `8σ²+1` and `49B²`. The compiler law has KL at most
`1 + c*resource(B)`, globally bounded discrepancy at most `7B`,
and population squared discrepancy at most `n^(-4)`. Lean checks
the expected and confidence bounds for the actual likelihood under
the original labels, and the ordinary posterior mean has no larger
risk on any sample.

The confidence proof uses an exponential bound for the comparison
law's empirical centered loss and the same expected posterior-density
bound for the tail. The confidence logarithm is `log(4/δ)`. In the
second factor the formal bound uses
`1 + log(n+2) + log(4/δ)`. Its difference from
`log((n+2)/δ)` is the fixed additive constant `1+log(4)`.
`raw_fixed_clip_conditional_version` checks that using the globally
bounded version of the regression function preserves the observed
data law.


`shared_raw_{boolean,density,slab}_fixed_temperature_growing` checks
the growing-width conclusion of `thm:raw-realizable-compiler`.
The comparison width is `⌊n^(1/(8*32*h))⌋` and the learner
width is at least `n`. The learner has at most `n^(1/4)` hidden
stages and meets the same lower depth thresholds. The population
comparison resource is bounded by a constant times
`(1+log(n+2))^66*n^(1/4)` at the fixed range `B`. The
posterior-averaged risk and the raw posterior mean have the same
conclusions as the finite-width result, with expected excess
`(1+log(n+2))^132/sqrt(n)` up to a fixed constant at temperature `T`.

## Full-support sinh-normal readout

The formal readout uses the same Student-hidden and final gamma
latents and evaluates the independent standard Gaussian readout
coordinates through `arsinh`. The output uses the normalized
Dirichlet weights themselves. Lean checks symmetry, the
width-independent envelope moment `E[U^(2k)] ≤ (96(1+log(k+1)))^(2k)`,
and the small-window mass at each scalar center bounded by `M`.
The latter uses a Gaussian interval centered at `sinh(u)` and
the one-Lipschitz property of `arsinh`.

`shared_asinh_raw_expected_oracle` verifies the expected
population-comparison interface for this raw posterior and
marginal square-exponential label moments. The deterministic
temperature is `256 A²(1+log(n+2))²`. The cutoff is used only in
the proof. The coefficient on the comparison law's risk is one,
and the finite-KL term is multiplied by `T/(n+1)`. The proof
bounds the prior tail using the `2(n+1)`-th moment and controls
both inverse-evidence moments under the original labels.

`shared_asinh_boolean_width_oracle`,
`shared_asinh_density_width_oracle`, and
`shared_asinh_slab_width_oracle` connect this interface to the
three compiler settings. Their two conclusions are the
coefficient-one comparison at marginal label range
`max(1, K sqrt(20 log(n+2)))` and, if the conditional mean is
bounded by one, at proof range one. Lean identifies the
conditional mean by its conditional expectation and proves the
squared-risk decomposition on the original joint law.

The comparison laws use the compiler's existing signed digital
readout, including its dummy wire. For gate centers `a_j` and
signed coefficients `v_j`, the Gaussian factors are marked at
`sinh(v_j/a_j)` and the bias at `sinh(b)`. This choice yields an
envelope bound of `4M`, a readout cost of `(t+3) exp(12M)`, and the
same stated rates as the unit-variation encoding in the paper.
The readout and hidden comparison laws use disjoint placements
under the native prior. At range one the extra readout cost is
absorbed by the compiler resource.

`raw_asinh_marker_growth` verifies that the extra readout cost is
bounded by `c(ε) (1+log(n+2)) (n+2)^ε` for each `ε > 0`.
The three `shared_asinh_*_growing_width` theorems obtain the rate
`(1+log(n+2))^68/sqrt(n)` at the stated teacher width
`floor(n^(1/(4·32·h)))` and learner width `N ≥ n`.
The number of hidden stages `H+1` is at most `sqrt(n)`.
For density and slab inputs the depth lower bound is a fixed
multiple of `1+log(n+2)`.

## Exactly matched Gaussian observation variance

The `shared_raw_{boolean,density,slab}_matched_temperature_width`
theorems cover the conditional Gaussian model in
`cor:raw-compiler-matched`. They use the ordinary Student-hidden
prior and the observed labels at temperature `2*σ₂`, where `σ₂`
is the true Gaussian noise variance. They give confidence and expected
bounds for the posterior-averaged risk with noise floor `σ₂`.
The ordinary posterior mean satisfies the pointwise Jensen bound.

The proof uses the exact Gaussian likelihood-ratio expectation and
both error bounds for a finite dictionary test. The evidence lower
bound uses the comparison law's population error at most `n⁻⁴` and
its uniform comparison envelope `7*B`. The test clips the dictionary
entries at the sieve radius. Uniform even moments yield a
square-exponential prior envelope. Its entropy inequality bounds
all-sample risk and supplies a second-moment bound for the expectation
version at confidence `1/(16*n^8)`.

`raw_matched_student_bound_le_polynomial` checks the displayed
polynomial in the comparison cost, depth and input dimension. The
formal confidence exponent is `log(4/δ)`. The evidence cost has an
explicit Gaussian-variance-dependent constant and the sieve exponent
uses explicit affine coefficients in that cost and the sample
logarithm. These give the orders of the paper's implicit constants.
`shared_raw_{boolean,density,slab}_growing_matched_width` covers
teacher width `⌊n^(1/(24*32*h))⌋`, learner width at least `n`, and
learner depth at most `n^(1/12)` with the same compiler thresholds.
The explicit growing remainder is `log(n+2)^264 / √n` up to constants.
The growing confidence statement includes every fixed confidence
and confidence decreasing as a power of the sample size.

## Sinh-normal confidence bounds

`shared_asinh_{boolean,density,slab}_width_confidence` checks
`cor:asinh-width-confidence` on the original data law. The temperature
is proportional to `(1+log(n+2))^2/η` with fixed constants for the label
scale and the polynomial confidence range. Each architecture has one
event for all comparison laws supported inside the analytical prior
cutoff. The estimates apply to the full posterior-averaged risk and
give the ordinary raw mean bound by Jensen.

In the formal proof, the auxiliary relative losses cap the labels in
the two exponential inequalities. Those losses coincide with the
corresponding original-label losses whenever all sample labels fall in
the cap. The proof compares the population moments directly with the
original regression risk. It controls the posterior tail on the same
sample event using the prior's second-moment tail and the evidence
lower bound. The main compiler term uses range
`max(1,K*sqrt(12*log((n+2)/δ)))`. Its readout entropy has the same
`(t+3)*exp(12*B)` bound as the expectation theorem's signed compiler.

`shared_asinh_{boolean,density,slab}_growing_confidence_width` checks
the choice `η=n^(-1/4)` and the prescribed comparator width and learner
depth. It absorbs the excess approximation coefficient using the zero
teacher. The resulting comparison has coefficient one and additive
remainder proportional to `(1+log(n+2))^68*n^(-1/4)`.

## Sinh-normal temperature independent of the label scale

`raw_asinh_prior_only_schedule` checks the temperature
`256 (A_* (1+log(n+2)))^2`, where
`A_* = 1536 + rawAsinhVarianceBound` depends only on the readout
prior. For each fixed marginal label scale, it eventually meets the
temperature and analytical cutoff conditions of the expected-risk
argument. The threshold sample size and remainder constants can depend
on the label scale. The posterior temperature and prior have no such
dependence.

`shared_asinh_{boolean,density,slab}_width_prior_only` proves the two
compiler conclusions at this temperature, with the same ranges and
width thresholds. The corresponding
`shared_asinh_{boolean,density,slab}_growing_prior_only_width` results
give the coefficient-one growing-width rate
`(1+log(n+2))^68/sqrt(n)`.

`RawDensityAtMost.slab_regular` proves the uniform-cube case of the
slab regularity corollary with exponent `1` and constant
`κ * sqrt d`. It conditions on a coordinate with absolute direction
coefficient at least `1 / sqrt d`, uniformly over all slab centers.
[Cube slab proof](../NeuralGeneralization/AgnosticCubeSlab.lean)

## Growing and power readouts

`raw_counting_growing_readout_precision` takes an ideal affine bit
readout with variation at most `4*M` and gives a window with readout
error at most `δ/32`. `growing_readout_range_comparison` combines
the pointwise comparison on a measurable good input set with the
global range bound. It proves support in the range `[-6*M,6*M]` and
integrable expected squared error at most `100*M²*(δ²+ξ)`.
The original Gaussian log-window bound uses `4*M/3` in its precision
parameter and still retains the exact cost `2*L²+b²`.

`shared_raw_power_counting_comparison` proves the power-readout
corollary on the native Student/gamma stack with factor and bias
density proportional to `exp(-|x|^p)`. It keeps the actual normalized
gate powers and proves a conditional comparison with a KL bound
uniform in learner width. The gate window and absolute background
contribution use a gamma fractional-moment estimate. The balanced
placements cancel the width factors. The entropy lemma charges
each selected coordinate through a common logarithm, plus exactly
`2^p*(2^(p-1)*L^p+|b|^p)` in the mass bound. The growing-range
precision and integrated comparison apply to the power readout
by the same deterministic error estimate.
[Conditional comparison](../NeuralGeneralization/AgnosticRawPowerCountingComparison.lean)
[Entropy and range](../NeuralGeneralization/AgnosticRawPowerCountingCost.lean)

## Uniform surface inputs

`raw_uniform_sphere_slab_regular` proves the spherical part of the
uniform-cube and sphere corollary under domination by `κ₀` times the
uniform surface probability. It gives `(α,κ)=(1/2,4κ₀)` in dimension
two and `(1,4κ₀√d)` in higher dimensions. The proof rotates an arbitrary
unit normal to the first coordinate and computes its marginal by
conditioning on the remaining Gaussian radius. The planar bound
integrates the square-root singularity at the two endpoints.
[Sphere slab proof](../NeuralGeneralization/AgnosticSphereSlab.lean)

## Bounded absolute-weight readout

The fixed-likelihood proposition `prop:bounded-readout-width` is
formalized by `shared_raw_bounded_{boolean,density,slab}_width`.
The priors retain the gamma-gated Student hidden layers and put
independent uniforms on the affine readout factors and bias.
`sharedRawBoundedReadoutOutput_ae_bounded` proves the simultaneous
output bound of two on every input. The decoder
`counting_unit_binary_trace_realization` implements the paper's
one-sided dyadic approximation with absolute readout budget one.
The comparison uses an extra dummy wire with zero ideal coefficient.
The Markov-kernel formulation of the label law carries the original
conditional noise and adds (f_0(X)) before training.

`shared_raw_bounded_{boolean,grid}_comparison` constructs the actual
comparison measures. The widths have the same bounds as the
unrestricted-readout compiler. The window costs are bounded by a
constant times the original resource at range one, using disjoint
locations to cancel the learner width. The posterior comparison
uses the ordinary raw mean, temperature (T\ge 1024(1+\sigma^2)),
and all (n) original observations. It gives coefficient one on the
unclipped teacher-risk infimum with the additive terms
(cT\mathcal B_n^{(1)}/(n+1)) and (51/(n+1)^2).

`shared_raw_bounded_{boolean,density,slab}_growing` checks the
reference width (\lfloor n^{1/(4\cdot32h)}\rfloor) and learner
depth (H\le\sqrt n) under the original lower depth thresholds.
Eventually every prescribed width (N\ge n) is eligible. The
checked rate is (C(1+\log(n+2))^{66}/\sqrt n) at fixed
temperature. The bounded predictions arise from the prior support,
and the readout stays affine in the likelihood and posterior mean.

[Prior](../NeuralGeneralization/AgnosticBoundedReadoutPrior.lean)
[Conditional expected-risk proof](../NeuralGeneralization/AgnosticBoundedReadoutExpected.lean)
[Boolean oracle](../NeuralGeneralization/AgnosticBoundedReadoutInputOracles.lean)
[Continuous oracles](../NeuralGeneralization/AgnosticBoundedReadoutContinuous.lean)
[Growing oracles](../NeuralGeneralization/AgnosticBoundedReadoutGrowing.lean)

The three `raw_bounded_{boolean,density,slab}_width_rate` results
bound the range-one resource by
`C * (1 + log(n+m+H+3))^66 * ((m+1)^(64*h) + H + 1)`
at fixed dimension, teacher depth, and input regularity. Here `m`
is the comparison width and `h` counts its hidden layers.
This gives the claimed fixed-temperature rate with compiler width
exponent `b=32`.
[Polynomial resource bound](../NeuralGeneralization/AgnosticBoundedReadoutRate.lean)

## Statement notes (30 November 2026)

A [statement audit](agnostic-statement-audit-2026-11-30.md) found the `shared_asinh_{boolean,density,slab}_width_oracle` and `shared_asinh_{boolean,density,slab}_growing_width` statements faithful to Theorem 14.1.
- Part 1 is formalized under the manuscript's stated alternative hypothesis: marginally sub-Gaussian labels, with a conditional mean bounded by one.
- The manuscript's primary hypothesis, conditionally sub-Gaussian noise around a bounded mean, implies the alternative by a standard argument that is not formalized.
- The other theorems of the raw width-only manuscript were not part of that audit.
