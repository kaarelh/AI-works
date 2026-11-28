import NeuralGeneralization.AgnosticRawMatchedSieve
import NeuralGeneralization.AgnosticRawCompilerResourceGrowth

/-! The dictionary bound has the polynomial form stated in the
matched-variance corollary. Its constants are independent of dimensions. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6200000

theorem raw_matched_kbar_ge {σ₂ B K η : ℝ} (hσ : 0 < σ₂) (hη : 0 ≤ η) :
    K ≤ rawMatchedKBar σ₂ B K η := by
  unfold rawMatchedKBar
  apply le_add_of_nonneg_right
  have h := sub_nonneg.mpr (Real.one_le_exp (show 0 ≤ 1+2*σ₂ by positivity [hσ.le]))
  positivity [hσ.le]

theorem raw_matched_sieve_depth_ge {A k η : ℝ} (hA : 0 < A) (hk : 1 ≤ k) (hη : 0 ≤ η) (n : ℕ) :
    k ≤ rawMatchedSieveDepth A k η n := by
  have h₁ := Real.log_nonneg (show 1 ≤ 16*(A+1) by linarith only [hA])
  have h₂ := Real.log_nonneg (show 1 ≤ (n:ℝ)+1 by linarith only [Nat.cast_nonneg (α := ℝ) n])
  unfold rawMatchedSieveDepth
  linarith only [h₁,h₂,hk,hη]

theorem raw_matched_student_bound_le_polynomial {A C σ₂ : ℝ} (hA : 0 < A) (hC : 0 ≤ C)
    (hσ : 0 < σ₂) :
    ∃ D > (0:ℝ), ∀ {d H n : ℕ}, 0 < n → ∀ {B K η : ℝ}, 1+B^2 ≤ K → 0 ≤ η →
      let k := rawMatchedKBar σ₂ B K η
      let q := rawMatchedSieveDepth A k η n
      let L := rawStudentBudget d H q (rawMatchedPrecision n σ₂)
      let H' := (H:ℝ)+1
      rawMatchedStudentBound A C d H n σ₂ B K η ≤
        D*(1+q)*(k+(d:ℝ)*H'*L^2+(H')^2*L^3+η+2*Real.log n+1)/n := by
  let R := 1+2*A*(1+Real.log 2)/Real.log 2
  let V := 16*σ₂+2*R+2
  have hR : 0 ≤ R := by unfold R; positivity [Real.log_pos (by norm_num : (1:ℝ) < 2)]
  have hV : 0 ≤ V := by unfold V; positivity [hσ.le]
  let D := 4+4*V*(2+C)+(1+V)
  refine ⟨D,by unfold D; positivity,?_⟩
  intro d H n hn B K η hK hη k q L H'
  let ε := rawMatchedPrecision n σ₂
  let u := rawStudentSieveRadius A q+B
  let x := (d:ℝ)*H'*L^2+(H')^2*L^3
  let v := k+(d:ℝ)*H'*L^2+(H')^2*L^3+η+2*Real.log n+1
  have hvEq : v = k+x+η+2*Real.log n+1 := by unfold v x; ring
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hk := hK.trans (raw_matched_kbar_ge (B := B) hσ hη)
  have hk₁ : 1 ≤ k := (le_add_of_nonneg_right (sq_nonneg B)).trans hk
  have hkq : k ≤ q := raw_matched_sieve_depth_ge hA hk₁ hη n
  have hq := hk₁.trans hkq
  have hq₀ := zero_le_one.trans hq
  obtain ⟨he,he₁,_⟩ := raw_matched_precision_bounds hn hσ
  have hL : 1 ≤ L := (raw_student_budget_bounds hq he he₁).1
  have hx : 0 ≤ x := by unfold x H'; positivity [zero_le_one.trans hL]
  have hl := Real.log_nonneg hn₁
  have hv : 1 ≤ v := by rw [hvEq]; linarith only [hk₁,hx,hη,hl]
  have hv₀ := zero_le_one.trans hv
  have hU : u^2 ≤ (2*R+2)*q := by
    have hM := (raw_student_sieve_radius_bounds hA hq).2.1
    change (rawStudentSieveRadius A q)^2 ≤ R*q at hM
    unfold u
    nlinarith only [hM,hk,hkq,sq_nonneg (rawStudentSieveRadius A q-B)]
  have hVU : 16*σ₂+u^2 ≤ V*(1+q) := by
    unfold V
    nlinarith only [hU,hq₀,hR,hσ,mul_nonneg hσ.le hq₀]
  have hU₁ : 1+u^2 ≤ (1+V)*(1+q) := by linarith only [hVU,hσ,hq₀]
  have hEntropy : k+rawStudentSieveEntropy C d H q ε+η+2*Real.log n+1 ≤ (2+C)*v := by
    have h₂ := Real.log_le_sub_one_of_pos (show (0:ℝ) < 2 by norm_num)
    rw [hvEq]
    unfold rawStudentSieveEntropy
    change k+(Real.log 2+C*x)+η+2*Real.log n+1 ≤ _
    nlinarith only [h₂,hk₁,hx,hη,hl,hC,mul_nonneg hC (zero_le_one.trans hk₁),
      mul_nonneg hC hη,mul_nonneg hC hl]
  have hCut : 4*ε^2 ≤ 4*(1+q)*v/n := by
    have hεn : ε ≤ (n:ℝ)⁻¹ := (min_le_left _ _).trans (inv_anti₀ hn₀
      (by simpa only [pow_one] using pow_le_pow_right₀ hn₁ (by decide : 1 ≤ 2)))
    have h := mul_le_mul he₁ hεn he.le (by norm_num : (0:ℝ) ≤ 1)
    have h₁ : (1:ℝ) ≤ (1+q)*v := one_le_mul_of_one_le_of_one_le (by linarith only [hq₀]) hv
    have h₂ := mul_le_mul_of_nonneg_left h₁ (show 0 ≤ 4/(n:ℝ) by positivity)
    rw [mul_one] at h₂
    calc
      _ ≤ 4/(n:ℝ) := by
        have hh := mul_le_mul_of_nonneg_left h (by norm_num : (0:ℝ) ≤ 4)
        simpa only [pow_two,one_mul,div_eq_mul_inv] using hh
      _ ≤ _ := h₂.trans_eq (by ring)
  have hTerm : 4*(16*σ₂+u^2)/n*(k+rawStudentSieveEntropy C d H q ε+η+2*Real.log n+1) ≤
      4*V*(2+C)*(1+q)*v/n := by
    have hEnt₀ : 0 ≤ k+rawStudentSieveEntropy C d H q ε+η+2*Real.log n+1 := by
      unfold rawStudentSieveEntropy
      change 0 ≤ k+(Real.log 2+C*x)+η+2*Real.log n+1
      positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2),zero_le_one.trans hk₁]
    have h := mul_le_mul (div_le_div_of_nonneg_right
      (mul_le_mul_of_nonneg_left hVU (by norm_num : (0:ℝ) ≤ 4)) hn₀.le)
      hEntropy hEnt₀ (by positivity)
    exact h.trans_eq (by ring)
  have hTail : (1+u^2)/(n:ℝ)^2 ≤ (1+V)*(1+q)*v/n := by
    have hn₂ : (n:ℝ) ≤ (n:ℝ)^2 := by simpa only [pow_one] using pow_le_pow_right₀ hn₁ (by decide : 1 ≤ 2)
    apply (div_le_div_of_nonneg_left (by positivity) hn₀ hn₂).trans
    apply div_le_div_of_nonneg_right _ hn₀.le
    exact hU₁.trans (le_mul_of_one_le_right (by positivity) hv)
  unfold rawMatchedStudentBound
  change 4*ε^2+4*(16*σ₂+u^2)/n*(k+rawStudentSieveEntropy C d H q ε+η+2*Real.log n+1)
    +(1+u^2)/(n:ℝ)^2 ≤ D*(1+q)*v/n
  apply (add_le_add (add_le_add hCut hTerm) hTail).trans_eq
  unfold D
  ring

end
end NeuralGeneralization.Agnostic
