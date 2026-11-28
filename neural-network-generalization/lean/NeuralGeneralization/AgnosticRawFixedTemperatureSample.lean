import NeuralGeneralization.AgnosticRawFixedTemperatureMoments

/-! Independence transfers the two one-observation bounds to
the actual sample likelihood at fixed temperature. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators ProbabilityTheory

noncomputable section

variable {Ω X : Type*} [MeasurableSpace Ω] [MeasurableSpace X]

theorem raw_iid_exp_sum_bound (D : Measure Ω) [IsProbabilityMeasure D] (n : ℕ)
    {V : Ω → ℝ} {a : ℝ} (hV : Integrable (fun z => Real.exp (V z)) D)
    (hVa : (∫ z,Real.exp (V z) ∂D) ≤ a) :
    Integrable (fun S : Fin n → Ω => Real.exp (∑ i,V (S i))) (iid D n) ∧
      (∫ S : Fin n → Ω,Real.exp (∑ i,V (S i)) ∂iid D n) ≤ a^n := by
  simp_rw [Real.exp_sum]
  refine ⟨Integrable.fintype_prod (fun _ => hV),?_⟩
  rw [show iid D n = Measure.pi (fun _ : Fin n => D) from rfl,
    integral_fintype_prod_eq_prod (μ := fun _ : Fin n => D) (f := fun _ z => Real.exp (V z)),
    Finset.prod_const,Finset.card_univ,Fintype.card_fin]
  exact pow_le_pow_left₀ (integral_nonneg fun _ => (Real.exp_pos _).le) hVa _

theorem raw_fixed_temperature_iid_exponential (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ] {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s)
    (hT : 0 < T) (hTs : 2*s ≤ T) {e : X → ℝ} (he : Measurable e) (n : ℕ) :
    let c := 1-2*s/T
    let A := rawFixedTemperatureRisk P e T c
    let F (S : Fin n → X × ℝ) := Real.exp (((n:ℝ)*A-∑ i,rawCenteredLoss e (S i))/T)
    Integrable F (iid (P ⊗ₘ κ) n) ∧ (∫ S,F S ∂iid (P ⊗ₘ κ) n) ≤ 1 := by
  intro c A F
  let Z := ∫ x,Real.exp (-c*(e x)^2/T) ∂P
  have hc : 0 ≤ c := sub_nonneg.mpr ((div_le_one hT).mpr hTs)
  have hZ : 0 < Z := integral_exp_pos (raw_fixed_temperature_weight_integrable P he hT hc)
  obtain ⟨hI,hV⟩ := raw_fixed_temperature_one_observation P κ hκ hT hTs he
  obtain ⟨hSI,hS⟩ := raw_iid_exp_sum_bound (P ⊗ₘ κ) n hI hV
  let G (S : Fin n → X × ℝ) := Real.exp (∑ i,-rawCenteredLoss e (S i)/T)
  have hF : F = fun S => Z⁻¹^n*G S := by
    funext S
    unfold F G
    have h₁ : ((n:ℝ)*A-∑ i,rawCenteredLoss e (S i))/T =
        (n:ℝ)*(A/T)+∑ i,-rawCenteredLoss e (S i)/T := by
      rw [← Finset.sum_div,Finset.sum_neg_distrib,neg_div,sub_div,mul_div_assoc,sub_eq_add_neg]
    have h₂ : A/T = -Real.log Z := by
      change -T*Real.log Z/T = _
      field_simp
    rw [h₁,h₂,Real.exp_add,Real.exp_nat_mul,Real.exp_neg,Real.exp_log hZ]
  rw [hF,integral_const_mul]
  refine ⟨hSI.const_mul _,?_⟩
  have h := mul_le_mul_of_nonneg_left hS (show 0 ≤ Z⁻¹^n by positivity)
  exact h.trans_eq (by rw [← mul_pow,inv_mul_cancel₀ hZ.ne',one_pow])

theorem raw_fixed_temperature_iid_denominator (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ] {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s)
    (hs : 0 ≤ s) (hT : 0 < T) (hTs : 8*s ≤ T)
    {e b v : X → ℝ} (he : Measurable e) (hb : Measurable b) (hv : Measurable v)
    (hv₀ : ∀ᵐ x ∂P, (b x)^2 ≤ v x) (hv₁ : ∀ᵐ x ∂P, v x ≤ T) (n : ℕ) :
    let F (S : Fin n → X × ℝ) :=
      Real.exp ((∑ i : Fin n,(rawFixedComparisonLoss b v (S i)-rawCenteredLoss e (S i)))/T)
    Integrable F (iid (P ⊗ₘ κ) n) ∧ (∫ S,F S ∂iid (P ⊗ₘ κ) n) ≤
      Real.exp ((n:ℝ)*((Real.exp (3/2)-1)*(∫ x,v x ∂P)/T)) := by
  intro F
  obtain ⟨hI,hR⟩ := raw_fixed_temperature_denominator_moment P κ hκ hs hT hTs he hb hv hv₀ hv₁
  obtain ⟨hSI,hS⟩ := raw_iid_exp_sum_bound (P ⊗ₘ κ) n hI hR
  change Integrable (fun S : Fin n → X × ℝ =>
    Real.exp ((∑ i : Fin n,(rawFixedComparisonLoss b v (S i)-rawCenteredLoss e (S i)))/T)) _ ∧ _
  simp only [← Finset.sum_div] at hSI hS
  change Integrable F _ at hSI
  change (∫ S,F S ∂iid (P ⊗ₘ κ) n) ≤ _ at hS
  rw [← Real.exp_nat_mul] at hS
  exact ⟨hSI,hS⟩

end
end NeuralGeneralization.Agnostic
