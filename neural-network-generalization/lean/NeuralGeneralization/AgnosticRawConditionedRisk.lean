import NeuralGeneralization.AgnosticRawSupportedOracle

/-! Reintroduce the complement of a deterministic proof cutoff in the
posterior-averaged risk. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4500000

variable {W : Type*} [MeasurableSpace W]

theorem gibbs_conditioned_integral_upper (μ : Measure W) [IsProbabilityMeasure μ]
    {L F : W → ℝ} (hL : Measurable L) (hL₀ : ∀ w,0 ≤ L w)
    (hF : Measurable F) (hF₀ : ∀ w,0 ≤ F w) (hFI : Integrable F μ)
    {T : ℝ} (hT : 0 < T) {E : Set W} (hE : MeasurableSet E) (hμE : μ E ≠ 0) :
    (∫ w,F w ∂gibbs μ L T) ≤
      (∫ w,F w ∂gibbs (μ[|E]) L T)+(∫ w in Eᶜ,F w ∂μ)/partition μ L T := by
  let π := gibbs μ L T
  let p := gibbs (μ[|E]) L T
  let Z := partition μ L T
  letI : IsProbabilityMeasure π := gibbs_probability μ hL hL₀ hT
  have hZ : 0 < Z := partition_pos μ hL hL₀ hT
  have hPI : Integrable F π := integrable_gibbs μ hL hL₀ hT hFI
  have hP : π E ≠ 0 := fun h => hμE
    ((absolutelyContinuous_tilted (lossWeight_integrable μ hL hL₀ hT)) h)
  have hPR : 0 < π.real E := ENNReal.toReal_pos hP (measure_ne_top _ _)
  have hPR₁ : π.real E ≤ 1 := by
    rw [← probReal_univ (μ := π)]
    exact measureReal_mono (subset_univ _)
  have hp : (∫ w,F w ∂p) = (∫ w in E,F w ∂π)/π.real E := by
    unfold p
    rw [gibbs_cond_integral μ hL hL₀ hT hE hμE F,ProbabilityTheory.cond,
      integral_smul_measure,smul_eq_mul,ENNReal.toReal_inv,div_eq_inv_mul]
    rfl
  have hOn : (∫ w in E,F w ∂π) ≤ ∫ w,F w ∂p := by
    have h := (eq_div_iff hPR.ne').mp hp
    rw [← h]
    exact mul_le_of_le_one_right (integral_nonneg hF₀) hPR₁
  have hOut : (∫ w in Eᶜ,F w ∂π) ≤ (∫ w in Eᶜ,F w ∂μ)/Z := by
    rw [← integral_indicator hE.compl,integral_gibbs μ hL hL₀ hT,← integral_indicator hE.compl]
    apply div_le_div_of_nonneg_right _ hZ.le
    let C := Eᶜ.indicator F
    have hm : Measurable C := hF.indicator hE.compl
    have hC : Integrable C μ := hFI.indicator hE.compl
    have hC₀ (w : W) : 0 ≤ C w := indicator_nonneg (fun w _ => hF₀ w) w
    have hW₀ (w : W) : 0 ≤ lossWeight L T w := Real.exp_nonneg _
    have hW₁ (w : W) : lossWeight L T w ≤ 1 :=
      Real.exp_le_one_iff.mpr (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hL₀ w)) hT.le)
    have hPt (w : W) : lossWeight L T w*C w ≤ C w :=
      mul_le_of_le_one_left (hC₀ w) (hW₁ w)
    have hW : Measurable (lossWeight L T) := Real.measurable_exp.comp (hL.neg.div_const T)
    have hI : Integrable (fun w => lossWeight L T w*C w) μ :=
      hC.mono' (hW.mul hm).aestronglyMeasurable
        (ae_of_all _ fun w => by rw [Real.norm_of_nonneg (mul_nonneg (hW₀ w) (hC₀ w))]; exact hPt w)
    exact integral_mono hI hC hPt
  change (∫ w,F w ∂π) ≤ _
  rw [← integral_add_compl hE hPI]
  exact add_le_add hOn hOut

end
end NeuralGeneralization.Agnostic
