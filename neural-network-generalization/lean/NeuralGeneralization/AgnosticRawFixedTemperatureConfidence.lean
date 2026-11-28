import NeuralGeneralization.AgnosticRawFixedTemperatureGeneralized
import NeuralGeneralization.AgnosticRawFixedTemperatureConfidenceMoment

/-! Confidence bounds for the generalized risk. The event uses the
unrestricted posterior and the deterministic compiler comparison law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ProbabilityTheory ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2800000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_fixed_temperature_confidence_generalized_bound (μ ρ : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    (P : Measure X) [IsProbabilityMeasure P] (κ : Kernel X ℝ) [IsMarkovKernel κ]
    {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s) (hs : 0 ≤ s) (hT : 0 < T) (hTs : 8*s ≤ T)
    {n : ℕ} (hn : 0 < n) {e : W → X → ℝ} (he : Measurable (fun z : W × X => e z.1 z.2))
    {U : W → ℝ} (hU : ∀ w x, |e w x| ≤ U w) (hU₂ : Integrable (fun w => (U w)^2) μ)
    {M : ℝ} (hM : M^2 ≤ T) (hE : ∀ᵐ w ∂ρ, ∀ x, |e w x| ≤ M) (hKL : klDiv ρ μ ≠ ∞)
    (η : ℝ) :
    let I := iid (P ⊗ₘ κ) n
    let A w := rawFixedTemperatureRisk P (e w) T (1-2*s/T)
    let π (S : Fin n → X × ℝ) := gibbs μ (rawSampleLoss e S) T
    let v := ∫ x,∫ w,(e w x)^2 ∂ρ ∂P
    I.real {S | (Real.exp (5/4)-1)*v+(T/n)*((klDiv ρ μ).toReal+2*η) <
      ∫ w,A w ∂π S} ≤ 2*Real.exp (-η) := by
  intro I A π v
  let t := T/n
  let γ := Real.exp (5/4)-1
  let k := (klDiv ρ μ).toReal
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have ht : 0 < t := div_pos hT hn₀
  have hTs' : 2*s ≤ T := by linarith only [hs,hTs]
  have hc : 0 ≤ 1-2*s/T := sub_nonneg.mpr ((div_le_one hT).mpr hTs')
  let c := 1-2*s/T
  have hA : Measurable A := raw_fixed_temperature_risk_measurable P he T c
  have hAI : Integrable A μ := by
    apply (hU₂.const_mul c).mono' hA.aestronglyMeasurable
    apply ae_of_all
    intro w
    have hew : Measurable (e w) := he.comp (measurable_const.prodMk measurable_id)
    rw [Real.norm_of_nonneg (raw_fixed_temperature_risk_nonneg P hew hT hc)]
    obtain ⟨hI,hU'⟩ := raw_fixed_temperature_square_le_envelope P hew (hU w)
    have h := raw_fixed_temperature_risk_le_square P hew hI hT hc
    exact h.trans (mul_le_mul_of_nonneg_left hU' hc)
  let F (w : W) (S : Fin n → X × ℝ) := Real.exp (((n:ℝ)*A w-∑ i,rawCenteredLoss (e w) (S i))/T)
  let J (S : Fin n → X × ℝ) := ∫ w,F w S ∂μ
  have hJ₀ (S : Fin n → X × ℝ) : 0 ≤ J S := integral_nonneg (fun _ => (Real.exp_pos _).le)
  obtain ⟨hF,hJI,hJ⟩ := raw_fixed_temperature_prior_exponential μ P κ hκ hT hTs' he n
  let b x := ∫ w,e w x ∂ρ
  let q x := ∫ w,(e w x)^2 ∂ρ
  obtain ⟨hb,hq,hComp⟩ := raw_fixed_comparison_moments ρ e he hE
  let L := rawFixedComparisonLoss b q
  let H (S : Fin n → X × ℝ) := Real.exp ((∑ i,L (S i))/T)
  have hL : Measurable L :=
    (hq.comp measurable_fst).sub (((hb.comp measurable_fst).mul measurable_snd).const_mul 2)
  have hH : Measurable H := Real.measurable_exp.comp
    ((Finset.measurable_sum _ fun i _ => hL.comp (measurable_pi_apply i)).div_const T)
  obtain ⟨hHI,hHMean⟩ := raw_fixed_temperature_comparison_iid_moment P κ hκ hs hT hTs hb hq
    (ae_of_all _ fun x => (hComp x).2.2.1) (ae_of_all _ fun x => (hComp x).2.2.2.trans hM) n
  let B₁ : Set (Fin n → X × ℝ) := {S | Real.exp η < J S}
  let B₂ : Set (Fin n → X × ℝ) := {S | Real.exp ((n:ℝ)*(γ*v/T)+η) < H S}
  let B₀ : Set (Fin n → X × ℝ) := {S | ¬Integrable (fun w => F w S) μ}
  have hB₀ : I.real B₀ = 0 := (measureReal_eq_zero_iff (measure_ne_top I B₀)).mpr (ae_iff.mp hF)
  have hB₁ : I.real B₁ ≤ Real.exp (-η) := by
    have hI' : Integrable J I := hJI
    have hF' : Measurable (fun z : W × (Fin n → X × ℝ) => F z.1 z.2) := by
      unfold F
      have hLs (i : Fin n) : Measurable fun z : W × (Fin n → X × ℝ) =>
          rawCenteredLoss (e z.1) (z.2 i) := by
        have hZ := (measurable_pi_apply i).comp
          (measurable_snd : Measurable (Prod.snd : W × (Fin n → X × ℝ) → _))
        have hE' := he.comp (measurable_fst.prodMk hZ.fst)
        exact (hE'.pow_const 2).sub ((hE'.mul hZ.snd).const_mul 2)
      exact Real.measurable_exp.comp ((((hA.comp measurable_fst).const_mul (n:ℝ)).sub
        (Finset.measurable_sum _ fun i _ => hLs i)).div_const T)
    have hMeas : MeasurableSet B₁ := measurableSet_lt measurable_const
      hF'.stronglyMeasurable.integral_prod_left'.measurable
    have h := markov_real_event I hI' (ae_of_all _ hJ₀) hMeas (Real.exp_pos η)
      (fun _ hx => (show Real.exp η < J _ from hx).le)
    rw [Real.exp_neg,inv_eq_one_div]
    exact h.trans (div_le_div_of_nonneg_right hJ (Real.exp_nonneg _))
  have hB₂ : I.real B₂ ≤ Real.exp (-η) := by
    have hI' : Integrable H I := hHI
    have hMeas : MeasurableSet B₂ := measurableSet_lt measurable_const hH
    have h := markov_real_event I hI' (ae_of_all _ fun _ => (Real.exp_pos _).le) hMeas (Real.exp_pos _)
      (fun _ hx => (show _ < H _ from hx).le)
    apply h.trans
    have hHm : (∫ S,H S ∂I) ≤ Real.exp ((n:ℝ)*(γ*v/T)) := hHMean
    exact (div_le_div_of_nonneg_right hHm (Real.exp_nonneg _)).trans_eq (by rw [← Real.exp_sub]; congr 1; ring)
  have hSubset : {S | γ*v+t*(k+2*η) < ∫ w,A w ∂π S} ⊆ B₀ ∪ B₁ ∪ B₂ := by
    intro S hS
    by_contra hOut
    have hFS : Integrable (fun w => F w S) μ := by
      by_contra h
      exact hOut (Or.inl (Or.inl h))
    have hJS : J S ≤ Real.exp η := le_of_not_gt fun h => hOut (Or.inl (Or.inr h))
    have hHS : H S ≤ Real.exp ((n:ℝ)*(γ*v/T)+η) := le_of_not_gt fun h => hOut (Or.inr h)
    have hJPos : 0 < J S := integral_exp_pos (by exact hFS)
    have hLog := Real.log_le_log hJPos hJS
    rw [Real.log_exp] at hLog
    have hEmp : averageLoss L S ≤ γ*v+t*η := by
      have h := Real.exp_le_exp.mp hHS
      have hm := (div_le_iff₀ hT).mp h
      unfold t averageLoss
      apply (div_le_iff₀ hn₀).mpr
      rw [add_mul]
      have hEq : T/(n:ℝ)*η*(n:ℝ) = T*η := by field_simp
      rw [hEq]
      have hEq' : ((n:ℝ)*(γ*v/T)+η)*T = γ*v*(n:ℝ)+T*η := by field_simp
      linarith only [hm,hEq']
    have h := raw_fixed_temperature_pointwise_generalized_bound μ ρ hn hT he hU hU₂ hE hKL hAI S hFS
    change (∫ w,A w ∂π S) ≤ averageLoss L S+t*(k+Real.log (J S)) at h
    have h' := mul_le_mul_of_nonneg_left hLog ht.le
    exact (not_lt.mpr (show (∫ w,A w ∂π S) ≤ γ*v+t*(k+2*η) by linarith only [h,h',hEmp])) hS
  apply (measureReal_mono hSubset).trans
  apply (measureReal_union_le _ _).trans
  have h := (measureReal_union_le (μ := I) B₀ B₁).trans (add_le_add hB₀.le hB₁)
  linarith only [h,hB₂]

end
end NeuralGeneralization.Agnostic
