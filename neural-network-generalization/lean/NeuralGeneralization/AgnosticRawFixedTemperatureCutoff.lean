import NeuralGeneralization.AgnosticRawFixedTemperatureExpectedDensity
import NeuralGeneralization.AgnosticRawFixedTemperatureCenteredRisk

/-! Convert the generalized risk into squared prediction error while
charging the original posterior's contribution from the prior tail. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ProbabilityTheory ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2000000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_fixed_temperature_pointwise_cutoff (μ : Measure W) [IsProbabilityMeasure μ]
    (P : Measure X) [IsProbabilityMeasure P] {n : ℕ} {e : W → X → ℝ}
    (he : Measurable (fun z : W × X => e z.1 z.2))
    {T c : ℝ} (hT : 0 < T) (hc : 0 < c) (hc₁ : c ≤ 1)
    {U : W → ℝ} (hU : Measurable U) {B M : ℝ}
    (hEnv : ∀ w x, |e w x| ≤ U w+B) (hU₂ : Integrable (fun w => (U w+B)^2) μ)
    (S : Fin n → X × ℝ) :
    let F (w : W) := if M < U w then (U w+B)^2 else 0
    let π := gibbs μ (rawSampleLoss e S) T
    (∫ w,∫ x,(e w x)^2 ∂P ∂π) ≤
      (c⁻¹+(M+B)^2/T)*(∫ w,rawFixedTemperatureRisk P (e w) T c ∂π)+(∫ w,F w ∂π) := by
  intro F π
  let m := c⁻¹+(M+B)^2/T
  have hm : 0 ≤ m := by unfold m; positivity
  have hF : Measurable F := ((hU.add measurable_const).pow_const 2).piecewise
    (measurableSet_lt measurable_const hU) measurable_const
  have hFI : Integrable F μ := hU₂.mono' hF.aestronglyMeasurable (ae_of_all _ fun w => by
    unfold F
    split_ifs <;> simp [Real.norm_eq_abs,sq_nonneg])
  let A w := rawFixedTemperatureRisk P (e w) T c
  let J w := ∫ x,(e w x)^2 ∂P
  have hJ : Measurable J := (he.pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hI (w : W) : 0 ≤ J w := integral_nonneg (fun _ => sq_nonneg _)
  have hLocal (w : W) : J w ≤ m*A w+F w := by
    have hEW : Measurable (e w) := he.comp (measurable_const.prodMk measurable_id)
    by_cases hw : M < U w
    · have h := (raw_fixed_temperature_square_le_envelope P hEW (hEnv w)).2
      have hA := raw_fixed_temperature_risk_nonneg P hEW hT hc.le
      unfold F
      rw [if_pos hw]
      exact h.trans (le_add_of_nonneg_left (mul_nonneg hm hA))
    · unfold F
      rw [if_neg hw,add_zero]
      exact raw_fixed_temperature_risk_to_square P hEW hT hc (ae_of_all _ fun x =>
        (hEnv w x).trans (add_le_add_left (not_lt.mp hw) B))
  have hLS : Measurable (rawSampleLoss e S) :=
    (measurable_rawSampleLoss he n).comp (measurable_id.prodMk measurable_const)
  have hLS₀ (w : W) : 0 ≤ rawSampleLoss e S w := Finset.sum_nonneg fun _ _ => sq_nonneg _
  have hJμ : Integrable J μ := hU₂.mono' hJ.aestronglyMeasurable
    (ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (hI w)]
      exact (raw_fixed_temperature_square_le_envelope P
        (he.comp (measurable_const.prodMk measurable_id)) (hEnv w)).2)
  have hAμ : Integrable A μ := hJμ.mono'
    (raw_fixed_temperature_risk_measurable P he T c).aestronglyMeasurable
    (ae_of_all _ fun w => by
      have hEW : Measurable (e w) := he.comp (measurable_const.prodMk measurable_id)
      rw [Real.norm_of_nonneg (raw_fixed_temperature_risk_nonneg P hEW hT hc.le)]
      have h := raw_fixed_temperature_risk_le_square P hEW
        (raw_fixed_temperature_square_le_envelope P hEW (hEnv w)).1 hT hc.le
      exact h.trans (mul_le_of_le_one_left (hI w) hc₁))
  have hAp := integrable_gibbs μ hLS hLS₀ hT hAμ
  have hFp := integrable_gibbs μ hLS hLS₀ hT hFI
  have hJp := integrable_gibbs μ hLS hLS₀ hT hJμ
  have h := integral_mono hJp ((hAp.const_mul m).add hFp) hLocal
  change (∫ w,J w ∂π) ≤ ∫ w,m*A w+F w ∂π at h
  rwa [integral_add (hAp.const_mul m) hFp,integral_const_mul] at h

theorem raw_fixed_temperature_expected_cutoff (μ ρ : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    (P : Measure X) [IsProbabilityMeasure P] (κ : Kernel X ℝ) [IsMarkovKernel κ]
    {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s) (hs : 0 ≤ s) (hT : 0 < T) (hTs : 8*s < T)
    (hCenter : ∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0)
    {n : ℕ} (hn : 0 < n) {e : W → X → ℝ} (he : Measurable (fun z : W × X => e z.1 z.2))
    {U : W → ℝ} (hU : Measurable U) {B M : ℝ}
    (hEnv : ∀ w x, |e w x| ≤ U w+B)
    (hU₂ : Integrable (fun w => (U w+B)^2) μ)
    {D : ℝ} (hD : 0 ≤ D) (hDT : D^2 ≤ T) (hE : ∀ᵐ w ∂ρ, ∀ x, |e w x| ≤ D)
    (hKL : klDiv ρ μ ≠ ∞) :
    let I := iid (P ⊗ₘ κ) n
    let c := 1-2*s/T
    let v := ∫ x,∫ w,(e w x)^2 ∂ρ ∂P
    let F (w : W) := if M < U w then (U w+B)^2 else 0
    let π (S : Fin n → X × ℝ) := gibbs μ (rawSampleLoss e S) T
    let R (S : Fin n → X × ℝ) := ∫ w,∫ x,(e w x)^2 ∂P ∂π S
    Integrable R I ∧ (∫ S,R S ∂I) ≤
      (c⁻¹+(M+B)^2/T)*(v+(T/n)*(klDiv ρ μ).toReal) +
        Real.exp ((klDiv ρ μ).toReal+(n:ℝ)*((Real.exp (3/2)-1)*v/T))*(∫ w,F w ∂μ) := by
  intro I c v F π R
  have hTs' : 2*s < T := by linarith only [hs,hTs]
  have hc : 0 < c := sub_pos.mpr ((div_lt_one hT).mpr hTs')
  let m := c⁻¹+(M+B)^2/T
  have hm : 0 ≤ m := by unfold m; positivity
  let b x := ∫ w,e w x ∂ρ
  let q x := ∫ w,(e w x)^2 ∂ρ
  obtain ⟨hb,hq,hComp⟩ := raw_fixed_comparison_moments ρ e he hE
  have hN := raw_conditional_noise_square_integrable P κ hκ
  obtain ⟨hCI,hCv⟩ := raw_fixed_comparison_population_centered P κ hN hCenter hb hq hD
    (ae_of_all _ (fun x => (hComp x).2.2.1)) (ae_of_all _ (fun x => (hComp x).2.2.2))
  obtain ⟨hAI,hAB⟩ := raw_fixed_temperature_expected_generalized_bound μ ρ P κ hκ hT hTs'.le hn
    he hEnv hU₂ hE hKL hCI
  rw [hCv] at hAB
  have hF : Measurable F := ((hU.add measurable_const).pow_const 2).piecewise
    (measurableSet_lt measurable_const hU) measurable_const
  have hF₀ (w : W) : 0 ≤ F w := by unfold F; split_ifs <;> positivity
  have hFI : Integrable F μ := hU₂.mono' hF.aestronglyMeasurable (ae_of_all _ fun w => by
    unfold F
    split_ifs <;> simp [Real.norm_eq_abs,sq_nonneg])
  obtain ⟨hTI,hTB⟩ := raw_fixed_temperature_expected_density μ ρ P κ hκ hs hT hTs.le hn he
    hDT hE hKL hF hF₀ hFI
  let A w := rawFixedTemperatureRisk P (e w) T c
  let J w := ∫ x,(e w x)^2 ∂P
  let K (S : Fin n → X × ℝ) := ∫ w,A w ∂π S
  let V (S : Fin n → X × ℝ) := ∫ w,F w ∂π S
  have hJ : Measurable J := (he.pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hI (w : W) : 0 ≤ J w := integral_nonneg (fun _ => sq_nonneg _)
  have hc₁ : c ≤ 1 := sub_le_self _ (div_nonneg (by positivity) hT.le)
  have hPoint (S : Fin n → X × ℝ) : R S ≤ m*K S+V S :=
    raw_fixed_temperature_pointwise_cutoff μ P he hT hc hc₁ hU hEnv hU₂ S
  have hRm : Measurable R := measurable_gibbs_integral μ (measurable_rawSampleLoss he n)
    (fun z => Finset.sum_nonneg fun _ _ => sq_nonneg _) (hJ.comp measurable_fst) hT
  have hKI : Integrable K I := hAI
  have hVI : Integrable V I := hTI
  have hRI : Integrable R I := ((hKI.const_mul m).add hVI).mono' hRm.aestronglyMeasurable
    (ae_of_all _ fun S => by rw [Real.norm_of_nonneg (integral_nonneg hI)]; exact hPoint S)
  refine ⟨hRI,?_⟩
  have h := integral_mono hRI ((hKI.const_mul m).add hVI) hPoint
  change (∫ S,R S ∂I) ≤ ∫ S,m*K S+V S ∂I at h
  rw [integral_add (hKI.const_mul m) hVI,integral_const_mul] at h
  exact h.trans (add_le_add (mul_le_mul_of_nonneg_left hAB hm) hTB)

end
end NeuralGeneralization.Agnostic
