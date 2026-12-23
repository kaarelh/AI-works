import Paulsen.Dec23
import Lean.Util.CollectAxioms
import Lean.Util.FoldConsts
import Lean.Elab.Command

/-! Inspect the elaborated statements and axiom dependencies of the frozen revision. -/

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
#print axioms Paulsen.Dec23.move_coordinates
#print axioms Paulsen.Dec23.Shift.blocks
#print axioms Paulsen.Dec23.move_mass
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
    ``Paulsen.Dec23.reflection_bound,
    ``Paulsen.Dec23.offdiagonal_cost,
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
    ``Paulsen.Dec23.transfer_pos,
    ``Paulsen.Dec23.move_mass,
    ``Paulsen.Dec23.move_coordinates,
    ``Paulsen.Dec23.ByTurns,
    ``Paulsen.Dec23.move_whole,
    ``Paulsen.Dec23.block_seed,
    ``Paulsen.Dec23.Shift.move,
    ``Paulsen.Dec23.turn_gram,
    ``Paulsen.Dec23.prescribe_rows,
    ``Paulsen.Dec23.fill_section,
    ``Paulsen.Dec23.choose_pair,
    ``Paulsen.Dec23.turn_reach,
    ``Paulsen.Dec23.block_obstruction,
    ``Paulsen.Dec23.block_distance,
    ``Paulsen.Dec23.block_balance,
    ``Paulsen.Dec23.frameMin_attained,
    ``Paulsen.Dec23.obstruction_rational]
  let part_1_3_equal := #[
    ``Paulsen.Dec23.equal_lower,
    ``Paulsen.Dec23.prescribed_lower,
    ``Paulsen.Dec23.fractional_part,
    ``Paulsen.Dec23.left_bounds,
    ``Paulsen.Dec23.size_bounds,
    ``Paulsen.Dec23.flat_transfer,
    ``Paulsen.Dec23.capped_min,
    ``Paulsen.Dec23.coprime_numeric]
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
    (``Paulsen.Dec23.complex_theorem_3_1, part_3_1)]
  for (root, required) in roots do
    let deps := ((proofDependencies env root).run {}).2
    for name in required do
      unless deps.contains name do
        throwError "Missing proof dependency {name} in {root}"
    logInfo m!"{root} uses {deps.size} local declarations. All {required.size} required dependencies found."
