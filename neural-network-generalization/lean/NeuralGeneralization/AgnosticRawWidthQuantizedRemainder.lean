import NeuralGeneralization.AgnosticRawWidthLabelRange

/-! The mean-square quantization error contributes the same inverse
square sample-size remainder as the Boolean compiler. -/

namespace NeuralGeneralization.Agnostic
noncomputable section
set_option maxHeartbeats 3300000

theorem rawWidthQuantizedError {K : ℝ} (hK : 0 < K) (n : ℕ) :
    Real.sqrt (8*(rawWidthLabelRange K n)^2*rawWidthAccuracy n) ≤
      3*(1+20*K)/((n:ℝ)+1)^2 := by
  let x := (n:ℝ)+2
  let M := rawWidthLabelRange K n
  have hM₁ : 1 ≤ M := rawWidthLabelRange_one_le K n
  have hM : 0 ≤ M := zero_le_one.trans hM₁
  have hx : 1 ≤ x := by unfold x; linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hx₀ : 0 < x := by linarith only [hx]
  have hx' : x ≤ x^2 := by simpa only [pow_one] using pow_le_pow_right₀ hx (by decide : 1 ≤ 2)
  have hL : Real.log x ≤ x^2 := (Real.log_le_sub_one_of_pos hx₀).trans (by linarith only [hx'])
  have hM₂ : M^2 ≤ (1+20*K)^2*x^2 := by
    have h := rawWidthLabelRange_sq_upper hK n
    change M^2 ≤ 1+20*K^2*Real.log x at h
    have hLift := mul_le_mul_of_nonneg_left hL (show 0 ≤ 20*K^2 by positivity)
    have hR : 1+20*K^2 ≤ (1+20*K)^2 := by nlinarith only [hK,sq_nonneg K]
    have hR' := mul_le_mul_of_nonneg_right hR (sq_nonneg x)
    nlinarith only [h,hLift,hR',one_le_pow₀ hx (n := 2)]
  have hMx : M ≤ (1+20*K)*x := by
    apply (sq_le_sq₀ hM (by positivity)).mp
    rwa [mul_pow]
  have hErr : Real.sqrt (8*M^2*rawWidthAccuracy n) ≤ 3*M/x^4 := by
    apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
    rw [Real.sq_sqrt (by positivity [(rawWidthAccuracy_properties n).1]),div_pow,← pow_mul]
    change 8*M^2*(1/x^8) ≤ (3*M)^2/x^8
    rw [mul_one_div]
    exact div_le_div_of_nonneg_right (by nlinarith only [sq_nonneg M]) (by positivity)
  have hBin : ((n:ℝ)+1)^2 ≤ x^3 := by
    have h : (n:ℝ)+1 ≤ x := by unfold x; norm_num
    exact (pow_le_pow_left₀ (by positivity) h 2).trans (pow_le_pow_right₀ hx (by decide))
  calc
    _ ≤ 3*M/x^4 := hErr
    _ ≤ 3*((1+20*K)*x)/x^4 := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hMx (by norm_num)) (by positivity)
    _ = 3*(1+20*K)/x^3 := by field_simp
    _ ≤ _ := div_le_div_of_nonneg_left (by positivity) (by positivity) hBin

def rawWidthQuantizedRemainderConstant (K : ℝ) : ℝ :=
  4*K^2+2*Real.sqrt (6*K^2+1)*(3*(1+20*K))+(3*(1+20*K))^2

theorem rawWidthQuantizedRemainderConstant_pos {K : ℝ} (hK : 0 < K) :
    0 < rawWidthQuantizedRemainderConstant K := by unfold rawWidthQuantizedRemainderConstant; positivity

theorem rawWidth_quantized_inverse_square_remainder {K R : ℝ} (hK : 0 < K) (hR : 0 ≤ R) (hR₁ : R ≤ 2*K^2+1)
    (n : ℕ) :
    (Real.sqrt (R+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2)))+
      Real.sqrt (8*(rawWidthLabelRange K n)^2*rawWidthAccuracy n))^2 ≤
      R+rawWidthQuantizedRemainderConstant K/((n:ℝ)+1)^2 := by
  let M := rawWidthLabelRange K n
  let E := Real.sqrt (8*M^2*rawWidthAccuracy n)
  let T := 4*K^2*Real.exp (-M^2/(2*K^2))
  let w := (1:ℝ)/((n:ℝ)+1)^2
  let A := 3*(1+20*K)
  let V := Real.sqrt (6*K^2+1)
  have hE : 0 ≤ E := Real.sqrt_nonneg _
  have hT : 0 ≤ T := by unfold T; positivity
  have hw : 0 ≤ w := by unfold w; positivity
  have hW : w ≤ 1 := div_le_one_of_le₀ (one_le_pow₀ (by linarith only [Nat.cast_nonneg (α := ℝ) n])) (by positivity)
  have hA : 0 ≤ A := by unfold A; positivity
  have hT' : T ≤ 4*K^2*w := (rawWidthLabelRange_tail hK n).trans_eq (by unfold w; ring)
  have hE' : E ≤ A*w := (rawWidthQuantizedError hK n).trans_eq (by unfold w A; ring)
  have hV : Real.sqrt (R+T) ≤ V := Real.sqrt_le_sqrt (by
    have h := mul_le_of_le_one_right (sq_nonneg K) hW
    nlinarith only [h,hT',hR₁])
  have hCross := mul_le_mul hV hE' hE (Real.sqrt_nonneg _)
  have hSq : E^2 ≤ A^2*w := by
    have hh := mul_le_mul (hE'.trans (mul_le_of_le_one_right hA hW)) hE' hE hA
    rw [pow_two E]
    exact hh.trans_eq (by ring)
  change (Real.sqrt (R+T)+E)^2 ≤ _
  rw [add_sq,Real.sq_sqrt (add_nonneg hR hT)]
  change _ ≤ R+(4*K^2+2*V*A+A^2)/((n:ℝ)+1)^2
  rw [show (4*K^2+2*V*A+A^2)/((n:ℝ)+1)^2 = (4*K^2+2*V*A+A^2)*w by unfold w; ring]
  nlinarith only [hT',hCross,hSq]

end
end NeuralGeneralization.Agnostic
