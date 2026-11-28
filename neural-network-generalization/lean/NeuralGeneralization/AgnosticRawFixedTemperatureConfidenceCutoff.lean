import NeuralGeneralization.AgnosticRawFixedTemperatureConfidence
import NeuralGeneralization.AgnosticRawFixedTemperatureCutoff

/-! A confidence bound for the posterior's squared prediction error,
using the same prior-tail integral as the expected-risk bound. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ProbabilityTheory ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2500000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_fixed_temperature_confidence_cutoff (μ ρ : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    (P : Measure X) [IsProbabilityMeasure P] (κ : Kernel X ℝ) [IsMarkovKernel κ]
    {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s) (hs : 0 ≤ s) (hT : 0 < T) (hTs : 8*s < T)
    {n : ℕ} (hn : 0 < n) {e : W → X → ℝ} (he : Measurable (fun z : W × X => e z.1 z.2))
    {U : W → ℝ} (hU : Measurable U) {B M : ℝ}
    (hEnv : ∀ w x, |e w x| ≤ U w+B) (hU₂ : Integrable (fun w => (U w+B)^2) μ)
    {D : ℝ} (hDT : D^2 ≤ T) (hE : ∀ᵐ w ∂ρ, ∀ x, |e w x| ≤ D) (hKL : klDiv ρ μ ≠ ∞)
    {η ℓ : ℝ} (hℓ : 0 < ℓ) :
    let I := iid (P ⊗ₘ κ) n
    let c := 1-2*s/T
    let v := ∫ x,∫ w,(e w x)^2 ∂ρ ∂P
    let F (w : W) := if M < U w then (U w+B)^2 else 0
    let π (S : Fin n → X × ℝ) := gibbs μ (rawSampleLoss e S) T
    let A := (Real.exp (5/4)-1)*v+(T/n)*((klDiv ρ μ).toReal+2*η)
    Real.exp ((klDiv ρ μ).toReal+(n:ℝ)*((Real.exp (3/2)-1)*v/T))*(∫ w,F w ∂μ)
      ≤ ℓ*Real.exp (-η) →
    I.real {S | (c⁻¹+(M+B)^2/T)*A+ℓ < ∫ w,∫ x,(e w x)^2 ∂P ∂π S} ≤ 3*Real.exp (-η) := by
  intro I c v F π A hTail
  have hc : 0 < c := sub_pos.mpr ((div_lt_one hT).mpr (by linarith only [hs,hTs]))
  have hc₁ : c ≤ 1 := sub_le_self _ (div_nonneg (by positivity) hT.le)
  let m := c⁻¹+(M+B)^2/T
  have hm : 0 ≤ m := by unfold m; positivity
  let J (S : Fin n → X × ℝ) := ∫ w,rawFixedTemperatureRisk P (e w) T c ∂π S
  let V (S : Fin n → X × ℝ) := ∫ w,F w ∂π S
  let B₁ : Set (Fin n → X × ℝ) := {S | A < J S}
  let B₂ : Set (Fin n → X × ℝ) := {S | ℓ < V S}
  have hF : Measurable F := ((hU.add measurable_const).pow_const 2).piecewise
    (measurableSet_lt measurable_const hU) measurable_const
  have hF₀ (w : W) : 0 ≤ F w := by unfold F; split_ifs <;> positivity
  have hFI : Integrable F μ := hU₂.mono' hF.aestronglyMeasurable (ae_of_all _ fun w => by
    unfold F
    split_ifs <;> simp [Real.norm_eq_abs,sq_nonneg])
  have hV : Measurable V := measurable_gibbs_integral μ (measurable_rawSampleLoss he n)
    (fun _ => Finset.sum_nonneg fun _ _ => sq_nonneg _) (hF.comp measurable_fst) hT
  obtain ⟨hVI,hVB⟩ := raw_fixed_temperature_expected_density μ ρ P κ hκ hs hT hTs.le hn he
    hDT hE hKL hF hF₀ hFI
  have hB₁ : I.real B₁ ≤ 2*Real.exp (-η) :=
    raw_fixed_temperature_confidence_generalized_bound μ ρ P κ hκ hs hT hTs.le hn he
      hEnv hU₂ hDT hE hKL η
  have hB₂ : I.real B₂ ≤ Real.exp (-η) := by
    have hVI' : Integrable V I := hVI
    have h := markov_real_event I hVI' (ae_of_all _ fun S => integral_nonneg hF₀)
      (measurableSet_lt measurable_const hV) hℓ (fun S hS => (show ℓ < V S from hS).le)
    exact h.trans ((div_le_iff₀ hℓ).mpr ((hVB.trans hTail).trans_eq (mul_comm _ _)))
  have hSub : {S | m*A+ℓ < ∫ w,∫ x,(e w x)^2 ∂P ∂π S} ⊆ B₁ ∪ B₂ := by
    intro S hS
    by_contra hOut
    have hJ : J S ≤ A := le_of_not_gt fun h => hOut (Or.inl h)
    have hV' : V S ≤ ℓ := le_of_not_gt fun h => hOut (Or.inr h)
    have h := raw_fixed_temperature_pointwise_cutoff μ P he hT hc hc₁ hU (M := M) hEnv hU₂ S
    change (∫ w,∫ x,(e w x)^2 ∂P ∂π S) ≤ m*J S+V S at h
    exact (not_lt.mpr (h.trans (add_le_add (mul_le_mul_of_nonneg_left hJ hm) hV'))) hS
  apply (measureReal_mono hSub).trans
  exact (measureReal_union_le _ _).trans ((add_le_add hB₁ hB₂).trans_eq (by ring))

end
end NeuralGeneralization.Agnostic
