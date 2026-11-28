import NeuralGeneralization.AgnosticRawFixedTemperatureSample

/-! The bounded population discrepancy of the comparison law
controls the right tail of its empirical centered loss. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators ProbabilityTheory

noncomputable section

variable {X : Type*} [MeasurableSpace X]

theorem raw_fixed_temperature_comparison_moment (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ] {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s)
    (hs : 0 ≤ s) (hT : 0 < T) (hTs : 8*s ≤ T)
    {b v : X → ℝ} (hb : Measurable b) (hv : Measurable v)
    (hv₀ : ∀ᵐ x ∂P, (b x)^2 ≤ v x) (hv₁ : ∀ᵐ x ∂P, v x ≤ T) :
    let F (z : X × ℝ) := Real.exp (rawFixedComparisonLoss b v z/T)
    Integrable F (P ⊗ₘ κ) ∧ (∫ z,F z ∂(P ⊗ₘ κ)) ≤
      Real.exp ((Real.exp (5/4)-1)*(∫ x,v x ∂P)/T) := by
  intro F
  let u x := v x/T
  let t x := -2*b x/T
  have hu : Measurable u := hv.div_const _
  have ht : Measurable t := (hb.const_mul (-2)).div_const _
  obtain ⟨hI,hA⟩ := raw_exp_integral_bounded_slope P (B := 5/4) (by norm_num) hu
    (hv₀.mono fun _ hx => div_nonneg ((sq_nonneg _).trans hx) hT.le)
    (hv₁.mono fun _ hx => (div_le_one hT).mpr hx)
  have hE : ∀ᵐ x ∂P, u x+s*(t x)^2/2 ≤ (5/4)*u x := hv₀.mono fun x hx => by
    have hT₂ : (0:ℝ) < T^2 := pow_pos hT _
    apply le_of_mul_le_mul_right _ hT₂
    have hEq : (u x+s*(t x)^2/2)*T^2 = v x*T+2*s*(b x)^2 := by unfold u t; field_simp
    have hEq' : (5/4*u x)*T^2 = (5/4)*v x*T := by unfold u; field_simp
    rw [hEq,hEq']
    have hP := mul_le_mul_of_nonneg_left hx (show 0 ≤ 2*s by positivity)
    have h' := mul_le_mul_of_nonneg_right (show 2*s ≤ T/4 by linarith only [hTs]) ((sq_nonneg _).trans hx)
    nlinarith only [hP,h']
  have h := raw_conditional_exp_bound P κ hκ hu ht hI hE
  have he : (fun z : X × ℝ => Real.exp (u z.1+t z.1*z.2)) = F := by
    funext z
    unfold F
    congr 1
    unfold u t rawFixedComparisonLoss
    ring
  rw [he] at h
  refine ⟨h.1,h.2.trans (hA.trans_eq ?_)⟩
  congr 1
  unfold u
  rw [integral_div]
  ring

theorem raw_fixed_temperature_comparison_iid_moment (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ] {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s)
    (hs : 0 ≤ s) (hT : 0 < T) (hTs : 8*s ≤ T)
    {b v : X → ℝ} (hb : Measurable b) (hv : Measurable v)
    (hv₀ : ∀ᵐ x ∂P, (b x)^2 ≤ v x) (hv₁ : ∀ᵐ x ∂P, v x ≤ T) (n : ℕ) :
    let F (S : Fin n → X × ℝ) := Real.exp ((∑ i,rawFixedComparisonLoss b v (S i))/T)
    Integrable F (iid (P ⊗ₘ κ) n) ∧ (∫ S,F S ∂iid (P ⊗ₘ κ) n) ≤
      Real.exp ((n:ℝ)*((Real.exp (5/4)-1)*(∫ x,v x ∂P)/T)) := by
  intro F
  obtain ⟨hI,hR⟩ := raw_fixed_temperature_comparison_moment P κ hκ hs hT hTs hb hv hv₀ hv₁
  obtain ⟨hSI,hS⟩ := raw_iid_exp_sum_bound (P ⊗ₘ κ) n hI hR
  simp only [← Finset.sum_div] at hSI hS
  change Integrable F _ at hSI
  change (∫ S,F S ∂iid (P ⊗ₘ κ) n) ≤ _ at hS
  rw [← Real.exp_nat_mul] at hS
  exact ⟨hSI,hS⟩

end
end NeuralGeneralization.Agnostic
