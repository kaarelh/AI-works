import NeuralGeneralization.AgnosticRawFixedTemperatureEntropy

/-! Population and empirical comparison losses for the fixed-temperature
argument, in coordinates where the observed noise is centered. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ProbabilityTheory

noncomputable section

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_fixed_temperature_risk_le_square (P : Measure X) [IsProbabilityMeasure P]
    {e : X → ℝ} (he : Measurable e) (hI : Integrable (fun x => (e x)^2) P)
    {T c : ℝ} (hT : 0 < T) (hc : 0 ≤ c) :
    rawFixedTemperatureRisk P e T c ≤ c*∫ x,(e x)^2 ∂P := by
  have hExp := raw_fixed_temperature_weight_integrable P he hT hc
  have h := convexOn_exp.map_integral_le Real.continuous_exp.continuousOn isClosed_univ
    (ae_of_all P fun x => mem_univ (-c*(e x)^2/T)) ((hI.const_mul (-c)).div_const T) hExp
  have hLog := Real.log_le_log (Real.exp_pos _) h
  rw [Real.log_exp,integral_div,integral_const_mul] at hLog
  unfold rawFixedTemperatureRisk
  have h := (div_le_iff₀ hT).mp hLog
  linarith only [h]

omit [MeasurableSpace X] in
theorem raw_empirical_centered_identity {n : ℕ} (e : X → ℝ) (S : Fin n → X × ℝ) :
    empiricalRisk S e = averageLoss (rawCenteredLoss e) S+empiricalRisk S (fun _ => 0) := by
  have he (z : X × ℝ) : (e z.1-z.2)^2 = rawCenteredLoss e z+z.2^2 := by unfold rawCenteredLoss; ring
  change averageLoss (fun z => (e z.1-z.2)^2) S = _
  simp_rw [he]
  rw [average_loss_add]
  congr 1
  simp only [averageLoss,empiricalRisk,zero_sub,neg_sq]

theorem raw_fixed_comparison_moments (ρ : Measure W) [IsProbabilityMeasure ρ]
    (e : W → X → ℝ) (he : Measurable (fun z : W × X => e z.1 z.2))
    {M : ℝ} (hE : ∀ᵐ w ∂ρ, ∀ x, |e w x| ≤ M) :
    let b (x : X) := ∫ w,e w x ∂ρ
    let v (x : X) := ∫ w,(e w x)^2 ∂ρ
    Measurable b ∧ Measurable v ∧
      (∀ x, Integrable (fun w => e w x) ρ ∧ Integrable (fun w => (e w x)^2) ρ ∧
        (b x)^2 ≤ v x ∧ v x ≤ M^2) := by
  intro b v
  have hm (x : X) : Measurable (fun w => e w x) := he.comp (measurable_id.prodMk measurable_const)
  have hm' : Measurable (fun z : X × W => e z.2 z.1) := he.comp measurable_swap
  refine ⟨hm'.stronglyMeasurable.integral_prod_right'.measurable,
    (hm'.pow_const 2).stronglyMeasurable.integral_prod_right'.measurable,?_⟩
  intro x
  have hI : Integrable (fun w => e w x) ρ := (integrable_const M).mono' (hm x).aestronglyMeasurable
    (hE.mono fun w hw => by rw [Real.norm_eq_abs]; exact hw x)
  have hSq : ∀ᵐ w ∂ρ, (e w x)^2 ≤ M^2 := hE.mono fun w hw => by
    rw [← sq_abs (e w x)]
    exact pow_le_pow_left₀ (abs_nonneg _) (hw x) _
  have hI₂ : Integrable (fun w => (e w x)^2) ρ := (integrable_const (M^2)).mono'
    ((hm x).pow_const 2).aestronglyMeasurable (hSq.mono fun w hw => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hw)
  refine ⟨hI,hI₂,sq_integral_le_integral_sq ρ (fun w => e w x) hI hI₂,?_⟩
  have h := integral_mono_ae hI₂ (integrable_const (M^2)) hSq
  simpa only [integral_const,probReal_univ,one_smul] using h

theorem raw_fixed_comparison_empirical (ρ : Measure W) [IsProbabilityMeasure ρ]
    (e : W → X → ℝ) (he : Measurable (fun z : W × X => e z.1 z.2))
    {M : ℝ} (hE : ∀ᵐ w ∂ρ, ∀ x, |e w x| ≤ M)
    {n : ℕ} (S : Fin n → X × ℝ) :
    let b (x : X) := ∫ w,e w x ∂ρ
    let v (x : X) := ∫ w,(e w x)^2 ∂ρ
    Integrable (fun w => empiricalRisk S (e w)) ρ ∧
      (∫ w,empiricalRisk S (e w) ∂ρ) =
        averageLoss (rawFixedComparisonLoss b v) S+empiricalRisk S (fun _ => 0) := by
  intro b v
  obtain ⟨_,_,hA⟩ := raw_fixed_comparison_moments ρ e he hE
  have hI (i : Fin n) : Integrable (fun w => ((e w (S i).1)-(S i).2)^2) ρ := by
    have h := hA (S i).1
    have hEq (w : W) : ((e w (S i).1)-(S i).2)^2 =
        (e w (S i).1)^2-(2*(S i).2)*e w (S i).1+(S i).2^2 := by ring
    simp_rw [hEq]
    exact (h.2.1.sub (h.1.const_mul _)).add (integrable_const _)
  refine ⟨(integrable_finsetSum _ (fun i _ => hI i)).div_const _,?_⟩
  have hEq (i : Fin n) : (∫ w,((e w (S i).1)-(S i).2)^2 ∂ρ) =
      rawFixedComparisonLoss b v (S i)+(S i).2^2 := by
    have h := hA (S i).1
    have heq (w : W) : ((e w (S i).1)-(S i).2)^2 =
        (e w (S i).1)^2-(2*(S i).2)*e w (S i).1+(S i).2^2 := by ring
    simp_rw [heq]
    have hD : Integrable (fun w => (e w (S i).1)^2-(2*(S i).2)*e w (S i).1) ρ :=
      h.2.1.sub (h.1.const_mul _)
    rw [integral_add hD (integrable_const _),integral_sub h.2.1 (h.1.const_mul _),integral_const_mul,
      integral_const,probReal_univ,one_smul]
    unfold rawFixedComparisonLoss b v
    ring
  unfold empiricalRisk averageLoss
  rw [integral_div,integral_finsetSum _ (fun i _ => hI i)]
  simp_rw [hEq,zero_sub,neg_sq]
  rw [Finset.sum_add_distrib,add_div]

end
end NeuralGeneralization.Agnostic
