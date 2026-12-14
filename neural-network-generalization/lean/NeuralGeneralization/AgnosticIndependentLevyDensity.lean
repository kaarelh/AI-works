import Mathlib.Analysis.SpecialFunctions.ImproperIntegrals
import Mathlib.Probability.Distributions.Gamma

/-! The polynomial Lévy density is the sum of a gamma subordinator density
and an integrable jump density. The latter charges every nonzero interval. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory Set

noncomputable section

def hiddenJumpRemainder (p u : ℝ) : ℝ :=
  ((1+|u|)^(-p)-Real.exp (-(p+1)*|u|))/|u|

theorem hidden_jump_density_split (p : ℝ) {u : ℝ} (hu : u ≠ 0) :
    1/(|u| *(1+|u|)^p) = Real.exp (-(p+1)*|u|)/|u|+hiddenJumpRemainder p u := by
  rw [hiddenJumpRemainder,Real.rpow_neg (by positivity)]
  field_simp
  ring

theorem hidden_jump_remainder_lower {p u : ℝ} (hp : 0 ≤ p) (hu : u ≠ 0) :
    (1+|u|)^(-(p+1)) ≤ hiddenJumpRemainder p u := by
  let x := |u|
  have hx : 0 < x := abs_pos.mpr hu
  have hb : 0 < 1+x := by positivity
  have h₁ : Real.exp (-p*x) ≤ (1+x)^(-p) := by
    rw [Real.rpow_def_of_pos hb]
    apply Real.exp_le_exp.2
    have h := Real.log_le_sub_one_of_pos hb
    nlinarith only [mul_le_mul_of_nonneg_left h hp]
  have h₂ : Real.exp (-x) ≤ (1+x)⁻¹ := by
    rw [Real.exp_neg]
    apply inv_anti₀ hb
    linarith only [Real.add_one_le_exp x]
  have h := mul_le_mul h₁ h₂ (Real.exp_nonneg _) (Real.rpow_nonneg hb.le _)
  rw [← Real.exp_add,show -p*x + -x = -(p+1)*x by ring] at h
  change (1+x)^(-(p+1)) ≤ ((1+x)^(-p)-Real.exp (-(p+1)*x))/x
  rw [show -(p+1) = -p-1 by ring,Real.rpow_sub_one hb.ne']
  apply (le_div_iff₀ hx).2
  have he : (1+x)^(-p)/(1+x)*x = (1+x)^(-p)-(1+x)^(-p)*(1+x)⁻¹ := by field_simp; ring
  rw [show -p-1 = -(p+1) by ring]
  linarith only [h,he]

theorem hidden_jump_remainder_nonneg {p : ℝ} (hp : 0 ≤ p) (u : ℝ) :
    0 ≤ hiddenJumpRemainder p u := by
  by_cases h : u = 0
  · simp [h,hiddenJumpRemainder]
  exact (Real.rpow_nonneg (by positivity) _).trans (hidden_jump_remainder_lower hp h)

theorem hidden_jump_remainder_integrable {p : ℝ} (hp : 2 < p) :
    Integrable (hiddenJumpRemainder p) := by
  have hm : Measurable (hiddenJumpRemainder p) := by unfold hiddenJumpRemainder; fun_prop
  apply (integrable_inv_one_add_sq.const_mul (2*(p+1))).mono' hm.aestronglyMeasurable
  apply ae_of_all
  intro u
  rw [Real.norm_of_nonneg (hidden_jump_remainder_nonneg (by linarith only [hp]) u)]
  by_cases hu : u = 0
  · simp [hu,hiddenJumpRemainder]
    linarith only [hp]
  let x := |u|
  have hx : 0 < x := abs_pos.mpr hu
  have hb : 1 ≤ 1+x := by linarith only [hx]
  have hden : 0 < 1+u^2 := by positivity
  have hsq : x^2 = u^2 := sq_abs _
  change ((1+x)^(-p)-Real.exp (-(p+1)*x))/x ≤ _
  rw [← div_eq_mul_inv,div_le_div_iff₀ hx hden]
  by_cases hs : x ≤ 1
  · have he := Real.add_one_le_exp (-(p+1)*x)
    have hpow := Real.rpow_le_one_of_one_le_of_nonpos hb (by linarith only [hp] : -p ≤ 0)
    have hbound : (1+x)^(-p)-Real.exp (-(p+1)*x) ≤ (p+1)*x := by linarith only [he,hpow]
    apply (mul_le_mul_of_nonneg_right hbound hden.le).trans
    have hsq₁ := pow_le_one₀ hx.le hs (n := 2)
    rw [← hsq]
    have hp₀ : 0 < p := by linarith only [hp]
    nlinarith only [mul_le_mul_of_nonneg_left hsq₁ (show 0 ≤ (p+1)*x by positivity)]
  · have hpow := Real.rpow_le_rpow_of_exponent_le hb (by linarith only [hp] : -p ≤ -(2:ℝ))
    rw [Real.rpow_neg (by positivity) (2:ℝ),Real.rpow_two] at hpow
    have h₁ : 1+u^2 ≤ (1+x)^2 := by nlinarith only [hx,hsq]
    have hx₁ := (lt_of_not_ge hs).le
    have hB : 1 ≤ 2*(p+1)*x := by nlinarith only [hp,hx₁,mul_nonneg (sub_nonneg.mpr (le_of_lt hp)) (sub_nonneg.mpr hx₁)]
    apply le_trans _ hB
    have h' : (1+x)^(-p)-Real.exp (-(p+1)*x) ≤ ((1+x)^2)⁻¹ :=
      (sub_le_self _ (Real.exp_nonneg _)).trans hpow
    apply (mul_le_mul_of_nonneg_right h' hden.le).trans
    rw [inv_mul_le_iff₀ (by positivity)]
    simpa using h₁

end
end NeuralGeneralization.Agnostic
