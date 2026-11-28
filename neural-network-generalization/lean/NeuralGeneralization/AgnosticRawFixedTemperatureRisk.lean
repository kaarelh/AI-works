import NeuralGeneralization.AgnosticRawSieveRisk

/-! Comparison of squared prediction error and the logarithmic
exponential risk used by the raw fixed-temperature oracle. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Filter

noncomputable section

variable {X : Type*} [MeasurableSpace X]

def rawFixedTemperatureRisk (P : Measure X) (e : X → ℝ) (T c : ℝ) : ℝ :=
  -T * Real.log (∫ x, Real.exp (-c*(e x)^2/T) ∂P)

theorem raw_fixed_temperature_weight_integrable (P : Measure X) [IsProbabilityMeasure P]
    {e : X → ℝ} (he : Measurable e) {T c : ℝ} (hT : 0 < T) (hc : 0 ≤ c) :
    Integrable (fun x => Real.exp (-c*(e x)^2/T)) P := by
  apply (integrable_const (1:ℝ)).mono'
    (Real.measurable_exp.comp (((he.pow_const 2).const_mul (-c)).div_const T)).aestronglyMeasurable
  exact ae_of_all _ fun x => by
    change ‖Real.exp (-c*(e x)^2/T)‖ ≤ 1
    rw [Real.norm_of_nonneg (Real.exp_pos _).le]
    apply Real.exp_le_one_iff.mpr
    exact div_nonpos_of_nonpos_of_nonneg (mul_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr hc) (sq_nonneg _)) hT.le

theorem raw_fixed_temperature_risk_nonneg (P : Measure X) [IsProbabilityMeasure P]
    {e : X → ℝ} (he : Measurable e) {T c : ℝ} (hT : 0 < T) (hc : 0 ≤ c) :
    0 ≤ rawFixedTemperatureRisk P e T c := by
  have hI := raw_fixed_temperature_weight_integrable P he hT hc
  have hPos : 0 < ∫ x, Real.exp (-c*(e x)^2/T) ∂P :=
    integral_exp_pos hI
  have hLe : (∫ x, Real.exp (-c*(e x)^2/T) ∂P) ≤ 1 := by
    have h := integral_mono hI (integrable_const (1:ℝ)) (fun x =>
      Real.exp_le_one_iff.mpr (div_nonpos_of_nonpos_of_nonneg
        (mul_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr hc) (sq_nonneg (e x))) hT.le))
    simpa using h
  exact mul_nonneg_of_nonpos_of_nonpos (neg_nonpos.mpr hT.le) (Real.log_nonpos hPos.le hLe)

theorem raw_fixed_temperature_square_le_envelope (P : Measure X) [IsProbabilityMeasure P]
    {e : X → ℝ} (he : Measurable e) {U : ℝ} (hU : ∀ x, |e x| ≤ U) :
    Integrable (fun x => (e x)^2) P ∧ (∫ x,(e x)^2 ∂P) ≤ U^2 := by
  have hSq (x : X) : (e x)^2 ≤ U^2 := by
    rw [← sq_abs (e x)]
    exact pow_le_pow_left₀ (abs_nonneg _) (hU x) 2
  have hI : Integrable (fun x => (e x)^2) P := (integrable_const (U^2)).mono'
    (he.pow_const 2).aestronglyMeasurable (ae_of_all _ fun x => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hSq x)
  refine ⟨hI,?_⟩
  simpa only [integral_const,probReal_univ,one_smul] using integral_mono hI (integrable_const _) hSq

theorem raw_fixed_temperature_risk_to_square (P : Measure X) [IsProbabilityMeasure P]
    {e : X → ℝ} (he : Measurable e) {T c R : ℝ} (hT : 0 < T) (hc : 0 < c)
    (hR : ∀ᵐ x ∂P, |e x| ≤ R) :
    (∫ x,(e x)^2 ∂P) ≤ (c⁻¹+R^2/T)*rawFixedTemperatureRisk P e T c := by
  let B := c⁻¹+R^2/T
  let K (x : X) := Real.exp (-c*(e x)^2/T)
  have hB : 0 < B := by unfold B; positivity
  have hKI : Integrable K P := raw_fixed_temperature_weight_integrable P he hT hc.le
  have hK₀ : 0 < ∫ x,K x ∂P := integral_exp_pos (f := fun x => -c*(e x)^2/T) hKI
  have hsq : ∀ᵐ x ∂P, (e x)^2 ≤ R^2 := hR.mono fun x hx => by
    rw [← sq_abs (e x)]
    exact pow_le_pow_left₀ (abs_nonneg _) hx 2
  have hEI : Integrable (fun x => (e x)^2) P := (integrable_const (R^2)).mono'
    (he.pow_const 2).aestronglyMeasurable (hsq.mono fun x hx => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hx)
  have hPoint : ∀ᵐ x ∂P, (e x)^2 ≤ (B*T)*(1-K x) := by
    filter_upwards [hsq] with x hx
    let u := c*(e x)^2/T
    have hu : 0 ≤ u := by unfold u; positivity
    have ha : 1+u ≤ c*B := by
      have h := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hx hc.le) hT.le
      unfold B u
      rw [mul_add,mul_inv_cancel₀ hc.ne',← mul_div_assoc]
      linarith only [h]
    have hE : K x ≤ 1/(1+u) := by
      change Real.exp (-c*(e x)^2/T) ≤ _
      rw [show -c*(e x)^2/T = -u by unfold u; ring, Real.exp_neg,one_div]
      exact inv_anti₀ (by positivity : 0 < 1+u) (by simpa only [add_comm] using Real.add_one_le_exp u)
    have hLower : u/(1+u) ≤ 1-K x := by
      have heq : u/(1+u) = 1-1/(1+u) := by field_simp; ring
      rw [heq]
      exact sub_le_sub_left hE _
    have hU : u ≤ (c*B)*(1-K x) := by
      have heq : u = (1+u)*(u/(1+u)) := by field_simp
      exact (le_of_eq heq).trans (mul_le_mul ha hLower (by positivity) (mul_nonneg hc.le hB.le))
    have hh := mul_le_mul_of_nonneg_right hU (div_nonneg hT.le hc.le)
    have h₁ : u*(T/c) = (e x)^2 := by unfold u; field_simp
    have h₂ : c*B*(1-K x)*(T/c) = B*T*(1-K x) := by field_simp
    rwa [h₁,h₂] at hh
  have hInt := integral_mono_ae hEI ((integrable_const (1:ℝ)).sub hKI |>.const_mul (B*T)) hPoint
  change (∫ x,(e x)^2 ∂P) ≤ ∫ x,(B*T)*(1-K x) ∂P at hInt
  rw [integral_const_mul,integral_sub (integrable_const _) hKI,integral_const,probReal_univ,one_smul] at hInt
  have hLog := Real.log_le_sub_one_of_pos hK₀
  apply hInt.trans
  unfold rawFixedTemperatureRisk
  change B*T*(1-∫ x,K x ∂P) ≤ B*(-T*Real.log (∫ x,K x ∂P))
  have h := mul_le_mul_of_nonneg_left (show 1-(∫ x,K x ∂P) ≤ -(Real.log (∫ x,K x ∂P)) by linarith only [hLog])
    (show 0 ≤ B*T by positivity)
  exact h.trans_eq (by ring)

end
end NeuralGeneralization.Agnostic
