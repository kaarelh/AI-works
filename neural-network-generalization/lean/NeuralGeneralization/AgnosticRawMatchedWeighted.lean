import NeuralGeneralization.AgnosticRawMatchedEvidence

/-! Integrate the likelihood ratio against deterministic prior weights
and a measurable acceptance event. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4300000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_matched_weighted_ratio (μ : Measure W) [IsProbabilityMeasure μ]
    (P : Measure X) [IsProbabilityMeasure P] {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ))
    {n : ℕ} {e : W → X → ℝ} (he : Measurable (fun z : W × X => e z.1 z.2))
    {F : W → ℝ} (hF : Measurable F) (hFI : Integrable F μ) (hF₀ : ∀ w,0 ≤ F w)
    {Accept : Set (Fin n → X × ℝ)} (hAccept : MeasurableSet Accept) {c : ℝ}
    (hc : ∀ w, 0 < F w → (∫ S in Accept,rawMatchedRatio σ₂ (e w) S
      ∂iid (P ⊗ₘ rawGaussianNoise X σ₂) n) ≤ c) :
    let I := iid (P ⊗ₘ rawGaussianNoise X σ₂) n
    let J (S : Fin n → X × ℝ) := ∫ w,rawMatchedRatio σ₂ (e w) S*F w ∂μ
    Measurable J ∧ Integrable (Accept.indicator J) I ∧
      (∫ S in Accept,J S ∂I) ≤ c*∫ w,F w ∂μ := by
  intro I J
  let R (z : W × (Fin n → X × ℝ)) := rawMatchedRatio σ₂ (e z.1) z.2
  let L (z : W × (Fin n → X × ℝ)) := R z*F z.1
  have hR : Measurable R := raw_matched_ratio_measurable he σ₂ n
  have hL : Measurable L := hR.mul (hF.comp measurable_fst)
  have hL₀ (z : W × (Fin n → X × ℝ)) : 0 ≤ L z :=
    mul_nonneg (Real.exp_nonneg _) (hF₀ _)
  have hS (w : W) : Integrable (fun S => R (w,S)) I ∧ (∫ S,R (w,S) ∂I) = 1 :=
    raw_matched_ratio_expectation P hσ (he.comp (measurable_const.prodMk measurable_id)) n
  have hLI : Integrable L (μ.prod I) := by
    apply (integrable_prod_iff hL.aestronglyMeasurable).mpr
    refine ⟨ae_of_all _ (fun w => (hS w).1.mul_const (F w)),?_⟩
    have h (w : W) : (∫ S,‖L (w,S)‖ ∂I) = F w := by
      simp_rw [Real.norm_of_nonneg (hL₀ (w,_))]
      change (∫ S,R (w,S)*F w ∂I) = _
      rw [integral_mul_const,(hS w).2,one_mul]
    simpa only [h] using hFI
  let A : Set (W × (Fin n → X × ℝ)) := Prod.snd ⁻¹' Accept
  let H := A.indicator L
  have hA : MeasurableSet A := measurable_snd hAccept
  have hHI : Integrable H (μ.prod I) := hLI.indicator hA
  have hHJ (S : Fin n → X × ℝ) : (∫ w,H (w,S) ∂μ) = Accept.indicator J S := by
    by_cases hM : S ∈ Accept
    · rw [indicator_of_mem hM]
      apply integral_congr_ae
      exact ae_of_all _ (fun w => indicator_of_mem (show (w,S) ∈ A from hM) _)
    · rw [indicator_of_notMem hM]
      simp_rw [show ∀ w : W, H (w,S) = 0 from fun w => indicator_of_notMem
        (show (w,S) ∉ A from hM) _,integral_zero]
  have hEq (w : W) : (∫ S,H (w,S) ∂I) = (∫ S in Accept,R (w,S) ∂I)*F w := by
    rw [← integral_indicator hAccept,← integral_mul_const]
    apply integral_congr_ae
    apply ae_of_all
    intro S
    change H (w,S) = Accept.indicator (fun s => R (w,s)) S*F w
    by_cases hM : S ∈ Accept
    · rw [show H (w,S) = L (w,S) from indicator_of_mem (show (w,S) ∈ A from hM) _,
        indicator_of_mem hM]
    · rw [show H (w,S) = 0 from indicator_of_notMem (show (w,S) ∉ A from hM) _,
        indicator_of_notMem hM,zero_mul]
  refine ⟨hL.stronglyMeasurable.integral_prod_left'.measurable,?_,?_⟩
  · simpa only [hHJ] using hHI.integral_prod_right
  · rw [← integral_indicator hAccept]
    simp_rw [← hHJ]
    rw [← integral_integral_swap (f := fun w S => H (w,S)) hHI]
    apply (integral_mono hHI.integral_prod_left (hFI.const_mul c) ?_).trans_eq
      (integral_const_mul c F)
    intro w
    change (∫ S,H (w,S) ∂I) ≤ c*F w
    rw [hEq]
    by_cases hw : 0 < F w
    · exact mul_le_mul_of_nonneg_right (hc w hw) (hF₀ w)
    · rw [le_antisymm (not_lt.mp hw) (hF₀ w),mul_zero,mul_zero]

end
end NeuralGeneralization.Agnostic
