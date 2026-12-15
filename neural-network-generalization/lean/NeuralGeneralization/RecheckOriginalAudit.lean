import NeuralGeneralization.RecheckOriginalParity
import NeuralGeneralization.RecheckOriginalStatistics
import NeuralGeneralization.RecheckOriginalTrajectory
import NeuralGeneralization.RecheckParityOrder
import NeuralGeneralization.RecheckCoupling
import NeuralGeneralization.RecheckParityAmplitude
import NeuralGeneralization.RecheckParityMinimum
import NeuralGeneralization.RecheckParityLevels
import NeuralGeneralization.RecheckParityPosterior
import NeuralGeneralization.RecheckParityFloor
import NeuralGeneralization.RecheckParityMoment
import NeuralGeneralization.RecheckTailGram
import NeuralGeneralization.RecheckAdaptiveGram
import NeuralGeneralization.RecheckAdaptiveSpectral
import NeuralGeneralization.RecheckAdaptiveThreshold
import NeuralGeneralization.RecheckDampedSample
import NeuralGeneralization.RecheckAdaptiveParity
import NeuralGeneralization.RecheckTraceConditioning
import NeuralGeneralization.RecheckAllConditioning
import NeuralGeneralization.RecheckDigitalApproximation
import Lean.Util.CollectAxioms
import Lean.Elab.Command

/-! Audit of the additional statements for the original five manuscripts.
Run `lake build NeuralGeneralization.RecheckOriginalAudit` from the Lean package. -/

open Lean Elab Command in
run_cmd do
  let allowed := #[``propext, ``Classical.choice, ``Quot.sound]
  let targets := #[
    ``NeuralGeneralization.ConcreteModel.DigitalApproximation.digital_simulation_arithmetic,
    ``NeuralGeneralization.LocalizedCubeBump.simultaneous_conditioning_cost,
    ``NeuralGeneralization.LocalizedCubeBump.simultaneous_strict_interpolation,
    ``NeuralGeneralization.LocalizedCubeBump.eventually_trace_interpolation,
    ``NeuralGeneralization.LocalizedCubeBump.eventually_trace_conditioning_cost,
    ``NeuralGeneralization.AdaptiveCutoff.adaptive_cutoff_and_short_band,
    ``NeuralGeneralization.LocalizedCubeBump.eventually_traceSampleGood_probability,
    ``NeuralGeneralization.AdaptiveCutoff.eventually_exact_cutoff,
    ``NeuralGeneralization.AdaptiveCutoff.trace_band_ratio,
    ``NeuralGeneralization.AdaptiveCutoff.sampled_spectral_bounds,
    ``NeuralGeneralization.RandomRestriction.eventually_adaptive_gram_probability,
    ``NeuralGeneralization.RandomRestriction.arcsine_tail_far_manuscript,
    ``NeuralGeneralization.RandomRestriction.arcsine_tail_gram_deviation,
    ``NeuralGeneralization.CubeFarPairs.nearCount_eq,
    ``NeuralGeneralization.CubeFarPairs.sampled_near_probability_exact,
    ``NeuralGeneralization.CubeFarPairs.nearCount_le_binary_entropy,
    ``NeuralGeneralization.iteratedArcsine_second_moment_odd_eighth,
    ``NeuralGeneralization.iteratedArcsine_interpolation_spectrum,
    ``NeuralGeneralization.GaussianAmplitude.posterior_output_amplitude,
    ``NeuralGeneralization.iteratedArcsine_trace_bounds_odd_cutoff,
    ``NeuralGeneralization.iteratedArcsine_eigenvalue_trace_ratio,
    ``NeuralGeneralization.fullArcsine_odd_level_mass,
    ``NeuralGeneralization.iteratedArcsine_paired_level_bounds_of_lt_half,
    ``NeuralGeneralization.arcsineMatrixMinimum_isLeast,
    ``NeuralGeneralization.arcsineMatrixMinimum_upper,
    ``NeuralGeneralization.arcsineMatrixMinimum_tendsto_zero,
    ``NeuralGeneralization.parity_negativePart_square_degree_sharp,
    ``NeuralGeneralization.parity_signed_square_correlation,
    ``NeuralGeneralization.RobustFullCoupling.exists_whole_layer_active_directions,
    ``NeuralGeneralization.RobustFullCoupling.couple_conditional_fields,
    ``NeuralGeneralization.fullArcsine_character_eigenvalue,
    ``NeuralGeneralization.fullArcsineEigenvalue_strict_odd,
    ``NeuralGeneralization.arcsine_full_spectrum_and_pairing,
    ``NeuralGeneralization.ParityLog.input_abs,
    ``NeuralGeneralization.ParityLog.threshold_bias_abs,
    ``NeuralGeneralization.ParityLog.log_parity_margin,
    ``NeuralGeneralization.ParityLog.parity_log_weight_every_depth,
    ``NeuralGeneralization.ParityLog.exists_parity_complexity_log,
    ``NeuralGeneralization.ParityLog.parity_log_weight_any_margin,
    ``NeuralGeneralization.OriginalStatistics.normalizer_ge_target,
    ``NeuralGeneralization.OriginalStatistics.relevant_set_sample_bound,
    ``NeuralGeneralization.OriginalStatistics.confidence_bound,
    ``NeuralGeneralization.OriginalStatistics.majority_bound,
    ``NeuralGeneralization.OriginalDescent.partialLoss_differentiable,
    ``NeuralGeneralization.OriginalDescent.iterate_invariant,
    ``NeuralGeneralization.OriginalDescent.gradient_trajectory,
    ``NeuralGeneralization.OriginalDescent.gradient_depths]
  for proofName in targets do
    let info ← getConstInfo proofName
    unless info.isTheorem do throwError "Expected a theorem: {proofName}"
    let axioms ← Lean.collectAxioms proofName
    unless (axioms.filter fun a => !allowed.contains a).isEmpty do
      throwError "Unexpected axioms for {proofName}: {axioms}"
    logInfo m!"{proofName}: standard axioms only"
  logInfo m!"Checked {targets.size} additional results for the original five papers."
