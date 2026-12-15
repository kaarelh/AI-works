import NeuralGeneralization.AgnosticGaussianWideExpectation
import NeuralGeneralization.AgnosticAdaptiveSubgaussian
import NeuralGeneralization.AgnosticGaussianUnivariateSamples
import NeuralGeneralization.AgnosticGaussianUnivariateWideMarginalRate
import NeuralGeneralization.AgnosticGaussianUnivariateLocalizedMarginal
import NeuralGeneralization.AgnosticGaussianUnivariateWidth
import NeuralGeneralization.AgnosticGaussianUnivariateAdaptive
import NeuralGeneralization.AgnosticReluSharpGrowing
import NeuralGeneralization.RecheckRoot
import NeuralGeneralization.RecheckSharpCost
import NeuralGeneralization.RecheckAdaptive
import NeuralGeneralization.RecheckAdaptiveBudget
import NeuralGeneralization.RecheckAdaptiveLink
import NeuralGeneralization.RecheckMarginal
import NeuralGeneralization.RecheckBorelTraining
import NeuralGeneralization.RecheckAdaptiveLipschitz
import NeuralGeneralization.RecheckAdaptiveHinge
import NeuralGeneralization.RecheckBorelComparison
import NeuralGeneralization.RecheckBoundedMarginal
import NeuralGeneralization.RecheckGaussianPath
import NeuralGeneralization.RecheckMatched
import Lean.Util.CollectAxioms
import Lean.Elab.Command

/-! Check the statements added or strengthened in the Agnostic audit. -/

open Lean Elab Command in
run_cmd do
  let allowed := #[``propext, ``Classical.choice, ``Quot.sound]
  let targets := #[
    ``NeuralGeneralization.Agnostic.MatchedUniform.boolean_matched,
    ``NeuralGeneralization.Agnostic.MatchedUniform.density_matched,
    ``NeuralGeneralization.Agnostic.MatchedUniform.slab_matched,
    ``NeuralGeneralization.Agnostic.GaussianPath.subgaussian_path_oracle,
    ``NeuralGeneralization.Agnostic.GaussianPath.uncapped_path_selection,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_bv_univariate_marginal_polynomial,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_bv_univariate_marginal_class,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_empirical_midpoint_law_native,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_empirical_midpoint_law,
    ``NeuralGeneralization.Agnostic.bv_profile_uniform_closed_hinge_hull,
    ``NeuralGeneralization.Agnostic.finite_lipschitz_network_perturbation,
    ``NeuralGeneralization.Agnostic.adaptive_lipschitz_teacher_neighborhood,
    ``NeuralGeneralization.Agnostic.adaptive_bv_teacher_comparison,
    ``NeuralGeneralization.Agnostic.measurable_choice_of_closed_relation,
    ``NeuralGeneralization.Agnostic.shallow_relu_borel_midpoint_at_width,
    ``NeuralGeneralization.Agnostic.shallow_relu_sparse_midpoint_borel,
    ``NeuralGeneralization.Agnostic.shallow_relu_univariate_sparse_midpoint_borel,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_relu_univariate_localized_marginal_log_common,
    ``NeuralGeneralization.Agnostic.unknown_scalar_lipschitz_link,
    ``NeuralGeneralization.Agnostic.scalar_link_sum_summable,
    ``NeuralGeneralization.Agnostic.adaptive_weighted_objective_tail,
    ``NeuralGeneralization.Agnostic.adaptive_entropy_energy,
    ``NeuralGeneralization.Agnostic.adaptive_posterior_estimates,
    ``NeuralGeneralization.Agnostic.AdaptiveDetermined.adaptive_family_event,
    ``NeuralGeneralization.Agnostic.AdaptiveDetermined.ballScore_determined_of_pointwise,
    ``NeuralGeneralization.Agnostic.AdaptiveDetermined.adaptive_deep_family,
    ``NeuralGeneralization.Agnostic.AdaptiveDetermined.adaptive_shallow_family,
    ``NeuralGeneralization.Agnostic.gaussian_width_compiler_risk_sharp,
    ``NeuralGeneralization.Agnostic.gaussian_width_compiler_risk_affine,
    ``NeuralGeneralization.Agnostic.gaussian_width_compiler_label_tail,
    ``NeuralGeneralization.Agnostic.adaptive_deep_sample_calibration,
    ``NeuralGeneralization.Agnostic.adaptive_deep_root_continuous,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_relu_wide_marginal_gg1,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_relu_wide_marginal_expectation_gg1,
    ``NeuralGeneralization.Agnostic.adaptive_raw_subgaussian_transfer,
    ``NeuralGeneralization.Agnostic.AffineReluTeacher.shallow_output,
    ``NeuralGeneralization.Agnostic.AffineReluTeacher.shallow_loss_integrable,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_relu_univariate_width_oracle,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_relu_univariate_adaptive_width_oracle,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_relu_univariate_localized_marginal,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_relu_univariate_wide_marginal_rate,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_relu_univariate_wide_samples,
    ``NeuralGeneralization.Agnostic.shallow_gaussian_relu_univariate_simultaneous_samples,
    ``NeuralGeneralization.Agnostic.relu_gibbs_risk_comparisons,
    ``NeuralGeneralization.Agnostic.relu_sharp_strong_upper_including_draws,
    ``NeuralGeneralization.Agnostic.relu_sharp_finite_upper_including_draws,
    ``NeuralGeneralization.Agnostic.relu_sharp_strong_upper,
    ``NeuralGeneralization.Agnostic.relu_sharp_finite_upper]
  for proofName in targets do
    let info ← getConstInfo proofName
    unless info.isTheorem do throwError "Expected a theorem: {proofName}"
    let axioms ← Lean.collectAxioms proofName
    unless (axioms.filter fun a => !allowed.contains a).isEmpty do
      throwError "Unexpected axioms for {proofName}: {axioms}"
    logInfo m!"{proofName}: standard axioms only"
  logInfo m!"Checked {targets.size} theorems from the Agnostic review."
