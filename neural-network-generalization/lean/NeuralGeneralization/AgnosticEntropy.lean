import NeuralGeneralization.AgnosticGibbsTail
import Mathlib.InformationTheory.KullbackLeibler.Basic
import Mathlib.MeasureTheory.Measure.LogLikelihoodRatio

/-! The entropy steps of the agnostic manuscripts, applied to the same
normalized, unrestricted posterior as in their learning rules. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Filter
open scoped ENNReal

noncomputable section

variable {W : Type*} [MeasurableSpace W]

theorem gibbs_eq_tilted (μ : Measure W) (L : W → ℝ) (t : ℝ) :
    gibbs μ L t = μ.tilted (fun w => -L w/t) := rfl

/-- An integrable prior functional remains integrable after a positive-temperature
tilt by a nonnegative loss. -/
theorem integrable_gibbs (μ : Measure W) [IsProbabilityMeasure μ]
    {L f : W → ℝ} (hL : Measurable L) (hL₀ : ∀ w, 0 ≤ L w)
    {t : ℝ} (ht : 0 < t) (hf : Integrable f μ) :
    Integrable f (gibbs μ L t) := by
  rw [gibbs_eq_tilted, integrable_tilted_iff (lossWeight_integrable μ hL hL₀ ht)]
  apply hf.norm.mono'
  · exact (Real.measurable_exp.comp (hL.neg.div_const t)).aestronglyMeasurable.smul
      hf.aestronglyMeasurable
  · exact Eventually.of_forall fun w => by
      rw [norm_smul, Real.norm_eq_abs (Real.exp _), abs_of_pos (Real.exp_pos _)]
      exact mul_le_of_le_one_left (norm_nonneg (f w)) (Real.exp_le_one_iff.mpr
        (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hL₀ w)) ht.le))

theorem entropy_tilt_identity (μ ρ : Measure W) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ρ] {f : W → ℝ}
    (hAC : ρ ≪ μ) (hKL : klDiv ρ μ ≠ ∞)
    (hf : Integrable f ρ) (hExp : Integrable (fun w => Real.exp (f w)) μ) :
    (klDiv ρ (μ.tilted f)).toReal =
      (klDiv ρ μ).toReal - (∫ w, f w ∂ρ) + Real.log (∫ w, Real.exp (f w) ∂μ) := by
  have hllr := (klDiv_ne_top_iff.mp hKL).2
  letI := isProbabilityMeasure_tilted hExp
  have hAC' := hAC.trans (absolutelyContinuous_tilted hExp)
  have hllr' := integrable_llr_tilted_right hAC hf hllr hExp
  rw [toReal_klDiv hAC' hllr', toReal_klDiv hAC hllr,
    integral_llr_tilted_right hAC hf hExp hllr]
  simp

/-- The relative entropy inequality for a comparison law with finite
relative entropy. The exponential moment is under the original prior. -/
theorem entropy_lower_bound (μ ρ : Measure W) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ρ] {f : W → ℝ}
    (hKL : klDiv ρ μ ≠ ∞) (hf : Integrable f ρ)
    (hExp : Integrable (fun w => Real.exp (f w)) μ) :
    (∫ w, f w ∂ρ) ≤ (klDiv ρ μ).toReal + Real.log (∫ w, Real.exp (f w) ∂μ) := by
  have h := entropy_tilt_identity μ ρ (klDiv_ne_top_iff.mp hKL).1 hKL hf hExp
  linarith [ENNReal.toReal_nonneg (a := klDiv ρ (μ.tilted f))]

/-- Every probability comparison with finite KL and empirical risk bounds
the empirical free energy at the physical likelihood temperature. -/
theorem freeEnergy_le_comparison (μ ρ : Measure W) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ρ] {L : W → ℝ}
    (hL : Measurable L) (hL₀ : ∀ w, 0 ≤ L w) {t : ℝ} (ht : 0 < t)
    (hKL : klDiv ρ μ ≠ ∞) (hI : Integrable L ρ) :
    freeEnergy μ L t ≤ (∫ w, L w ∂ρ) + t*(klDiv ρ μ).toReal := by
  have h := entropy_lower_bound μ ρ (f := fun w => -L w/t) hKL
    (hI.neg.div_const t) (lossWeight_integrable μ hL hL₀ ht)
  rw [integral_div, integral_neg] at h
  change -(∫ w, L w ∂ρ)/t ≤ _ + Real.log (partition μ L t) at h
  have hh := mul_le_mul_of_nonneg_right h ht.le
  rw [add_mul, div_mul_cancel₀ _ ht.ne'] at hh
  unfold freeEnergy
  linarith

/-- The actual posterior attains the free energy. Its KL term is finite. -/
theorem freeEnergy_eq_gibbs (μ : Measure W) [IsProbabilityMeasure μ]
    {L : W → ℝ} (hL : Measurable L) (hL₀ : ∀ w, 0 ≤ L w)
    (hI : Integrable L μ) {t : ℝ} (ht : 0 < t) :
    let π := gibbs μ L t
    klDiv π μ ≠ ∞ ∧ freeEnergy μ L t = (∫ w, L w ∂π) + t*(klDiv π μ).toReal := by
  intro π
  letI : IsProbabilityMeasure π := gibbs_probability μ hL hL₀ ht
  have hπI : Integrable L π := integrable_gibbs μ hL hL₀ ht hI
  have hAC : π ≪ μ := tilted_absolutelyContinuous μ _
  have hLLR : llr π μ =ᵐ[π] fun w => -L w/t - Real.log (partition μ L t) :=
    hAC.ae_le (log_rnDeriv_tilted_left_self (lossWeight_integrable μ hL hL₀ ht))
  have hllrI : Integrable (llr π μ) π := by
    rw [integrable_congr hLLR]
    exact (hπI.neg.div_const t).sub (integrable_const _)
  have hdiv : Integrable (fun w => -L w/t) π := hπI.neg.div_const t
  refine ⟨klDiv_ne_top hAC hllrI, ?_⟩
  rw [toReal_klDiv hAC hllrI, probReal_univ, probReal_univ, add_sub_cancel_right,
    integral_congr_ae hLLR, integral_sub hdiv (integrable_const _),
    integral_div, integral_neg, integral_const, probReal_univ, one_smul, freeEnergy]
  field_simp
  ring

/-- The cost of quadratic energy follows from the prior exponential moment.
This version applies equally to a block of coordinates and to all coordinates. -/
theorem posterior_energy_comparison (μ ρ : Measure W) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ρ] {L Q : W → ℝ}
    (hL : Measurable L) (hL₀ : ∀ w, 0 ≤ L w)
    (hLI : Integrable L μ) (hQI : Integrable Q μ)
    {t c M : ℝ} (ht : 0 < t) (hExp : Integrable (fun w => Real.exp (c*Q w)) μ)
    (hMoment : Real.log (∫ w, Real.exp (c*Q w) ∂μ) ≤ M)
    (hKL : klDiv ρ μ ≠ ∞) (hρ : Integrable L ρ) :
    let π := gibbs μ L t
    (∫ w, L w ∂π) + t*c*(∫ w, Q w ∂π) ≤
      (∫ w, L w ∂ρ) + t*(klDiv ρ μ).toReal + t*M := by
  intro π
  letI : IsProbabilityMeasure π := gibbs_probability μ hL hL₀ ht
  obtain ⟨hFin, hEq⟩ := freeEnergy_eq_gibbs μ hL hL₀ hLI ht
  have hQ := integrable_gibbs μ hL hL₀ ht hQI
  have hEnt := entropy_lower_bound μ π (f := fun w => c*Q w) hFin (hQ.const_mul _) hExp
  rw [integral_const_mul] at hEnt
  have h := mul_le_mul_of_nonneg_left (hEnt.trans (add_le_add (le_refl _) hMoment)) ht.le
  have hComp := freeEnergy_le_comparison μ ρ hL hL₀ ht hKL hρ
  nlinarith only [h, hComp, hEq]

end
end NeuralGeneralization.Agnostic
