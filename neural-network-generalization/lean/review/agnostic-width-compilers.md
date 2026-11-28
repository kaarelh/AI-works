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

The full circuit compiler still requires the construction that joins
the affine comparison blocks through all teacher layers and emits
the bounded-precision readout. Its analog input variants and the
width-uniform comparison-law constructions also remain open in Lean.
The two width-only paper statements still require these steps.
