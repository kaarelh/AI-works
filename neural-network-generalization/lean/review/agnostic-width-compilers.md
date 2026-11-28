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
| Selected gamma gate marker mass proportional to precision divided by learner width | `gamma_marker_near_one` |

The integer encoding uses the determinant expansion to bound a unit
matrix determinant by a factorial. This retains the required
`O(k log(k+2))` bit length at dimension `k`. The rational output
encoding has the same bit bound plus the requested precision bits.
The carry construction uses base blocks, with an explicit
generate-and-propagate condition for the one-bit carry correction.

The circuit size and depth bounds, analog input compilers, and
width-uniform comparison-law constructions remain open in Lean.
The two width-only paper statements still require these steps.
