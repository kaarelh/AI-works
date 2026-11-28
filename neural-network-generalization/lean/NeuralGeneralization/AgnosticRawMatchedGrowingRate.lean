import NeuralGeneralization.AgnosticRawMatchedRate

/-! The matched-variance polynomial gives a root-n rate up to powers of
the sample logarithm at the paper's growing width and depth. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 11000000

def rawMatchedGrowingRate (n : ℕ) : ℝ := (rawSampleLog n)^264/Real.sqrt n

theorem raw_matched_precision_log_bound {σ₂ : ℝ} (hσ : 0 < σ₂) (d : ℕ) :
    ∃ C ≥ (0:ℝ), ∀ {n : ℕ}, 0 < n →
      Real.log (((d:ℝ)+1)/rawMatchedPrecision n σ₂) ≤ C+2*Real.log n := by
  let b := min 1 (Real.sqrt σ₂/4)
  have hb : 0 < b := lt_min (by norm_num) (by positivity)
  have hb₁ : b ≤ 1 := min_le_left _ _
  have hd : (1:ℝ) ≤ (d:ℝ)+1 := le_add_of_nonneg_left (Nat.cast_nonneg _)
  let C := Real.log (((d:ℝ)+1)/b)
  have hC : 0 ≤ C := Real.log_nonneg ((one_le_div₀ hb).mpr (hb₁.trans hd))
  refine ⟨C,hC,?_⟩
  intro n hn
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hSqrt : Real.sqrt n ≤ (n:ℝ)^2 := by
    apply (sq_le_sq₀ (Real.sqrt_nonneg _) (sq_nonneg _)).mp
    rw [Real.sq_sqrt hn₀.le,← pow_mul]
    simpa only [pow_one] using pow_le_pow_right₀ hn₁ (by decide : 1 ≤ 2*2)
  have hbε : b/(n:ℝ)^2 ≤ rawMatchedPrecision n σ₂ := by
    unfold rawMatchedPrecision
    apply le_min
    · rw [← one_div]
      exact div_le_div_of_nonneg_right hb₁ (sq_nonneg _)
    · have h₁ := div_le_div_of_nonneg_right (min_le_right 1 (Real.sqrt σ₂/4)) (sq_nonneg (n:ℝ))
      have h₂ := div_le_div_of_nonneg_left (show 0 ≤ Real.sqrt σ₂/4 by positivity)
        (Real.sqrt_pos.mpr hn₀) hSqrt
      exact (h₁.trans h₂).trans_eq (by rw [div_div])
  have hε := (raw_matched_precision_bounds hn hσ).1
  have h := div_le_div_of_nonneg_left (zero_le_one.trans hd) (div_pos hb (sq_pos_of_pos hn₀)) hbε
  apply (Real.log_le_log (div_pos (zero_lt_one.trans_le hd) hε) h).trans_eq
  rw [div_div_eq_mul_div,show ((d:ℝ)+1)*(n:ℝ)^2/b = (((d:ℝ)+1)/b)*(n:ℝ)^2 by ring,
    Real.log_mul (by positivity) (by positivity),Real.log_pow]
  norm_num [C]

theorem raw_matched_student_growing_rate (d : ℕ) {A C σ₂ B K₀ E : ℝ} (hA : 0 < A)
    (hC : 0 ≤ C) (hσ : 0 < σ₂) (hK₀ : 0 ≤ K₀) (hE : 0 ≤ E) :
    ∃ D > (0:ℝ), ∀ {n H : ℕ}, 0 < n → ((H:ℝ)+1) ≤ (n:ℝ)^(1/12:ℝ) →
    ∀ {K η : ℝ}, 1+B^2 ≤ K → K ≤ K₀*(rawSampleLog n)^66*(n:ℝ)^(1/12:ℝ) →
      0 ≤ η → η ≤ E*rawSampleLog n →
      rawMatchedStudentBound A C d H n σ₂ B K η ≤ D*rawMatchedGrowingRate n := by
  obtain ⟨P,hP,hPoly⟩ := raw_matched_student_bound_le_polynomial hA hC hσ
  obtain ⟨F,hF,hPrecision⟩ := raw_matched_precision_log_bound hσ d
  let γ := Real.exp (1+2*σ₂)-1
  have hγ : 0 ≤ γ := sub_nonneg.mpr (Real.one_le_exp (by positivity [hσ.le]))
  let cK := K₀+(γ+(1+(7*B)^2)*E)/(2*σ₂)
  let a := Real.log (16*(A+1))
  have ha : 0 ≤ a := Real.log_nonneg (by linarith only [hA])
  let cQ := 4*(2*cK+E+a)+12
  let cL := cQ+F+4
  let cR := cK+(d:ℝ)*cL^2+cL^3+E+3
  let D := P*(1+cQ)*cR
  have hcK : 0 ≤ cK := by unfold cK; positivity [hσ.le]
  have hcQ : 0 ≤ cQ := by unfold cQ; positivity
  have hcL : 0 ≤ cL := by unfold cL; positivity
  have hcR : 0 < cR := by unfold cR; positivity
  refine ⟨D,by unfold D; positivity,?_⟩
  intro n H hn hH K η hK hK' hη hη'
  let ℓ := rawSampleLog n
  let t := (n:ℝ)^(1/12:ℝ)
  let W := ℓ^66*t
  let k := rawMatchedKBar σ₂ B K η
  let q := rawMatchedSieveDepth A k η n
  let L := rawStudentBudget d H q (rawMatchedPrecision n σ₂)
  let H' := (H:ℝ)+1
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hℓ : 1 ≤ ℓ := raw_sample_log_ge_one n
  have ht : 1 ≤ t := Real.one_le_rpow hn₁ (by norm_num)
  have ht₀ := zero_le_one.trans ht
  have hℓ₆₆ : ℓ ≤ ℓ^66 := by
    simpa only [pow_one] using pow_le_pow_right₀ hℓ (by decide : 1 ≤ 66)
  have hℓW : ℓ ≤ W := hℓ₆₆.trans (le_mul_of_one_le_right (by positivity : 0 ≤ ℓ^66) ht)
  have hW := hℓ.trans hℓW
  have hW₀ := zero_le_one.trans hW
  have htW : t ≤ W := le_mul_of_one_le_left ht₀ (one_le_pow₀ hℓ)
  have hK₁ : 1 ≤ K := (le_add_of_nonneg_right (sq_nonneg B)).trans hK
  have hk₁ : 1 ≤ k := hK₁.trans (raw_matched_kbar_ge (B := B) hσ hη)
  have hq₁ := hk₁.trans (raw_matched_sieve_depth_ge hA hk₁ hη n)
  have hηW := hη'.trans (mul_le_mul_of_nonneg_left hℓW hE)
  have hlog (j : ℝ) (h₁ : 0 < j) (h₂ : j ≤ (n:ℝ)+2) : Real.log j ≤ W :=
    (Real.log_le_log h₁ h₂).trans ((by unfold ℓ rawSampleLog; linarith : Real.log ((n:ℝ)+2) ≤ ℓ).trans hℓW)
  have hKBound : k ≤ cK*W := by
    have hγW := le_mul_of_one_le_right hγ hW
    have hKW : K ≤ K₀*W := by simpa only [W,ℓ,t,mul_assoc] using hK'
    have hR := add_le_add hKW (div_le_div_of_nonneg_right
      (add_le_add hγW (mul_le_mul_of_nonneg_left hηW (show 0 ≤ 1+(7*B)^2 by positivity)))
      (show 0 ≤ 2*σ₂ by positivity [hσ.le]))
    change k ≤ _ at hR
    exact hR.trans_eq (by unfold cK; ring)
  have hQ : q ≤ cQ*W := by
    have hLog := hlog ((n:ℝ)+1) (by positivity) (by linarith)
    unfold q rawMatchedSieveDepth cQ
    have hA' := le_mul_of_one_le_right ha hW
    have h₁ := mul_le_mul_of_nonneg_left hKBound (by norm_num : (0:ℝ) ≤ 2)
    nlinarith only [h₁,hηW,hA',hLog,hW]
  have hL : L ≤ cL*W := by
    unfold L rawStudentBudget cL
    have hH' := (hH : H' ≤ t).trans htW
    have hF' := le_mul_of_one_le_right hF hW
    have h := hPrecision hn
    have hLog := hlog (n:ℝ) hn₀ (by linarith)
    nlinarith only [hQ,hH',hF',h,hLog,hW]
  obtain ⟨hε,hε₁,_⟩ := raw_matched_precision_bounds hn hσ
  have hL₀ : 0 ≤ L := zero_le_one.trans (raw_student_budget_bounds hq₁ hε hε₁).1
  have hH₀ : 0 ≤ H' := by unfold H'; positivity
  let Z := t^2*W^3
  have hW₃ : W ≤ W^3 := by simpa only [pow_one] using pow_le_pow_right₀ hW (by decide : 1 ≤ 3)
  have hZ : W ≤ Z := hW₃.trans (le_mul_of_one_le_left (by positivity) (one_le_pow₀ ht))
  have hLinear : k+η+2*Real.log n+1 ≤ (cK+E+3)*Z := by
    have h := hlog (n:ℝ) hn₀ (by linarith)
    have h' := (show k+η+2*Real.log n+1 ≤ (cK+E+3)*W by
      nlinarith only [hKBound,hηW,h,hW])
    exact h'.trans (mul_le_mul_of_nonneg_left hZ (by positivity))
  have hD₂ : (d:ℝ)*H'*L^2 ≤ (d:ℝ)*cL^2*Z := by
    have h := mul_le_mul (hH : H' ≤ t) (pow_le_pow_left₀ hL₀ hL 2)
      (sq_nonneg L) ht₀
    have h₂ : t*W^2 ≤ Z := by
      have hT : t ≤ t^2 := by simpa only [pow_one] using pow_le_pow_right₀ ht (by decide : 1 ≤ 2)
      exact mul_le_mul hT (pow_le_pow_right₀ hW (by decide : 2 ≤ 3)) (sq_nonneg W) (sq_nonneg t)
    calc
      _ ≤ (d:ℝ)*(t*(cL*W)^2) := by rw [mul_assoc]; exact mul_le_mul_of_nonneg_left h (Nat.cast_nonneg _)
      _ = (d:ℝ)*cL^2*(t*W^2) := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_left h₂ (by positivity)
  have hD₃ : H'^2*L^3 ≤ cL^3*Z := by
    have h := mul_le_mul (pow_le_pow_left₀ hH₀ (hH : H' ≤ t) 2)
      (pow_le_pow_left₀ hL₀ hL 3) (pow_nonneg hL₀ _) (sq_nonneg t)
    unfold Z
    exact h.trans_eq (by ring)
  have hTotal : k+(d:ℝ)*H'*L^2+H'^2*L^3+η+2*Real.log n+1 ≤ cR*Z := by
    unfold cR
    nlinarith only [hLinear,hD₂,hD₃]
  have hQ' : 1+q ≤ (1+cQ)*W := by nlinarith only [hQ,hW]
  apply (hPoly hn hK hη).trans
  change P*(1+q)*(k+(d:ℝ)*H'*L^2+H'^2*L^3+η+2*Real.log n+1)/n ≤ _
  have hSum : 0 ≤ k+(d:ℝ)*H'*L^2+H'^2*L^3+η+2*Real.log n+1 := by
    positivity [zero_le_one.trans hk₁,Real.log_nonneg hn₁]
  apply (div_le_div_of_nonneg_right (mul_le_mul
    (mul_le_mul_of_nonneg_left hQ' hP.le) hTotal hSum (by positivity)) hn₀.le).trans_eq
  have hT : t^6 = Real.sqrt n := by
    unfold t
    rw [← Real.rpow_ofNat,← Real.rpow_mul hn₀.le,Real.sqrt_eq_rpow]
    norm_num
  have hN : Real.sqrt n/(n:ℝ) = 1/Real.sqrt n := by
    apply (div_eq_div_iff hn₀.ne' (Real.sqrt_pos.mpr hn₀).ne').mpr
    rw [one_mul,← sq,Real.sq_sqrt hn₀.le]
  unfold D rawMatchedGrowingRate Z W ℓ
  have hEq : t^2*(rawSampleLog n^66*t)^3*(rawSampleLog n^66*t) = (rawSampleLog n)^264*t^6 := by ring
  rw [← mul_div_assoc]
  calc
    _ = P*(1+cQ)*cR*((rawSampleLog n)^264*t^6)/(n:ℝ) := by rw [← hEq]; ring
    _ = P*(1+cQ)*cR*(rawSampleLog n)^264*(Real.sqrt n/(n:ℝ)) := by rw [hT]; ring
    _ = _ := by rw [hN]; ring

end
end NeuralGeneralization.Agnostic
