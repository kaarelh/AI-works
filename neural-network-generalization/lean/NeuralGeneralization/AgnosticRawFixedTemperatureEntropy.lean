import NeuralGeneralization.AgnosticRawFixedTemperatureSample
import NeuralGeneralization.AgnosticEntropy

/-! The Gibbs variational inequalities used with the centered likelihood.
The Gibbs measure is the one built from the raw square loss. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Filter
open scoped ENNReal

noncomputable section

variable {W : Type*} [MeasurableSpace W]

theorem raw_fixed_temperature_posterior_risk_bound (μ ρ : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ] {L Q : W → ℝ}
    (hL : Measurable L) (hL₀ : ∀ w, 0 ≤ L w) (hLI : Integrable L μ)
    (hQI : Integrable Q μ) (hρ : Integrable L ρ) (hKL : klDiv ρ μ ≠ ∞)
    {t B : ℝ} (ht : 0 < t)
    (hExp : Integrable (fun w => Real.exp ((Q w-L w+B)/t)) μ) :
    let π := gibbs μ L t
    (∫ w,Q w ∂π) ≤
      (∫ w,L w ∂ρ)-B+t*((klDiv ρ μ).toReal+Real.log (∫ w,Real.exp ((Q w-L w+B)/t) ∂μ)) := by
  intro π
  letI : IsProbabilityMeasure π := gibbs_probability μ hL hL₀ ht
  have hLπ := integrable_gibbs μ hL hL₀ ht hLI
  have hQπ := integrable_gibbs μ hL hL₀ ht hQI
  obtain ⟨hFin,hFE⟩ := freeEnergy_eq_gibbs μ hL hL₀ hLI ht
  change klDiv π μ ≠ ∞ at hFin
  change freeEnergy μ L t = (∫ w,L w ∂π)+t*(klDiv π μ).toReal at hFE
  have h := entropy_lower_bound μ π (f := fun w => (Q w-L w+B)/t) hFin
    (((hQπ.sub hLπ).add (integrable_const B)).div_const t) hExp
  rw [integral_div] at h
  have he : (∫ w,Q w-L w+B ∂π) = (∫ w,Q w ∂π)-(∫ w,L w ∂π)+B := by
    have hDiff : Integrable (fun w => Q w-L w) π := hQπ.sub hLπ
    rw [integral_add hDiff (integrable_const B),integral_sub hQπ hLπ,
      integral_const,probReal_univ,one_smul]
  rw [he] at h
  have hC := freeEnergy_le_comparison μ ρ hL hL₀ ht hKL hρ
  have hm := (div_le_iff₀ ht).mp h
  nlinarith only [hm,hFE,hC]

theorem raw_fixed_temperature_density_bound (μ ρ : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ] {L : W → ℝ}
    (hL : Measurable L) (hL₀ : ∀ w, 0 ≤ L w) (hρ : Integrable L ρ)
    (hKL : klDiv ρ μ ≠ ∞) {t : ℝ} (ht : 0 < t) (w : W) :
    lossWeight L t w/partition μ L t ≤
      Real.exp (klDiv ρ μ).toReal * Real.exp (((∫ v,L v ∂ρ)-L w)/t) := by
  let Z := partition μ L t
  have hZ : 0 < Z := integral_exp_pos (lossWeight_integrable μ hL hL₀ ht)
  have hFE := freeEnergy_le_comparison μ ρ hL hL₀ ht hKL hρ
  have hP : -Real.log Z ≤ (∫ v,L v ∂ρ)/t+(klDiv ρ μ).toReal := by
    have h : (-Real.log Z)*t ≤ ((∫ v,L v ∂ρ)/t+(klDiv ρ μ).toReal)*t := by
      rw [add_mul,div_mul_cancel₀ _ ht.ne']
      unfold freeEnergy at hFE
      change -t*Real.log Z ≤ _ at hFE
      linarith only [hFE]
    exact le_of_mul_le_mul_right h ht
  unfold lossWeight
  change Real.exp (-L w/t)/Z ≤ _
  rw [← Real.exp_log hZ,← Real.exp_sub,← Real.exp_add]
  apply Real.exp_le_exp.mpr
  rw [sub_div,neg_div]
  linarith only [hP]

end
end NeuralGeneralization.Agnostic
