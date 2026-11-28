import NeuralGeneralization.AgnosticAdaptiveSelection

/-! The empirical oracle remainder at the deep root and at the
shallow certificate minimizer. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 1500000

def adaptiveDeepConstant (r : ℕ) : ℝ := 1024*2^r

theorem adaptive_deep_comparison {r : ℕ} (hr : 2 ≤ r) {l a F K u A c : ℝ}
    (hl : 0 < l) (ha : 0 < a) (hF : 0 ≤ F) (hK : 0 < K+1)
    (hu : 0 ≤ u) (hA : 0 ≤ A) (hc : 0 ≤ c)
    (hroot : l^r = 256*a^2*(2*F+l*(K+1))^(r-1)) (hcomp : F ≤ u+l*A) :
    let B := 2*A+K+1+c
    F+c*l ≤ u+adaptiveDeepConstant r*
      (B*u^(1-(r:ℝ)⁻¹)*a^(2/(r:ℝ))+B^r*a^2) := by
  intro B
  let p := 1-(r:ℝ)⁻¹
  let h := (r:ℝ)⁻¹
  have hrR : (2:ℝ) ≤ r := by exact_mod_cast hr
  have hr0 : 0 < (r:ℝ) := by linarith only [hrR]
  have ha0 := ha.le
  have hh : 0 ≤ h := inv_nonneg.mpr hr0.le
  have hh1 : h ≤ 1 := by unfold h; exact inv_le_one_of_one_le₀ (by linarith only [hrR])
  have hp : 0 ≤ p := sub_nonneg.mpr hh1
  have hp1 : p ≤ 1 := by unfold p; linarith only [hh]
  have hCast : (1:ℝ)+(↑(r-1):ℝ) = r := by rw [Nat.cast_sub (by omega)]; push_cast; ring
  have hMul : (↑(r-1):ℝ)*h = p := by
    rw [Nat.cast_sub (by omega),Nat.cast_one]
    unfold h p
    field_simp
  have hRoot' : l^((1:ℝ)+(↑(r-1):ℝ)) = 256*a^2*(2*F+l*(K+1))^(↑(r-1):ℝ) := by
    simpa only [hCast,Real.rpow_natCast] using hroot
  have hL := calibration_comparison hl (by positivity : 0 < 256*a^2) (by norm_num : 0 < (1:ℝ))
    (Nat.cast_nonneg (α := ℝ) (r-1)) hF hu hA hK hRoot' hcomp
  simp only [hCast,one_div,div_self (one_ne_zero : (1:ℝ) ≠ 0),Real.rpow_one,Real.rpow_natCast] at hL
  have hL' : l ≤ (256*a^2*(4*u)^(r-1))^h+256*a^2*(4*A+2*(K+1))^(r-1) := hL
  have hFirst : (256*a^2*(4*u)^(r-1))^h ≤ 1024*u^p*a^(2/(r:ℝ)) := by
    have hf : ((4*u)^(r-1))^h = (4:ℝ)^p*u^p := by
      rw [← Real.rpow_natCast,← Real.rpow_mul (by positivity : 0 ≤ 4*u),hMul,Real.mul_rpow (by norm_num) hu]
    have hg : (a^2)^h = a^(2/(r:ℝ)) := by
      rw [← Real.rpow_natCast,← Real.rpow_mul ha0]
      congr 1
    rw [Real.mul_rpow (by positivity) (by positivity),Real.mul_rpow (by norm_num) (sq_nonneg _),hf,hg]
    have h256 : (256:ℝ)^h ≤ 256 := by
      simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_le (by norm_num : (1:ℝ) ≤ 256) hh1
    have h4 : (4:ℝ)^p ≤ 4 := by
      simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_le (by norm_num : (1:ℝ) ≤ 4) hp1
    have hC := mul_le_mul h256 h4 (by positivity : 0 ≤ (4:ℝ)^p) (by norm_num : (0:ℝ) ≤ 256)
    nlinarith only [mul_le_mul_of_nonneg_right hC (show 0 ≤ u^p*a^(2/(r:ℝ)) by positivity)]
  have hB : 0 < B := by unfold B; linarith only [hA,hK,hc]
  have hBcmp : 4*A+2*(K+1) ≤ 2*B := by unfold B; linarith only [hc]
  have hBcmp0 : 0 ≤ 4*A+2*(K+1) := by positivity
  have hSecond : 256*a^2*(4*A+2*(K+1))^(r-1) ≤ 256*(2:ℝ)^(r-1)*B^(r-1)*a^2 := by
    have hP := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hBcmp0 hBcmp (r-1))
      (show 0 ≤ 256*a^2 by positivity)
    rw [mul_pow] at hP
    nlinarith only [hP]
  let C := adaptiveDeepConstant r
  have hC₁ : 1024 ≤ C := by
    unfold C adaptiveDeepConstant
    nlinarith only [one_le_pow₀ (by norm_num : (1:ℝ) ≤ 2) (n := r)]
  have hC₂ : 256*(2:ℝ)^(r-1) ≤ C := by
    unfold C adaptiveDeepConstant
    have hD : (2:ℝ)^(r-1) ≤ (2:ℝ)^r := pow_le_pow_right₀ (by norm_num) (Nat.sub_le _ _)
    nlinarith only [hD,pow_nonneg (by norm_num : (0:ℝ) ≤ 2) r]
  have hlB : l ≤ C*(u^p*a^(2/(r:ℝ))+B^(r-1)*a^2) := by
    nlinarith only [hL',hFirst,hSecond,
      mul_le_mul_of_nonneg_right hC₁ (show 0 ≤ u^p*a^(2/(r:ℝ)) by positivity),
      mul_le_mul_of_nonneg_right hC₂ (show 0 ≤ B^(r-1)*a^2 by positivity)]
  have hAc : A+c ≤ B := by unfold B; linarith only [hA,hK]
  have hT := mul_le_mul_of_nonneg_left hlB hB.le
  have hAc' := mul_le_mul_of_nonneg_right hAc hl.le
  have hBpow : B^r = B^(r-1)*B := by nth_rw 1 [← show r-1+1 = r by omega]; rw [pow_succ]
  change F+c*l ≤ u+C*(B*u^p*a^(2/(r:ℝ))+B^r*a^2)
  rw [hBpow]
  nlinarith only [hcomp,hT,hAc']

end
end NeuralGeneralization.Agnostic
