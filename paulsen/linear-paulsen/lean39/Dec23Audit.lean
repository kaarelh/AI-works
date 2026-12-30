module

-- Keep the full proof terms of all local modules available for the dependency walk.
-- Loading only the public interfaces of third-party libraries saves memory.
import all Paulsen.Dec23
import all Paulsen.Dec23.Alignment
import all Paulsen.Dec23.Appendix
import all Paulsen.Dec23.Blocks
import all Paulsen.Dec23.Capacity
import all Paulsen.Dec23.Compactness
import all Paulsen.Dec23.Comparison
import all Paulsen.Dec23.Completion
import all Paulsen.Dec23.Contradiction
import all Paulsen.Dec23.Coordinates
import all Paulsen.Dec23.Corollaries
import all Paulsen.Dec23.CostCalculus
import all Paulsen.Dec23.DiagonalPositivity
import all Paulsen.Dec23.Directed
import all Paulsen.Dec23.Distances
import all Paulsen.Dec23.EqualLower
import all Paulsen.Dec23.Expectation
import all Paulsen.Dec23.FrameBasic
import all Paulsen.Dec23.FrameBound
import all Paulsen.Dec23.GcdChoice
import all Paulsen.Dec23.GradientBound
import all Paulsen.Dec23.GradientNorm
import all Paulsen.Dec23.Hilbert
import all Paulsen.Dec23.HilbertLower
import all Paulsen.Dec23.LinearTerm
import all Paulsen.Dec23.MassBounds
import all Paulsen.Dec23.Minima
import all Paulsen.Dec23.Move
import all Paulsen.Dec23.MoveMass
import all Paulsen.Dec23.Normalization
import all Paulsen.Dec23.Optimality
import all Paulsen.Dec23.Overlap
import all Paulsen.Dec23.PairEnergy
import all Paulsen.Dec23.Prescribed
import all Paulsen.Dec23.Projection
import all Paulsen.Dec23.ProjectionBound
import all Paulsen.Dec23.PsiMean
import all Paulsen.Dec23.RankReduction
import all Paulsen.Dec23.RealWitness
import all Paulsen.Dec23.Rectangular
import all Paulsen.Dec23.Redistribute
import all Paulsen.Dec23.Reduction
import all Paulsen.Dec23.Rotation
import all Paulsen.Dec23.RotationCalculus
import all Paulsen.Dec23.RowPair
import all Paulsen.Dec23.SamplingBasic
import all Paulsen.Dec23.SamplingCheck
import all Paulsen.Dec23.SamplingDirections
import all Paulsen.Dec23.SamplingMoments
import all Paulsen.Dec23.SamplingScalar
import all Paulsen.Dec23.ScalarCalculus
import all Paulsen.Dec23.SecondVariation
import all Paulsen.Dec23.Seed
import all Paulsen.Dec23.Sharpness
import all Paulsen.Dec23.SignCost
import all Paulsen.Dec23.SingularFrame
import all Paulsen.Dec23.StatementCheck
import all Paulsen.Dec23.Stationarity
import all Paulsen.Dec23.Tangent
import all Paulsen.Dec23.TangentCheck
import all Paulsen.Dec23.Targets
import all Paulsen.Dec23.Turn
import all Paulsen.Dec23.ZeroTargets
import all Paulsen.Dec23.OneColumn
import all Paulsen.Dec23.Polar
import all Paulsen.Dec23.Printed
import all Paulsen.Dec23.PrintedHilbert
import all Paulsen.Dec23.PrintedReduction
import Lean.Util.CollectAxioms
import Lean.Util.FoldConsts
import Lean.Elab.Command

/-! Check the theorem statements, axiom dependencies and use of the main lemmas. -/

#check Paulsen.Dec23.real_theorem_1_1
#check Paulsen.Dec23.real_theorem_1_2
#check Paulsen.Dec23.real_theorem_1_3
#check Paulsen.Dec23.real_theorem_1_3_equal
#check Paulsen.Dec23.real_theorem_2_1
#check Paulsen.Dec23.real_theorem_3_1
#check Paulsen.Dec23.complex_theorem_1_1
#check Paulsen.Dec23.complex_theorem_1_2
#check Paulsen.Dec23.complex_theorem_1_3
#check Paulsen.Dec23.complex_theorem_1_3_equal
#check Paulsen.Dec23.complex_theorem_2_1
#check Paulsen.Dec23.complex_theorem_3_1
#check Paulsen.Dec23.Printed.real_theorem_1_1
#check Paulsen.Dec23.Printed.real_theorem_1_2
#check Paulsen.Dec23.Printed.real_theorem_1_3_equal
#check Paulsen.Dec23.Printed.real_theorem_2_1
#check Paulsen.Dec23.Printed.complex_theorem_1_1
#check Paulsen.Dec23.Printed.complex_theorem_1_2
#check Paulsen.Dec23.Printed.complex_theorem_1_3_equal
#check Paulsen.Dec23.Printed.complex_theorem_2_1
#check Paulsen.Dec23.Printed.claim_2_3
#check Paulsen.Dec23.Printed.claim_2_4

#print axioms Paulsen.Dec23.real_theorem_1_1
#print axioms Paulsen.Dec23.real_theorem_1_2
#print axioms Paulsen.Dec23.real_theorem_1_3
#print axioms Paulsen.Dec23.real_theorem_1_3_equal
#print axioms Paulsen.Dec23.real_theorem_2_1
#print axioms Paulsen.Dec23.real_theorem_3_1
#print axioms Paulsen.Dec23.complex_theorem_1_1
#print axioms Paulsen.Dec23.complex_theorem_1_2
#print axioms Paulsen.Dec23.complex_theorem_1_3
#print axioms Paulsen.Dec23.complex_theorem_1_3_equal
#print axioms Paulsen.Dec23.complex_theorem_2_1
#print axioms Paulsen.Dec23.complex_theorem_3_1
#print axioms Paulsen.Dec23.Printed.real_theorem_1_1
#print axioms Paulsen.Dec23.Printed.real_theorem_1_2
#print axioms Paulsen.Dec23.Printed.real_theorem_1_3_equal
#print axioms Paulsen.Dec23.Printed.real_theorem_2_1
#print axioms Paulsen.Dec23.Printed.complex_theorem_1_1
#print axioms Paulsen.Dec23.Printed.complex_theorem_1_2
#print axioms Paulsen.Dec23.Printed.complex_theorem_1_3_equal
#print axioms Paulsen.Dec23.Printed.complex_theorem_2_1
#print axioms Paulsen.Dec23.normalize_three
#print axioms Paulsen.Dec23.thin_svd
#print axioms Paulsen.Dec23.frameMin_unitary
#print axioms Paulsen.Dec23.parseval_column
#print axioms Paulsen.Dec23.parseval_left_frobSq
#print axioms Paulsen.Dec23.parseval_frobSq
#print axioms Paulsen.Dec23.singular_value_bound
#print axioms Paulsen.Dec23.singular_row_estimate
#print axioms Paulsen.Dec23.singular_distance_difference
#print axioms Paulsen.Dec23.singular_displacement
#print axioms Paulsen.Dec23.singular_comparison
#print axioms Paulsen.Dec23.frobenius_cauchy
#print axioms Paulsen.Dec23.rectangular_completion
#print axioms Paulsen.Dec23.frameMin_attained
#print axioms Paulsen.Dec23.Printed.svd_minima
#print axioms Paulsen.Dec23.overlap_coordinates
#print axioms Paulsen.Dec23.frameProjection_mul_unitary
#print axioms Paulsen.Dec23.projected_column
#print axioms Paulsen.Dec23.diagonal_distances
#print axioms Paulsen.Dec23.projection_overlap
#print axioms Paulsen.Dec23.projection_distance_defect
#print axioms Paulsen.Dec23.distance_expansion
#print axioms Paulsen.Dec23.factor_projection
#print axioms Paulsen.Dec23.projectionMin_attained
#print axioms Paulsen.Dec23.Printed.claim_2_3
#print axioms Paulsen.Dec23.Printed.claim_2_4
#print axioms Paulsen.Dec23.Printed.frame_from_min
#print axioms Paulsen.Dec23.shifted_bound
#print axioms Paulsen.Dec23.gradient_limit
#print axioms Paulsen.Dec23.SamplingData.gradient_estimates
#print axioms Paulsen.Dec23.SamplingData.averaging_estimates
#print axioms Paulsen.Dec23.SamplingData.linear_average
#print axioms Paulsen.Dec23.SamplingData.sampling_bounds
#print axioms Paulsen.Dec23.SamplingData.normalizing_squares
#print axioms Paulsen.Dec23.linear_ratio
#print axioms Paulsen.Dec23.overlap_ratio
#print axioms Paulsen.Dec23.obstruction_antitone
#print axioms Paulsen.Dec23.coprime_intermediate
#print axioms Paulsen.Dec23.oneColumn_exact
#print axioms Paulsen.Dec23.oneColumn_min
#print axioms Paulsen.Dec23.oneColumn_common
#print axioms Paulsen.Dec23.oneColumn_parseval
#print axioms Paulsen.Dec23.oneColumn_near
#print axioms Paulsen.Dec23.oneColumn_lower
#print axioms Paulsen.Dec23.sum_imbalance
#print axioms Paulsen.Dec23.inverse_tangent
#print axioms Paulsen.Dec23.equal_lower_all
#print axioms Paulsen.Dec23.Printed.hilbert_equal_lower
#print axioms Paulsen.Dec23.Printed.hilbert_frame_bound
#print axioms Paulsen.Dec23.Printed.hilbert_prescribed_bound
#print axioms Paulsen.Dec23.Printed.hilbert_projections_to_frames
#print axioms Paulsen.Dec23.minima_closed
#print axioms Paulsen.Dec23.complement_min
#print axioms Paulsen.Dec23.zero_min
#print axioms Paulsen.Dec23.normalize
#print axioms Paulsen.Dec23.frame_projection_minima
#print axioms Paulsen.Dec23.rank_reduction
#print axioms Paulsen.Dec23.projection_distance
#print axioms Paulsen.Dec23.prescribed_frame_bound
#print axioms Paulsen.Dec23.target_projection_bound
#print axioms Paulsen.Dec23.gap_spec
#print axioms Paulsen.Dec23.full_rank_diagonal
#print axioms Paulsen.Dec23.SamplingData.linear_bound
#print axioms Paulsen.Dec23.SamplingData.overlap_bound
#print axioms Paulsen.Dec23.SamplingData.psi_second_eq
#print axioms Paulsen.Dec23.common_witness
#print axioms Paulsen.Dec23.integer_lower
#print axioms Paulsen.Dec23.transfer_small
#print axioms Paulsen.Dec23.fixed_noncoprime
#print axioms Paulsen.Dec23.fixed_coprime
#print axioms Paulsen.Dec23.no_uniform_littleO
#print axioms Paulsen.Dec23.balanced_obstruction
#print axioms Paulsen.Dec23.distance_between_frames
#print axioms Paulsen.Dec23.prescribe_block_norms
#print axioms Paulsen.Dec23.Shift.blocks
#print axioms Paulsen.Dec23.prescribe_row_norms
#print axioms Paulsen.Dec23.zero_block
#print axioms Paulsen.Dec23.candidate_frame
#print axioms Paulsen.Dec23.transfer_max
#print axioms Paulsen.Dec23.endpoint_values
#print axioms Paulsen.Dec23.rank_reduction_proper
#print axioms Paulsen.Dec23.coprime_fraction_pos
#print axioms Paulsen.Dec23.coprime_numeric
#print axioms Paulsen.Dec23.prescribe_rows
#print axioms Paulsen.Dec23.hilbert_projections_to_frames
#print axioms Paulsen.Dec23.hilbert_frame_bound
#print axioms Paulsen.Dec23.hilbert_prescribed_bound
#print axioms Paulsen.Dec23.family_min_eq
#print axioms Paulsen.Dec23.family_attainment
#print axioms Paulsen.Dec23.hilbert_equal_lower
#print axioms Paulsen.Dec23.hilbert_prescribed_lower
#print axioms Paulsen.Dec23.overlap_svd
#print axioms Paulsen.Dec23.closest_correlation
#print axioms Paulsen.Dec23.singular_pos

open Lean Elab Command in
run_cmd do
  let env ← getEnv
  let modules := env.allImportedModuleNames
  let allowed := #[``propext, ``Classical.choice, ``Quot.sound]
  let mut checked : Nat := 0
  let mut thms : Nat := 0
  let mut localMods : Nat := 0
  for mod in modules, data in env.header.moduleData do
    unless (`Paulsen).isPrefixOf mod do continue
    unless (`Paulsen.Dec23).isPrefixOf mod do
      throwError "Unexpected project import {mod}"
    localMods := localMods + 1
    for info in data.constants do
      let name := info.name
      if let .axiomInfo _ := info then
        throwError "Local axiom {name}"
      let axioms ← Lean.collectAxioms name
      let bad := axioms.filter fun a => !allowed.contains a
      unless bad.isEmpty do
        throwError "Unexpected axiom dependencies for {name} {bad}"
      checked := checked + 1
      if info.isTheorem then thms := thms + 1
  unless thms > 0 do throwError "No theorems found"
  logInfo m!"Checked {checked} declarations, including {thms} theorems, in {localMods} project modules."
  logInfo "No local axioms or foreign Paulsen imports. Only propext, Classical.choice and Quot.sound allowed."

/- Trace through local proof terms, including generated auxiliary declarations. -/
open Lean in
private partial def proofDependencies (env : Environment) (name : Name) :
    StateM NameSet Unit := do
  if (← get).contains name then return
  let some idx := env.getModuleIdxFor? name | return
  unless (`Paulsen.Dec23).isPrefixOf env.header.modules[idx.toNat]!.module do return
  modify (·.insert name)
  if let some info := env.find? name then
    info.type.getUsedConstants.forM (proofDependencies env)
    if let some value := info.value? true then
      value.getUsedConstants.forM (proofDependencies env)

open Lean Elab Command in
run_cmd do
  let env ← getEnv
  let part_3_1 := #[
    ``Paulsen.Dec23.target_projection_bound,
    ``Paulsen.Dec23.Target.mix,
    ``Paulsen.Dec23.positive_projection_bound,
    ``Paulsen.Dec23.exists_minimizer,
    ``Paulsen.Dec23.minimizing_error_zero,
    ``Paulsen.Dec23.tangent_minimum,
    ``Paulsen.Dec23.fourth_tangent,
    ``Paulsen.Dec23.minimizer_diagonal_pos,
    ``Paulsen.Dec23.Plane.signed_stationarity,
    ``Paulsen.Dec23.Plane.isRankProjection_path,
    ``Paulsen.Dec23.Plane.tangent_second,
    ``Paulsen.Dec23.Plane.hasDerivAt_errorVelocity_zero,
    ``Paulsen.Dec23.stationarity_matrix,
    ``Paulsen.Dec23.Plane.full_stationarity,
    ``Paulsen.Dec23.shifted_bound,
    ``Paulsen.Dec23.gradient_limit,
    ``Paulsen.Dec23.SamplingData.sampling_bounds,
    ``Paulsen.Dec23.SamplingData.normalizing_squares,
    ``Paulsen.Dec23.SamplingData.linear_average,
    ``Paulsen.Dec23.linear_ratio,
    ``Paulsen.Dec23.overlap_ratio,
    ``Paulsen.Dec23.gradient_norm_identity,
    ``Paulsen.Dec23.gradient_bound,
    ``Paulsen.Dec23.sampledPlane,
    ``Paulsen.Dec23.SamplingData.psi_nonneg,
    ``Paulsen.Dec23.SamplingData.psi_upper,
    ``Paulsen.Dec23.SamplingData.mean_le,
    ``Paulsen.Dec23.SamplingData.pairSum_variation,
    ``Paulsen.Dec23.mass_difference,
    ``Paulsen.Dec23.SamplingData.mass_sum,
    ``Paulsen.Dec23.SamplingData.mass_squares,
    ``Paulsen.Dec23.SamplingData.spread_bounds,
    ``Paulsen.Dec23.SamplingData.pair_linear,
    ``Paulsen.Dec23.SamplingData.pair_cauchy,
    ``Paulsen.Dec23.SamplingData.energy_sum,
    ``Paulsen.Dec23.pair_square,
    ``Paulsen.Dec23.SamplingData.linear_bound,
    ``Paulsen.Dec23.SamplingData.overlap_bound,
    ``Paulsen.Dec23.SamplingData.symmetry_half,
    ``Paulsen.Dec23.three_terms,
    ``Paulsen.Dec23.weighted_sign_variance,
    ``Paulsen.Dec23.mass_ratio,
    ``Paulsen.Dec23.objective_identity,
    ``Paulsen.Dec23.contradiction_scalar]
  let part_2_1 := #[
    ``Paulsen.Dec23.projections_to_frames,
    ``Paulsen.Dec23.frame_from_min,
    ``Paulsen.Dec23.normalize,
    ``Paulsen.Dec23.normalize_comparison,
    ``Paulsen.Dec23.sign_cost,
    ``Paulsen.Dec23.rectangular_completion,
    ``Paulsen.Dec23.frame_projection_minima,
    ``Paulsen.Dec23.parseval_alignment,
    ``Paulsen.Dec23.projection_distance_le_twice,
    ``Paulsen.Dec23.feasible_closed,
    ``Paulsen.Dec23.frameMin_attained,
    ``Paulsen.Dec23.projectionMin_attained]
  let part_1_1 := #[
    ``Paulsen.Dec23.frame_bound,
    ``Paulsen.Dec23.frame_from_min,
    ``Paulsen.Dec23.rank_reduction,
    ``Paulsen.Dec23.rank_reduction_proper,
    ``Paulsen.Dec23.complement_min,
    ``Paulsen.Dec23.full_rank_diagonal,
    ``Paulsen.Dec23.relative_min,
    ``Paulsen.Dec23.root_estimate,
    ``Paulsen.Dec23.minimizing_error_zero]
  let part_1_2 := #[
    ``Paulsen.Dec23.prescribed_frame_bound,
    ``Paulsen.Dec23.exactTarget,
    ``Paulsen.Dec23.frame_from_min,
    ``Paulsen.Dec23.relative_min,
    ``Paulsen.Dec23.root_estimate,
    ``Paulsen.Dec23.minimizing_error_zero]
  let part_1_3 := #[
    ``Paulsen.Dec23.prescribed_lower,
    ``Paulsen.Dec23.construct_frame,
    ``Paulsen.Dec23.adjust_targets,
    ``Paulsen.Dec23.transfer_eq_delta,
    ``Paulsen.Dec23.transfer_nonneg,
    ``Paulsen.Dec23.allocate,
    ``Paulsen.Dec23.candidate_frame,
    ``Paulsen.Dec23.candidate_distance,
    ``Paulsen.Dec23.zero_block,
    ``Paulsen.Dec23.prescribe_block_norms,
    ``Paulsen.Dec23.Shift.blocks,
    ``Paulsen.Dec23.whole_columns,
    ``Paulsen.Dec23.section_embedding,
    ``Paulsen.Dec23.block_seed,
    ``Paulsen.Dec23.Shift.move,
    ``Paulsen.Dec23.turn_gram,
    ``Paulsen.Dec23.prescribe_rows,
    ``Paulsen.Dec23.fill_section,
    ``Paulsen.Dec23.choose_pair,
    ``Paulsen.Dec23.turn_reach,
    ``Paulsen.Dec23.block_obstruction,
    ``Paulsen.Dec23.distance_between_frames,
    ``Paulsen.Dec23.mass_eq_zero_iff,
    ``Paulsen.Dec23.block_distance,
    ``Paulsen.Dec23.block_balance,
    ``Paulsen.Dec23.frameMin_attained]
  let part_1_3_equal := part_1_3 ++ #[
    ``Paulsen.Dec23.equal_lower,
    ``Paulsen.Dec23.fractional_part,
    ``Paulsen.Dec23.left_bounds,
    ``Paulsen.Dec23.size_bounds,
    ``Paulsen.Dec23.flat_transfer,
    ``Paulsen.Dec23.noncoprime_topSize,
    ``Paulsen.Dec23.coprime_topSize,
    ``Paulsen.Dec23.coprime_fraction_pos,
    ``Paulsen.Dec23.flat_delta,
    ``Paulsen.Dec23.obstruction_rational,
    ``Paulsen.Dec23.obstruction_antitone,
    ``Paulsen.Dec23.obstruction_quotient,
    ``Paulsen.Dec23.coprime_intermediate,
    ``Paulsen.Dec23.coprime_numeric]
  let normalization := #[
    ``Paulsen.Dec23.normalize_three,
    ``Paulsen.Dec23.thin_svd,
    ``Paulsen.Dec23.frameMin_unitary,
    ``Paulsen.Dec23.parseval_column,
    ``Paulsen.Dec23.parseval_left_frobSq,
    ``Paulsen.Dec23.parseval_frobSq,
    ``Paulsen.Dec23.singular_value_bound,
    ``Paulsen.Dec23.singular_row_estimate,
    ``Paulsen.Dec23.singular_distance_difference,
    ``Paulsen.Dec23.singular_displacement,
    ``Paulsen.Dec23.singular_comparison,
    ``Paulsen.Dec23.frobenius_cauchy,
    ``Paulsen.Dec23.rectangular_completion,
    ``Paulsen.Dec23.frameMin_attained]
  let comparison := #[
    ``Paulsen.Dec23.Printed.svd_minima,
    ``Paulsen.Dec23.overlap_coordinates,
    ``Paulsen.Dec23.frameProjection_mul_unitary,
    ``Paulsen.Dec23.projected_column,
    ``Paulsen.Dec23.diagonal_distances,
    ``Paulsen.Dec23.projection_overlap,
    ``Paulsen.Dec23.projection_distance_defect,
    ``Paulsen.Dec23.distance_expansion,
    ``Paulsen.Dec23.projection_distance,
    ``Paulsen.Dec23.factor_projection,
    ``Paulsen.Dec23.projectionMin_attained]
  let printed_cost := normalization ++ comparison ++ #[``Paulsen.Dec23.Printed.frame_from_min]
  let claim_2_3 := normalization ++ #[``Paulsen.Dec23.feasible_closed]
  let claim_2_4 := comparison ++ #[``Paulsen.Dec23.feasible_closed, ``Paulsen.Dec23.frameMin_unitary,
    ``Paulsen.Dec23.frameMin_attained, ``Paulsen.Dec23.frameProjection_diagonal]
  let printed_1_1 := printed_cost ++ part_3_1 ++ #[
    ``Paulsen.Dec23.Printed.frame_bound,
    ``Paulsen.Dec23.rank_reduction_proper,
    ``Paulsen.Dec23.complement_min,
    ``Paulsen.Dec23.relative_min,
    ``Paulsen.Dec23.root_estimate]
  let printed_1_2 := printed_cost ++ part_3_1 ++ #[
    ``Paulsen.Dec23.Printed.prescribed_frame_bound,
    ``Paulsen.Dec23.exactTarget,
    ``Paulsen.Dec23.relative_min,
    ``Paulsen.Dec23.root_estimate]
  let printed_2_1 := printed_cost ++ #[
    ``Paulsen.Dec23.Printed.projections_to_frames,
    ``Paulsen.Dec23.feasible_closed]
  let printed_1_3_equal := part_1_3_equal ++ #[
    ``Paulsen.Dec23.equal_lower_all,
    ``Paulsen.Dec23.oneColumn_parseval,
    ``Paulsen.Dec23.oneColumn_near,
    ``Paulsen.Dec23.oneColumn_lower,
    ``Paulsen.Dec23.oneColumn_exact,
    ``Paulsen.Dec23.oneColumn_min,
    ``Paulsen.Dec23.one_pair,
    ``Paulsen.Dec23.inverse_tangent,
    ``Paulsen.Dec23.sum_imbalance]
  let roots := #[
    (``Paulsen.Dec23.real_theorem_1_1, part_1_1),
    (``Paulsen.Dec23.real_theorem_1_2, part_1_2),
    (``Paulsen.Dec23.real_theorem_1_3, part_1_3),
    (``Paulsen.Dec23.real_theorem_1_3_equal, part_1_3_equal),
    (``Paulsen.Dec23.real_theorem_2_1, part_2_1),
    (``Paulsen.Dec23.real_theorem_3_1, part_3_1),
    (``Paulsen.Dec23.complex_theorem_1_1, part_1_1),
    (``Paulsen.Dec23.complex_theorem_1_2, part_1_2),
    (``Paulsen.Dec23.complex_theorem_1_3, part_1_3),
    (``Paulsen.Dec23.complex_theorem_1_3_equal, part_1_3_equal),
    (``Paulsen.Dec23.complex_theorem_2_1, part_2_1),
    (``Paulsen.Dec23.complex_theorem_3_1, part_3_1),
    (``Paulsen.Dec23.Printed.real_theorem_1_1, printed_1_1),
    (``Paulsen.Dec23.Printed.real_theorem_1_2, printed_1_2),
    (``Paulsen.Dec23.Printed.real_theorem_1_3_equal, printed_1_3_equal),
    (``Paulsen.Dec23.Printed.real_theorem_2_1, printed_2_1),
    (``Paulsen.Dec23.Printed.complex_theorem_1_1, printed_1_1),
    (``Paulsen.Dec23.Printed.complex_theorem_1_2, printed_1_2),
    (``Paulsen.Dec23.Printed.complex_theorem_1_3_equal, printed_1_3_equal),
    (``Paulsen.Dec23.Printed.complex_theorem_2_1, printed_2_1),
    (``Paulsen.Dec23.Printed.claim_2_3, claim_2_3),
    (``Paulsen.Dec23.Printed.claim_2_4, claim_2_4)]
  for (root, required) in roots do
    let deps := ((proofDependencies env root).run {}).2
    if required.contains ``Paulsen.Dec23.normalize_three then
      for old in #[``Paulsen.Dec23.normalize, ``Paulsen.Dec23.sign_cost,
                   ``Paulsen.Dec23.normalized_cost] do
        if deps.contains old then
          throwError "Printed normalization unexpectedly uses {old} in {root}"
    if required.contains ``Paulsen.Dec23.Printed.svd_minima then
      for other in #[``Paulsen.Dec23.projection_distance_le_twice, ``Paulsen.Dec23.overlap_svd] do
        if deps.contains other then
          throwError "Unexpected frame comparison via {other} in {root}"
    for name in required do
      unless deps.contains name do
        throwError "Missing proof dependency {name} in {root}"
    logInfo m!"{root} uses {deps.size} local declarations. All {required.size} required dependencies found."
