import NeuralGeneralization.AgnosticRawFixedTemperaturePriorMoments

/-! Expected generalized risk for the fixed-temperature posterior.
The evidence exponential is integrated over every parameter. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ProbabilityTheory ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1500000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

omit [MeasurableSpace W] [MeasurableSpace X] in
theorem raw_lossWeight_empirical_eq (e : W → X → ℝ) {n : ℕ} (hn : 0 < n)
    (S : Fin n → X × ℝ) (T : ℝ) :
    lossWeight (fun w => empiricalRisk S (e w)) (T/n) = lossWeight (rawSampleLoss e S) T := by
  funext w
  unfold lossWeight empiricalRisk rawSampleLoss
  congr 1
  rw [neg_div,div_div_div_cancel_right₀ (Nat.cast_ne_zero.mpr hn.ne'),neg_div]

omit [MeasurableSpace X] in
theorem raw_gibbs_empirical_eq (μ : Measure W) (e : W → X → ℝ) {n : ℕ} (hn : 0 < n)
    (S : Fin n → X × ℝ) (T : ℝ) :
    gibbs μ (fun w => empiricalRisk S (e w)) (T/n) = gibbs μ (rawSampleLoss e S) T := by
  unfold gibbs partition
  rw [raw_lossWeight_empirical_eq e hn S T]

theorem raw_fixed_temperature_pointwise_generalized_bound (μ ρ : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    {n : ℕ} (hn : 0 < n) {T : ℝ} (hT : 0 < T) {e : W → X → ℝ}
    (he : Measurable (fun z : W × X => e z.1 z.2))
    {U : W → ℝ} (hU : ∀ w x, |e w x| ≤ U w) (hU₂ : Integrable (fun w => (U w)^2) μ)
    {M : ℝ} (hE : ∀ᵐ w ∂ρ, ∀ x, |e w x| ≤ M) (hKL : klDiv ρ μ ≠ ∞)
    {A : W → ℝ} (hAI : Integrable A μ) (S : Fin n → X × ℝ)
    (hFS : Integrable (fun w => Real.exp (((n:ℝ)*A w-∑ i,rawCenteredLoss (e w) (S i))/T)) μ) :
    let F w := Real.exp (((n:ℝ)*A w-∑ i,rawCenteredLoss (e w) (S i))/T)
    let L := rawFixedComparisonLoss (fun x => ∫ w,e w x ∂ρ) (fun x => ∫ w,(e w x)^2 ∂ρ)
    (∫ w,A w ∂gibbs μ (rawSampleLoss e S) T) ≤
      averageLoss L S+(T/n)*((klDiv ρ μ).toReal+Real.log (∫ w,F w ∂μ)) := by
  intro F L
  let E w := empiricalRisk S (e w)
  let B := empiricalRisk S (fun _ => 0)
  let t := T/n
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have ht : 0 < t := div_pos hT hn₀
  have hEm : Measurable E :=
    ((measurable_rawSampleLoss he n).comp (measurable_id.prodMk measurable_const)).div_const _
  have hE₀ (w : W) : 0 ≤ E w := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) hn₀.le
  have hEI := raw_sieve_empirical_loss_integrable μ e he U hU hU₂ S
  obtain ⟨hρ,hComp⟩ := raw_fixed_comparison_empirical ρ e he hE S
  have hEq (w : W) : Real.exp ((A w-E w+B)/t) = F w := by
    unfold F E B t
    rw [raw_empirical_centered_identity (e w) S]
    congr 1
    unfold averageLoss
    field_simp
    ring
  have hExp : Integrable (fun w => Real.exp ((A w-E w+B)/t)) μ := by
    simp_rw [hEq]
    exact hFS
  have h := raw_fixed_temperature_posterior_risk_bound μ ρ hEm hE₀ hEI hAI hρ hKL ht hExp
  change _ ≤ _ at h
  rw [raw_gibbs_empirical_eq μ e hn S T] at h
  simp_rw [hEq] at h
  change (∫ w,E w ∂ρ) = averageLoss L S+B at hComp
  rw [hComp,add_sub_cancel_right] at h
  exact h

theorem raw_fixed_temperature_expected_generalized_bound (μ ρ : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    (P : Measure X) [IsProbabilityMeasure P] (κ : Kernel X ℝ) [IsMarkovKernel κ]
    {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s) (hT : 0 < T) (hTs : 2*s ≤ T)
    {n : ℕ} (hn : 0 < n) {e : W → X → ℝ} (he : Measurable (fun z : W × X => e z.1 z.2))
    {U : W → ℝ} (hU : ∀ w x, |e w x| ≤ U w) (hU₂ : Integrable (fun w => (U w)^2) μ)
    {M : ℝ} (hE : ∀ᵐ w ∂ρ, ∀ x, |e w x| ≤ M) (hKL : klDiv ρ μ ≠ ∞)
    (hV : Integrable (rawFixedComparisonLoss (fun x => ∫ w,e w x ∂ρ) (fun x => ∫ w,(e w x)^2 ∂ρ))
      (P ⊗ₘ κ)) :
    let I := iid (P ⊗ₘ κ) n
    let A w := rawFixedTemperatureRisk P (e w) T (1-2*s/T)
    let π (S : Fin n → X × ℝ) := gibbs μ (rawSampleLoss e S) T
    let L := rawFixedComparisonLoss (fun x => ∫ w,e w x ∂ρ) (fun x => ∫ w,(e w x)^2 ∂ρ)
    Integrable (fun S => ∫ w,A w ∂π S) I ∧
      (∫ S,∫ w,A w ∂π S ∂I) ≤ (∫ z,L z ∂(P ⊗ₘ κ))+(T/n)*(klDiv ρ μ).toReal := by
  intro I A π L
  let t := T/n
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have ht : 0 < t := div_pos hT hn₀
  have hI₀ : ∀ w, 0 ≤ A w := fun w =>
    raw_fixed_temperature_risk_nonneg P (he.comp (measurable_const.prodMk measurable_id)) hT
      (sub_nonneg.mpr ((div_le_one hT).mpr hTs))
  have hA : Measurable A := raw_fixed_temperature_risk_measurable P he T _
  have hAI : Integrable A μ := by
    let c := 1-2*s/T
    have hc : 0 ≤ c := sub_nonneg.mpr ((div_le_one hT).mpr hTs)
    apply (hU₂.const_mul c).mono' hA.aestronglyMeasurable
    apply ae_of_all
    intro w
    rw [Real.norm_of_nonneg (hI₀ w)]
    have hew : Measurable (e w) := he.comp (measurable_const.prodMk measurable_id)
    obtain ⟨hEI,hC⟩ := raw_fixed_temperature_square_le_envelope P hew (hU w)
    have h := raw_fixed_temperature_risk_le_square P hew hEI hT hc
    exact h.trans (mul_le_mul_of_nonneg_left hC hc)
  let F (w : W) (S : Fin n → X × ℝ) := Real.exp (((n:ℝ)*A w-∑ i,rawCenteredLoss (e w) (S i))/T)
  let J (S : Fin n → X × ℝ) := ∫ w,F w S ∂μ
  obtain ⟨hF,hJI,hJ⟩ := raw_fixed_temperature_prior_exponential μ P κ hκ hT hTs he n
  obtain ⟨hLI,hL⟩ := iid_average_loss_expectation (P ⊗ₘ κ) hV hn
  let R (S : Fin n → X × ℝ) := ∫ w,A w ∂π S
  have hR₀ (S : Fin n → X × ℝ) : 0 ≤ R S := integral_nonneg hI₀
  have hR : Measurable R := measurable_gibbs_integral μ (measurable_rawSampleLoss he n)
    (fun z => Finset.sum_nonneg fun _ _ => sq_nonneg _) (hA.comp measurable_fst) hT
  have hPoint : ∀ᵐ S ∂I, R S ≤ averageLoss L S+t*((klDiv ρ μ).toReal+J S-1) := by
    filter_upwards [hF] with S hFS
    have h := raw_fixed_temperature_pointwise_generalized_bound μ ρ hn hT he hU hU₂ hE hKL hAI S hFS
    have hJ₀ : 0 < J S := integral_exp_pos (by exact hFS)
    have hLJ := Real.log_le_sub_one_of_pos hJ₀
    change R S ≤ averageLoss L S+t*((klDiv ρ μ).toReal+Real.log (J S)) at h
    have hJ' := mul_le_mul_of_nonneg_left hLJ ht.le
    linarith only [h,hJ']
  have hUpperI : Integrable (fun S => averageLoss L S+t*((klDiv ρ μ).toReal+J S-1)) I :=
    hLI.add ((((integrable_const _).add hJI).sub (integrable_const _)).const_mul t)
  have hRI := hUpperI.mono' hR.aestronglyMeasurable
    (hPoint.mono fun S hS => by rw [Real.norm_of_nonneg (hR₀ S)]; exact hS)
  refine ⟨hRI,?_⟩
  have h := integral_mono_ae hRI hUpperI hPoint
  let k := (klDiv ρ μ).toReal
  have hJIt : Integrable J I := hJI
  have hLIt : Integrable (averageLoss (n := n) L) I := hLI
  have hPlus : Integrable (fun S => k+J S) I := (integrable_const _).add hJIt
  have hConst : Integrable (fun S => k+J S-1) I := hPlus.sub (integrable_const _)
  have hJval : (∫ S,k+J S-1 ∂I) = k+(∫ S,J S ∂I)-1 := by
    rw [integral_sub hPlus (integrable_const _),integral_add (integrable_const _) hJIt,
      integral_const,integral_const,probReal_univ,one_smul,one_smul]
  have hLval : (∫ S,averageLoss L S ∂I) = ∫ z,L z ∂(P ⊗ₘ κ) := hL
  change (∫ S,R S ∂I) ≤ ∫ S,averageLoss L S+t*(k+J S-1) ∂I at h
  rw [integral_add hLIt (hConst.const_mul t),integral_const_mul,hJval,hLval] at h
  have hJle : (∫ S,J S ∂I) ≤ 1 := hJ
  have hh := mul_le_mul_of_nonneg_left hJle ht.le
  exact h.trans (by linarith only [hh])

end
end NeuralGeneralization.Agnostic
