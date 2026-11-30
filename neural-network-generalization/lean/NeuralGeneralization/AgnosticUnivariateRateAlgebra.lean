import NeuralGeneralization.AgnosticUnivariateLocalizedEvent

/-! Expand the exact remainder of the interval multiplier into the
usual inverse-likelihood and parametric terms. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6000000

theorem univariate_multiplier_remainder_components {n : ℕ} (hn : 0 < n)
    {A t θ η : ℝ} (hA : 0 < A) (ht : 0 < t) (hθ : 0 < θ) (hη : 0 < η) :
    univariateMultiplierRemainder n A t θ η =
      (A*t)^(8/3:ℝ)*(n:ℝ)^(-4/3:ℝ)*θ^(-2/3:ℝ)/(4*η)+(A*t)^2/(4*η*(n:ℝ)) := by
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  unfold univariateMultiplierRemainder
  rw [mul_add,mul_one,add_div]
  congr 1
  unfold univariateMultiplierResolution
  apply Real.log_injOn_pos
  · exact mem_Ioi.mpr (by positivity)
  · exact mem_Ioi.mpr (by positivity)
  repeat first
    | rw [Real.log_div (by positivity) (by positivity)]
    | rw [Real.log_mul (by positivity) (by positivity)]
    | rw [Real.log_rpow (by positivity)]
    | rw [Real.log_pow]
  push_cast
  ring

theorem univariate_multiplier_remainder_rate {n : ℕ} (hn : 0 < n)
    {A t l s η : ℝ} (hA : 0 < A) (ht : 1 ≤ t) (hl : 0 < l) (hs : 0 < s) (hη : 0 < η) :
    4*univariateMultiplierRemainder n A t (l/s) η ≤
      t^3*((A^(8/3:ℝ)*s^(2/3:ℝ)*((n:ℝ)^(-4/3:ℝ)*l^(-2/3:ℝ))+A^2/(n:ℝ))/η) := by
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have ht' := zero_lt_one.trans_le ht
  rw [univariate_multiplier_remainder_components hn hA ht' (div_pos hl hs) hη]
  rw [Real.mul_rpow hA.le ht'.le,Real.div_rpow hl.le hs.le,mul_pow]
  rw [show s^(-2/3:ℝ) = (s^(2/3:ℝ))⁻¹ by rw [show (-2/3:ℝ) = -(2/3) by ring,Real.rpow_neg hs.le]]
  have h₁ : t^(8/3:ℝ) ≤ t^3 := by
    rw [← Real.rpow_natCast]
    exact Real.rpow_le_rpow_of_exponent_le ht (by norm_num)
  have h₂ : t^2 ≤ t^3 := by
    have h := mul_le_mul_of_nonneg_right ht (sq_nonneg t)
    nlinarith only [h]
  have hE : (4:ℝ)*((A^(8/3:ℝ)*t^(8/3:ℝ))*(n:ℝ)^(-4/3:ℝ)*
      (l^(-2/3:ℝ)/(s^(2/3:ℝ))⁻¹)/(4*η)+(A^2*t^2)/(4*η*(n:ℝ))) =
      t^(8/3:ℝ)*(A^(8/3:ℝ)*s^(2/3:ℝ)*((n:ℝ)^(-4/3:ℝ)*l^(-2/3:ℝ))/η)+
        t^2*(A^2/(n:ℝ)/η) := by simp only [div_inv_eq_mul]; ring
  rw [hE]
  have hP := mul_le_mul_of_nonneg_right h₁
    (show 0 ≤ A^(8/3:ℝ)*s^(2/3:ℝ)*((n:ℝ)^(-4/3:ℝ)*l^(-2/3:ℝ))/η by positivity)
  have hD := mul_le_mul_of_nonneg_right h₂ (show 0 ≤ A^2/(n:ℝ)/η by positivity)
  exact (add_le_add hP hD).trans_eq (by ring)

theorem univariate_design_remainder_decompose {n : ℕ} (p q t η : ℝ) :
    univariateDesignRemainder n p q t η = univariateDesignConstant p q*t^3/(η^5*(n:ℝ)^3) := by
  unfold univariateDesignRemainder
  rw [div_pow]
  ring

def fixedIntervalTolerance (p q : ℝ) : ℝ :=
  1/(16*(univariateDesignConstant p q+1))

theorem fixed_interval_tolerance {p q : ℝ} (hp : 0 < p) (hq : 0 ≤ q) :
    0 < fixedIntervalTolerance p q ∧ fixedIntervalTolerance p q ≤ 1 ∧
      univariateDesignConstant p q*fixedIntervalTolerance p q ≤ 1/16 := by
  let L := univariateDesignConstant p q
  have hL : 0 < L := by unfold L univariateDesignConstant; positivity
  have hL1 : L+1 ≠ 0 := by positivity
  have hDen : 0 < 16*(L+1) := by positivity
  refine ⟨div_pos zero_lt_one hDen,(div_le_one hDen).2 (by linarith only [hL]),?_⟩
  change L*(1/(16*(L+1))) ≤ 1/16
  apply (le_div_iff₀ (by norm_num : (0:ℝ) < 16)).2
  rw [show L*(1/(16*(L+1)))*16 = L/(L+1) by field_simp]
  exact (div_le_one (by positivity)).2 (le_add_of_nonneg_right zero_le_one)

theorem interval_failure_parameter {n : ℕ} (hn : 0 < n) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ)
    1 ≤ t ∧ Real.log (((n:ℝ)+1)*3) ≤ t ∧ 6*(n:ℝ)*((n:ℝ)+1)*Real.exp (-t) ≤ δ := by
  intro t
  have hn' : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hA : 0 < 6*(n:ℝ)*((n:ℝ)+1) := by positivity
  have hU : ((n:ℝ)+1)*3 ≤ 6*(n:ℝ)*((n:ℝ)+1)/δ := by
    apply (le_div_iff₀ hδ).2
    have h := mul_le_mul_of_nonneg_left hδ₁ (show 0 ≤ ((n:ℝ)+1)*3 by positivity)
    have h' := mul_le_mul_of_nonneg_right hn' (show 0 ≤ 6*((n:ℝ)+1) by positivity)
    linarith only [h,h',show 0 ≤ (n:ℝ)+1 by positivity]
  have hlog := Real.log_le_log (by positivity) hU
  have hLn : 0 ≤ Real.log (((n:ℝ)+1)*3) := Real.log_nonneg (by linarith only [hn'])
  refine ⟨by unfold t; linarith only [hlog,hLn],by unfold t; linarith only [hlog],?_⟩
  have hE : 6*(n:ℝ)*((n:ℝ)+1)*Real.exp (-t) = δ*Real.exp (-1) := by
    unfold t
    rw [neg_add,Real.exp_add,Real.exp_neg (Real.log _),Real.exp_log (by positivity)]
    field_simp
  rw [hE]
  exact mul_le_of_le_one_right hδ.le (Real.exp_le_one_iff.mpr (by norm_num))

end
end NeuralGeneralization.Agnostic
