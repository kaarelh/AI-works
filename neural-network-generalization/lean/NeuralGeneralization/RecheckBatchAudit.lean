import NeuralGeneralization.RecheckSpectrumAggregate
import NeuralGeneralization.RecheckSpectrumSingular
import NeuralGeneralization.RecheckEntropyConditional
import NeuralGeneralization.RecheckBatchTube
import NeuralGeneralization.RecheckBatchAdaptive
import NeuralGeneralization.BatchTwoMergingSharpScales
import NeuralGeneralization.RecheckBatchGainIdentities
import NeuralGeneralization.RecheckBatchOnlineNeuralLaws
import NeuralGeneralization.RecheckBatchTeacher
import NeuralGeneralization.RecheckLindeberg
import NeuralGeneralization.RecheckNonGaussianMass
import Lean.Util.CollectAxioms
import Lean.Elab.Command

/-! Check the statements added or strengthened in the Batch audit. -/

open Lean Elab Command in
run_cmd do
  let allowed := #[``propext, ``Classical.choice, ``Quot.sound]
  let targets := #[
    ``NeuralGeneralization.BatchTwoNonGaussian.prior_complexity_polynomial,
    ``NeuralGeneralization.BatchTwoNonGaussian.conditioned_mass_order,
    ``NeuralGeneralization.BatchTwoNonGaussian.relative_lindeberg_of_moments,
    ``NeuralGeneralization.gaussian_spectral_family_tail,
    ``NeuralGeneralization.gaussian_singular_value_tail,
    ``NeuralGeneralization.gaussian_singular_truncation_tail,
    ``NeuralGeneralization.gaussian_approximation_failure_tail,
    ``NeuralGeneralization.BatchTwoOnlineSharp.powerPrior_aggregate_structural_tail,
    ``NeuralGeneralization.RobustCompressionInduction.entropy_unprocessed_weights_le,
    ``NeuralGeneralization.RobustCompressionInduction.futureEntropy_consume_block_le_conditional,
    ``NeuralGeneralization.BatchTwoContinuous.regression_learning_of_tube,
    ``NeuralGeneralization.BatchTwoOnline.adaptive_sampled_prior,
    ``NeuralGeneralization.BatchTwoMerging.sharp_relu_target_mass_all_widths_unit_margin,
    ``NeuralGeneralization.BatchTwoMerging.sharp_gelu_target_mass_all_widths_unit_margin,
    ``NeuralGeneralization.BatchTwoMerging.manuscript_relu_learning,
    ``NeuralGeneralization.BatchTwoMerging.manuscript_gelu_learning,
    ``NeuralGeneralization.BatchTwoNeuralConverse.gainSq_cloned,
    ``NeuralGeneralization.BatchTwoNeuralConverse.gainSq_direct,
    ``NeuralGeneralization.BatchTwoContinuous.bounded_teacher_exact_paper,
    ``NeuralGeneralization.BatchTwoOnlineSharp.strongPrior_online_functionMAP,
    ``NeuralGeneralization.BatchTwoOnlineSharp.strongPrior_online_adapted_functionMAP,
    ``NeuralGeneralization.BatchTwoOnlineSharp.strongPrior_online_cluster]
  for proofName in targets do
    let info ← getConstInfo proofName
    unless info.isTheorem do throwError "Expected a theorem: {proofName}"
    let axioms ← Lean.collectAxioms proofName
    unless (axioms.filter fun a => !allowed.contains a).isEmpty do
      throwError "Unexpected axioms for {proofName}: {axioms}"
    logInfo m!"{proofName}: standard axioms only"
  logInfo m!"Checked {targets.size} theorems from the Batch review."
