#!/usr/bin/env python3
"""Locate the reviewed Lean endpoints. This check does not typecheck proofs."""
import argparse
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
DEST = Path(__file__).with_name("lean-endpoints.md")
LIB = Path("lean/NeuralGeneralization")
CONDITIONAL = Path("works-in-progress/conditional-nonpolynomial-learning/lean")
# Each row points to one representative proof or a small family of proofs.
# The qualitative coverage review describes conventions and exceptions.
PROOFS = """
strong-prior-generalization StrongPriorMain strongPrior
strong-prior-generalization RecheckOriginalStatistics relevant_set_sample_bound confidence_bound majority_bound
gamma-above-one AboveMeanFieldMain aboveMeanField
gamma-above-one RecheckSpectrumSingular gaussian_singular_value_tail gaussian_singular_truncation_tail
gamma-above-one RecheckSpectrumAggregate gaussian_approximation_failure_tail
meanfield-all-width MeanFieldMain meanField
subcritical-exponential SubcriticalMain subcriticalExponential
subcritical-exponential RecheckTailGram sampled_near_probability_exact walsh_gram_deviation_exact arcsine_tail_gram_deviation
subcritical-exponential RecheckAdaptiveParity adaptive_cutoff_and_short_band
subcritical-exponential RecheckAllConditioning simultaneous_conditioning_cost simultaneous_strict_interpolation
subcritical-exponential RecheckDampedSample eventually_traceSampleGood_probability
robust-polynomial-depth RecheckDigitalApproximation digital_simulation_arithmetic
subcritical-exponential RecheckParityOrder arcsine_full_spectrum_and_pairing
subcritical-exponential RecheckParityLevels fullArcsine_odd_level_mass
subcritical-exponential RecheckParityFloor iteratedArcsine_interpolation_spectrum
subcritical-exponential RecheckParityMinimum arcsineMatrixMinimum_isLeast
subcritical-exponential RecheckParityMoment iteratedArcsine_second_moment_odd_eighth
subcritical-exponential RecheckParityAmplitude parity_negativePart_square_degree_sharp
subcritical-exponential RecheckParityPosterior posterior_output_amplitude iteratedArcsine_trace_bounds_odd_cutoff iteratedArcsine_eigenvalue_trace_ratio
subcritical-exponential RecheckOriginalParity parity_log_weight_every_depth exists_parity_complexity_log
robust-polynomial-depth RobustMain robustPolynomialDepth
robust-polynomial-depth RecheckEntropyConditional entropy_unprocessed_weights_le
robust-polynomial-depth RecheckCoupling exists_whole_layer_active_directions
robust-polynomial-depth RecheckOriginalTrajectory gradient_trajectory gradient_depths
unbounded-activations BatchTwoActivationStrongManuscript strong_prior_manuscript_learning
unbounded-activations BatchTwoActivationManuscriptMain uniform_manuscript_learning
relu-gelu-polynomial-depth BatchTwoMergingSharpMain manuscript_relu_learning manuscript_gelu_learning
relu-gelu-polynomial-depth BatchTwoMergingSharpTarget sharp_relu_target_mass_all_widths_unit_margin sharp_gelu_target_mass_all_widths_unit_margin
robust-improved-all-scales BatchTwoManuscriptLiteralLearning circuit_learning_literal_Dstar_J global_circuit_learning_literal_Dstar_J
shallow-improved-polynomials BatchTwoShallowSharpMain shallow_sharp_all_width_all_scale
online-mistake-upper BatchTwoOnlineSharpMain strongPrior_online_paper
online-mistake-upper RecheckBatchAdaptive adaptive_sampled_prior
online-mistake-upper RecheckBatchOnlineNeuralLaws strongPrior_online_functionMAP strongPrior_online_adapted_functionMAP strongPrior_online_cluster
online-mistake-upper BatchTwoOnlineSharpNeuralMain aboveMeanField_online_paper meanField_online_paper
circuit-mistake-converses BatchTwoCircuitConverseDeterministic deterministic_occam_converse
circuit-mistake-converses BatchTwoCircuitConverseSampling geometric_sampled_circuit_converse
circuit-mistake-converses BatchTwoCircuitConversePrefixSampling prefix_sampled_circuit_converse
depth-polynomial-neural-converse BatchTwoNeuralConverseMain polynomial_depth_mistake_converse sampled_mistake_converse
depth-polynomial-neural-converse RecheckBatchGainIdentities gainSq_cloned gainSq_direct
non-gaussian-priors BatchTwoNonGaussianMain mainResults
non-gaussian-priors RecheckLindeberg relative_lindeberg_of_moments
non-gaussian-priors RecheckNonGaussianMass prior_complexity_polynomial conditioned_mass_order
continuous-domains BatchTwoContinuousStrongMain strongPriorRegression
continuous-domains BatchTwoContinuousFiniteMain finiteScaleRegression
continuous-domains RecheckBatchTeacher bounded_teacher_exact_paper
continuous-domains RecheckBatchTube regression_learning_of_tube
continuous-depth-lower-bound BatchTwoContinuousDepthStrongMain strong_prior_depth_lower_bound
continuous-depth-lower-bound BatchTwoContinuousDepthPowerManuscript finite_power_manuscript_depth_lower_bound
continuous-depth-lower-bound BatchTwoContinuousDepthCriticalMain critical_manuscript_depth_lower_bound
conditional-nonpolynomial-learning ClosedConditionalImpossibility conditionalImpossibility
conditional-nonpolynomial-learning IndependentLiteralMainAudit literalFiniteCounterexample
conditional-nonpolynomial-learning RecheckOtherPower powerCounterexample polyLearn_forces_collapse
conditional-nonpolynomial-learning RecheckOtherSuccess weak_voter_of_confidence posterior_success_forces_circuit
conditional-nonpolynomial-learning RecheckOtherTeacher padded_integer_teacher
isotropic-relu-allwidth OnlineLowerReluMain relu_concrete_main
isotropic-relu-allwidth OnlineLowerSoftplusMain softplus_concrete_main
isotropic-tanh-allwidth OnlineLowerTanhMain tanh_concrete_main tanh_square_root_log_loss_lower_bound
agnostic-adaptive-calibration AgnosticAdaptiveTanhMain adaptive_tanh_deep_network_main adaptive_tanh_shallow_network_main
agnostic-adaptive-calibration AgnosticAdaptiveReluMain adaptive_relu_network_main
agnostic-adaptive-calibration AgnosticAdaptiveLipschitzMain adaptive_lipschitz_network_main
agnostic-adaptive-calibration AgnosticAdaptiveBVMain adaptive_bv_network_main
agnostic-adaptive-calibration AgnosticAdaptiveSubgaussian adaptive_raw_subgaussian_transfer
agnostic-adaptive-calibration RecheckAdaptive adaptive_family_event adaptive_deep_family adaptive_shallow_family
agnostic-adaptive-calibration RecheckAdaptiveBudget adaptive_weighted_objective_tail adaptive_entropy_energy adaptive_posterior_estimates
agnostic-adaptive-calibration RecheckAdaptiveLink unknown_scalar_lipschitz_link
agnostic-adaptive-calibration RecheckAdaptiveLipschitz adaptive_lipschitz_teacher_neighborhood adaptive_bv_teacher_comparison
agnostic-adaptive-calibration RecheckAdaptiveHinge bv_profile_uniform_closed_hinge_hull
agnostic-adaptive-calibration RecheckRoot adaptive_deep_sample_calibration
agnostic-relu-sharp AgnosticReluSharpUpper relu_sharp_strong_upper relu_sharp_finite_upper
agnostic-relu-sharp AgnosticReluSharpUpper relu_sharp_strong_upper_including_draws relu_sharp_finite_upper_including_draws
agnostic-relu-sharp AgnosticReluSharpLower relu_mixture_failure
agnostic-gaussian-raw-width-only AgnosticGaussianFanIn shallow_gaussian_bounded_fan_in_oracle
agnostic-gaussian-raw-width-only AgnosticGaussianAllWidthRelu shallow_gaussian_relu_finite_variance_oracle
agnostic-gaussian-raw-width-only AgnosticGaussianUnivariateSamples shallow_gaussian_relu_univariate_simultaneous_samples
agnostic-gaussian-raw-width-only RecheckBorelTraining shallow_relu_sparse_midpoint_borel shallow_relu_univariate_sparse_midpoint_borel
agnostic-gaussian-raw-width-only RecheckBorelComparison shallow_gaussian_empirical_midpoint_law_native
agnostic-gaussian-raw-width-only RecheckBoundedMarginal shallow_gaussian_bv_univariate_marginal_class
agnostic-gaussian-raw-width-only RecheckGaussianPath subgaussian_path_oracle uncapped_path_selection
agnostic-gaussian-raw-width-only RecheckMarginal shallow_gaussian_relu_univariate_localized_marginal_log_common
agnostic-gaussian-raw-width-only AgnosticGaussianUnivariateAdaptive shallow_gaussian_relu_univariate_adaptive_width_oracle
agnostic-gaussian-raw-width-only AgnosticGaussianWideMarginal shallow_gaussian_relu_wide_marginal_gg1
agnostic-gaussian-raw-width-only AgnosticGaussianWideExpectation shallow_gaussian_relu_wide_marginal_expectation_gg1
agnostic-gaussian-raw-width-only RecheckSharpCost gaussian_width_compiler_risk_sharp gaussian_width_compiler_label_tail
agnostic-raw-width-only RecheckMatched boolean_matched density_matched slab_matched
agnostic-raw-width-only AgnosticRawBooleanWidthOracle shared_raw_boolean_width_oracle
agnostic-raw-width-only AgnosticRawDensityWidthOracle shared_raw_density_width_oracle
agnostic-raw-width-only AgnosticRawSlabWidthOracle shared_raw_slab_width_oracle
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    catalog = {p["slug"]: p for p in json.loads((ROOT / "catalog.json").read_text())}
    links = {}
    for row in PROOFS.strip().splitlines():
        slug, module, *names = row.split()
        base = CONDITIONAL if slug == "conditional-nonpolynomial-learning" else LIB
        path = base / (module + ".lean")
        code = (ROOT / path).read_text()
        for name in names:
            matches = list(re.finditer(r"^theorem " + re.escape(name) + r"\b", code, re.M))
            if len(matches) != 1:
                raise ValueError(f"{path} has {len(matches)} declarations of {name}")
            line = code.count("\n", 0, matches[0].start()) + 1
            links.setdefault(slug, []).append(f"[`{name}`](../{path}#L{line})")
    text = [
        "# Where to read the Lean statements", "",
        f"These are starting points for {len(links)} manuscripts. The "
        "[statement review](correspondence-2026-12-15.md) explains the hypotheses, "
        "differences and remaining gaps. A link locates a declaration. It does "
        "not certify the file or every theorem in its paper.", "",
        "| Manuscript | Selected declarations |", "| --- | --- |",
    ]
    for slug, endpoints in links.items():
        paper = catalog[slug]
        path = paper["path"] + "/" + paper.get("pdf_file", "paper.pdf")
        title = paper["title"].replace("|", r"\|")
        text.append(f"| [{title}](../{path}) | {' · '.join(endpoints)} |")
    result = "\n".join(text) + "\n"
    if args.write:
        DEST.write_text(result)
    elif result != DEST.read_text():
        raise SystemExit("Index differs. Check the declarations and regenerate with --write.")
    print(f"{len(links)} papers, {sum(map(len,links.values()))} declarations")


if __name__ == "__main__":
    main()
