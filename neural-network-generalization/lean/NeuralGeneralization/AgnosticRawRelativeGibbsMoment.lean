import NeuralGeneralization.AgnosticRawFixedTemperatureSample

/-! A self-bounding signed likelihood moment for a relative loss,
allowing a deterministic approximation slack in its first two moments. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6000000

variable {Ω : Type*} [MeasurableSpace Ω]

theorem raw_exp_le_one_add_square {x : ℝ} (hx : |x| ≤ 1) :
    Real.exp x ≤ 1+x+x^2 := by
  have h := (abs_le.mp (Real.exp_bound (n := 2) hx (by decide))).2
  norm_num [Finset.sum_range_succ,sq_abs] at h
  nlinarith only [h,sq_nonneg x]

theorem raw_signed_relative_exponential (D : Measure Ω) [IsProbabilityMeasure D]
    {L : Ω → ℝ} (hL : Measurable L) {T s A V β τ : ℝ}
    (hT : 0 < T) (hs : |s| = 1) (hA : 0 ≤ A) (_hV : 0 ≤ V)
    (hτ : 0 ≤ τ) (_hβ : 0 ≤ β) (hβ₁ : β ≤ 1) (hVT : V ≤ β*T)
    (hMag : ∀ z,|L z| ≤ T) (hMean : |(∫ z,L z ∂D)-A| ≤ τ)
    (hSecond : (∫ z,(L z)^2 ∂D) ≤ V*(A+τ)) :
    Integrable (fun z => Real.exp (s*L z/T)) D ∧
      (∫ z,Real.exp (s*L z/T) ∂D) ≤ Real.exp (((s+β)*A+2*τ)/T) := by
  let f z := s*L z/T
  have hF : Measurable f := (hL.const_mul s).div_const T
  have hB (z : Ω) : |f z| ≤ 1 := by
    unfold f
    rw [abs_div,abs_mul,hs,one_mul,abs_of_pos hT,div_le_one hT]
    exact hMag z
  have hI : Integrable f D := (integrable_const 1).mono' hF.aestronglyMeasurable
    (ae_of_all _ fun z => by rw [Real.norm_eq_abs]; exact hB z)
  have h₂ : Integrable (fun z => (f z)^2) D := (integrable_const 1).mono'
    (hF.pow_const 2).aestronglyMeasurable (ae_of_all _ fun z => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hB z) 2)
  have hE : Integrable (fun z => Real.exp (f z)) D := (integrable_const (Real.exp 1)).mono'
    (Real.measurable_exp.comp hF).aestronglyMeasurable (ae_of_all _ fun z => by
      rw [Real.norm_of_nonneg (Real.exp_nonneg _),Real.exp_le_exp]
      exact (le_abs_self _).trans (hB z))
  have hS : Integrable (fun z => 1+f z) D := (integrable_const 1).add hI
  have h := integral_mono hE (hS.add h₂) (fun z => raw_exp_le_one_add_square (hB z))
  change (∫ z,Real.exp (f z) ∂D) ≤ ∫ z,1+f z+(f z)^2 ∂D at h
  rw [integral_add hS h₂,integral_add (integrable_const 1) hI,integral_const,probReal_univ,one_smul] at h
  have hf : (∫ z,f z ∂D) ≤ (s*A+τ)/T := by
    unfold f
    rw [integral_div,integral_const_mul]
    apply div_le_div_of_nonneg_right _ hT.le
    have h := (le_abs_self (s*((∫ z,L z ∂D)-A))).trans (by rwa [abs_mul,hs,one_mul] : _ ≤ τ)
    linarith only [h]
  have hs₂ : s^2 = 1 := by rw [← sq_abs s,hs,one_pow]
  have hQ : (∫ z,(f z)^2 ∂D) ≤ β*(A+τ)/T := by
    have h := div_le_div_of_nonneg_right (hSecond.trans
      (mul_le_mul_of_nonneg_right hVT (add_nonneg hA hτ))) (sq_nonneg T)
    calc
      _ = (∫ z,(L z)^2 ∂D)/T^2 := by
        have he (z : Ω) : (f z)^2 = (L z)^2/T^2 := by unfold f; rw [div_pow,mul_pow,hs₂,one_mul]
        simp_rw [he,integral_div]
      _ ≤ _ := h.trans_eq (by field_simp)
  have hTotal : (∫ z,f z ∂D)+(∫ z,(f z)^2 ∂D) ≤ ((s+β)*A+2*τ)/T := by
    apply (add_le_add hf hQ).trans
    rw [← add_div]
    apply div_le_div_of_nonneg_right _ hT.le
    nlinarith only [mul_le_mul_of_nonneg_right hβ₁ hτ]
  refine ⟨hE,h.trans ?_⟩
  have h' := Real.add_one_le_exp (((s+β)*A+2*τ)/T)
  linarith only [hTotal,h']

theorem raw_signed_relative_iid_exponential (D : Measure Ω) [IsProbabilityMeasure D]
    {L : Ω → ℝ} (hL : Measurable L) {T s A V β τ : ℝ}
    (hT : 0 < T) (hs : |s| = 1) (hA : 0 ≤ A) (hV : 0 ≤ V)
    (hτ : 0 ≤ τ) (hβ : 0 ≤ β) (hβ₁ : β ≤ 1) (hVT : V ≤ β*T)
    (hMag : ∀ z,|L z| ≤ T) (hMean : |(∫ z,L z ∂D)-A| ≤ τ)
    (hSecond : (∫ z,(L z)^2 ∂D) ≤ V*(A+τ)) (n : ℕ) :
    let F (S : Fin n → Ω) := Real.exp ((s*(∑ i,L (S i))-(n:ℝ)*((s+β)*A+2*τ))/T)
    Integrable F (iid D n) ∧ (∫ S,F S ∂iid D n) ≤ 1 := by
  intro F
  let a := ((s+β)*A+2*τ)/T
  let G (S : Fin n → Ω) := Real.exp (∑ i,s*L (S i)/T)
  obtain ⟨hI,h⟩ := raw_signed_relative_exponential D hL hT hs hA hV hτ hβ hβ₁ hVT hMag hMean hSecond
  obtain ⟨hGI,hG⟩ := raw_iid_exp_sum_bound D n hI h
  have hF : F = fun S => Real.exp (-(n:ℝ)*a)*G S := by
    funext S
    unfold F G a
    rw [← Real.exp_add,← Finset.sum_div,← Finset.mul_sum]
    congr 1
    ring
  rw [hF]
  refine ⟨(show Integrable G (iid D n) from hGI).const_mul _,?_⟩
  rw [integral_const_mul]
  apply (mul_le_mul_of_nonneg_left hG (Real.exp_nonneg _)).trans_eq
  change Real.exp (-(n:ℝ)*a)*(Real.exp a)^n = 1
  rw [← Real.exp_nat_mul,← Real.exp_add,← Real.exp_zero]
  congr 1
  ring

end
end NeuralGeneralization.Agnostic
