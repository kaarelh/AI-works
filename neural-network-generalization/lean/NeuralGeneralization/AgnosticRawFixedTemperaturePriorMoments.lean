import NeuralGeneralization.AgnosticRawFixedTemperatureComparison

/-! Integrating the generalized-risk exponential over the full prior
costs at most one in sample expectation. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ProbabilityTheory

noncomputable section

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_fixed_temperature_risk_measurable (P : Measure X) [SFinite P]
    {e : W → X → ℝ} (he : Measurable (fun z : W × X => e z.1 z.2)) (T c : ℝ) :
    Measurable (fun w => rawFixedTemperatureRisk P (e w) T c) := by
  have h : Measurable fun z : W × X => Real.exp (-c*(e z.1 z.2)^2/T) :=
    Real.measurable_exp.comp (((he.pow_const 2).const_mul (-c)).div_const T)
  exact (Real.measurable_log.comp h.stronglyMeasurable.integral_prod_right'.measurable).const_mul (-T)

theorem raw_fixed_temperature_prior_exponential (μ : Measure W) [IsProbabilityMeasure μ]
    (P : Measure X) [IsProbabilityMeasure P] (κ : Kernel X ℝ) [IsMarkovKernel κ]
    {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s) (hT : 0 < T) (hTs : 2*s ≤ T)
    {e : W → X → ℝ} (he : Measurable (fun z : W × X => e z.1 z.2)) (n : ℕ) :
    let I := iid (P ⊗ₘ κ) n
    let A w := rawFixedTemperatureRisk P (e w) T (1-2*s/T)
    let F (w : W) (S : Fin n → X × ℝ) :=
      Real.exp (((n:ℝ)*A w-∑ i,rawCenteredLoss (e w) (S i))/T)
    (∀ᵐ S ∂I, Integrable (fun w => F w S) μ) ∧
      Integrable (fun S => ∫ w,F w S ∂μ) I ∧ (∫ S,∫ w,F w S ∂μ ∂I) ≤ 1 := by
  intro I A F
  have hA : Measurable A := raw_fixed_temperature_risk_measurable P he T _
  have hL (i : Fin n) : Measurable fun z : W × (Fin n → X × ℝ) =>
      rawCenteredLoss (e z.1) (z.2 i) := by
    have hX := (measurable_pi_apply i).comp
      (measurable_snd : Measurable (Prod.snd : W × (Fin n → X × ℝ) → _))
    have h := he.comp (measurable_fst.prodMk hX.fst)
    exact (h.pow_const 2).sub ((h.mul hX.snd).const_mul 2)
  have hF : Measurable (fun z : W × (Fin n → X × ℝ) => F z.1 z.2) :=
    Real.measurable_exp.comp ((((hA.comp measurable_fst).const_mul (n:ℝ)).sub
      (Finset.measurable_sum _ fun i _ => hL i)).div_const T)
  have hBand (w : W) : Integrable (F w) I ∧ (∫ S,F w S ∂I) ≤ 1 :=
    raw_fixed_temperature_iid_exponential P κ hκ hT hTs
      (he.comp (measurable_const.prodMk measurable_id) : Measurable (e w)) n
  let J (w : W) := ∫ S,F w S ∂I
  have hJ₀ (w : W) : 0 ≤ J w := integral_nonneg (fun _ => (Real.exp_pos _).le)
  have hJI : Integrable J μ := (integrable_const (1:ℝ)).mono'
    hF.stronglyMeasurable.integral_prod_right'.aestronglyMeasurable
      (ae_of_all _ fun w => by rw [Real.norm_of_nonneg (hJ₀ w)]; exact (hBand w).2)
  have hJI' : Integrable (fun w => ∫ S,‖F w S‖ ∂I) μ := by
    have h : (fun w => ∫ S,‖F w S‖ ∂I) = J := by
      funext w
      apply integral_congr_ae
      exact ae_of_all _ (fun S => Real.norm_of_nonneg (Real.exp_pos _).le)
    rwa [h]
  have hFI : Integrable (fun z : W × (Fin n → X × ℝ) => F z.1 z.2) (μ.prod I) :=
    (integrable_prod_iff hF.aestronglyMeasurable).mpr ⟨ae_of_all _ (fun w => (hBand w).1),hJI'⟩
  have hSwap := hFI.swap
  refine ⟨hSwap.prod_right_ae,hSwap.integral_prod_left,?_⟩
  rw [← integral_integral_swap hFI]
  have h := integral_mono hJI (integrable_const (1:ℝ)) (fun w => (hBand w).2)
  simpa only [integral_const,probReal_univ,one_smul] using h

end
end NeuralGeneralization.Agnostic
