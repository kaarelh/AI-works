import NeuralGeneralization.AgnosticAllScalePopulationAlgebra
import NeuralGeneralization.AgnosticGaussianLocalizedBudget

/-! Population comparison with coefficient one, including the
inadmissible-sample fallback of the Gaussian calibration. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6000000

def gaussianWidthRiskPower (r : ℕ) : ℝ :=
  (gaussianLocalizedV r:ℝ)/gaussianLocalizedRho r

def gaussianWidthComparisonRemainder (r : ℕ) (θ A R : ℝ) : ℝ :=
  A*R^(1-1/gaussianWidthRiskPower r)*θ^(1/(gaussianLocalizedV r:ℝ))+
    A^gaussianWidthRiskPower r*θ^(1/(gaussianLocalizedRho r:ℝ))

theorem gaussian_width_risk_power_lower (r : ℕ) : 2 ≤ gaussianWidthRiskPower r := by
  have hρ : 0 < (gaussianLocalizedRho r:ℝ) := by unfold gaussianLocalizedRho; positivity
  have hv : 2*gaussianLocalizedRho r ≤ gaussianLocalizedV r := le_max_right _ _
  unfold gaussianWidthRiskPower
  apply (le_div_iff₀ hρ).2
  exact_mod_cast hv

theorem gaussian_width_remainder_formula (r : ℕ) {A R θ : ℝ}
    (hA : 0 ≤ A) (hθ : 0 ≤ θ) :
    let s := gaussianWidthRiskPower r
    let Δ := A^s*θ^(1/(gaussianLocalizedRho r:ℝ))
    gaussianWidthComparisonRemainder r θ A R = R^(1-1/s)*Δ^(1/s)+Δ := by
  intro s Δ
  have hs : 0 < s := (by norm_num : (0:ℝ) < 2).trans_le (gaussian_width_risk_power_lower r)
  have hρ : 0 < (gaussianLocalizedRho r:ℝ) := by unfold gaussianLocalizedRho; positivity
  have hv : 0 < (gaussianLocalizedV r:ℝ) := by
    have h := mul_pos hs hρ
    unfold s gaussianWidthRiskPower at h
    rwa [div_mul_cancel₀ _ hρ.ne'] at h
  have he : 1/(gaussianLocalizedRho r:ℝ)*(1/s) = 1/(gaussianLocalizedV r:ℝ) := by
    unfold s gaussianWidthRiskPower
    field_simp
  have hΔ : Δ^(1/s) = A*θ^(1/(gaussianLocalizedV r:ℝ)) := by
    unfold Δ
    rw [Real.mul_rpow (Real.rpow_nonneg hA _) (Real.rpow_nonneg hθ _),← Real.rpow_mul hA,
      ← Real.rpow_mul hθ, he, mul_one_div_cancel hs.ne', Real.rpow_one]
  unfold gaussianWidthComparisonRemainder
  rw [hΔ]
  change A*R^(1-1/s)*_+Δ = _
  ring

theorem gaussian_width_admissible_oracle_algebra {r n : ℕ} (hn : 0 < n)
    {l θ F b B a A R u Z V : ℝ}
    (hl : 0 < l) (hθlo : (n:ℝ)⁻¹ ≤ θ) (hθhi : θ ≤ 1)
    (hF : 0 ≤ F) (hb : 0 < b) (hB : 0 ≤ B) (ha : 0 ≤ a) (hA : 1 ≤ A)
    (hCost : a+b+2*B ≤ A) (hR : 0 ≤ R) (hu : 0 ≤ u)
    (hRoot : l^gaussianLocalizedV r = θ*(2*F+l*b)^(gaussianLocalizedV r-gaussianLocalizedRho r))
    (hComp : F ≤ u+l*a) (hCap : V ≤ A/(n:ℝ))
    (hEmp : u ≤ R+Real.sqrt (8*R*V)+8*V/3)
    (hZ : Z ≤ F+2*B*l+((n:ℝ)^3)⁻¹) :
    Z ≤ R+(8+17*(4+4^gaussianWidthRiskPower r))*gaussianWidthComparisonRemainder r θ A R+
      ((n:ℝ)^3)⁻¹ := by
  let v := gaussianLocalizedV r
  let ρ := gaussianLocalizedRho r
  let q := v-ρ
  let s := gaussianWidthRiskPower r
  let Δ := A^s*θ^(1/(ρ:ℝ))
  let C : ℝ := 4+4^s
  have hs : 2 ≤ s := gaussian_width_risk_power_lower r
  have h2ρ : 2*ρ ≤ v := le_max_right _ _
  have hρ₁ : 1 ≤ ρ := by unfold ρ gaussianLocalizedRho; omega
  have hρ : (1:ℝ) ≤ (ρ:ℝ) := by exact_mod_cast hρ₁
  have hρ₀ : 0 < (ρ:ℝ) := zero_lt_one.trans_le hρ
  have hq : ρ ≤ q := by unfold q; omega
  have hqR : (ρ:ℝ) ≤ (q:ℝ) := by exact_mod_cast hq
  have he : (ρ:ℝ)+(q:ℝ) = (v:ℝ) := by exact_mod_cast (show ρ+q=v by unfold q; omega)
  have hθ : 0 < θ := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hθlo
  have hRoot' : l^((ρ:ℝ)+(q:ℝ)) = θ*(2*F+l*b)^(q:ℝ) := by
    rw [he,Real.rpow_natCast,Real.rpow_natCast]
    exact hRoot
  have hAlg := all_scale_empirical_oracle_algebra hl hθ hρ₀ hqR hF hu ha hb hB hCost hRoot' hComp
  simp only [he] at hAlg
  change F+2*B*l ≤ u+C*(u^(1-1/s)*Δ^(1/s)+Δ) at hAlg
  have hΔ : 0 ≤ Δ := by unfold Δ; positivity
  have hC : 0 ≤ C := by unfold C; positivity
  have hPay : V ≤ Δ := by
    have hBase : (n:ℝ)⁻¹ ≤ θ^(1/(ρ:ℝ)) := hθlo.trans (by
      nth_rw 1 [← Real.rpow_one θ]
      exact Real.rpow_le_rpow_of_exponent_ge hθ hθhi ((div_le_iff₀ hρ₀).mpr (by simpa only [one_mul] using hρ)))
    have hA' : A ≤ A^s := by
      nth_rw 1 [← Real.rpow_one A]
      exact Real.rpow_le_rpow_of_exponent_le hA (by linarith only [hs])
    exact hCap.trans (by
      rw [div_eq_mul_inv]
      exact mul_le_mul hA' hBase (inv_nonneg.mpr (Nat.cast_nonneg _)) (by positivity))
  have hEmp' : u ≤ R+Real.sqrt (8*R*(1*Δ))+8*(1*Δ)/3 := by
    rw [one_mul]
    exact hEmp.trans (add_le_add (add_le_add_right
      (Real.sqrt_le_sqrt (mul_le_mul_of_nonneg_left hPay (by positivity))) R)
      (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hPay (by norm_num)) (by norm_num)))
  have hPop := all_scale_population_oracle_algebra hs hR hu hΔ hC le_rfl hEmp'
  rw [mul_one] at hPop
  rw [gaussian_width_remainder_formula r (zero_le_one.trans hA) hθ.le]
  exact hZ.trans (add_le_add_left (hAlg.trans hPop) _)

theorem gaussian_width_fallback_oracle_algebra {r : ℕ} {θ b A R : ℝ}
    (hθ : 0 < θ) (hb : 0 < b) (hA : 5*b ≤ A) (hR : 0 ≤ R)
    (hFail : 1 < θ*b^gaussianLocalizedV r*5^(gaussianLocalizedV r-gaussianLocalizedRho r)) :
    2*Real.exp (1/2) ≤
      R+(8+17*(4+4^gaussianWidthRiskPower r))*gaussianWidthComparisonRemainder r θ A R := by
  let v := gaussianLocalizedV r
  let ρ := gaussianLocalizedRho r
  let q := v-ρ
  let s := gaussianWidthRiskPower r
  let Δ := A^s*θ^(1/(ρ:ℝ))
  have hA₀ : 0 < A := (by positivity : 0 < 5*b).trans_le hA
  have hρ : 0 < (ρ:ℝ) := by unfold ρ gaussianLocalizedRho; positivity
  have hv' : 1 < A^v*θ := by
    have h₁ : (5:ℝ)^q ≤ 5^v := pow_le_pow_right₀ (by norm_num) (Nat.sub_le _ _)
    have h₂ := mul_le_mul_of_nonneg_left h₁ (show 0 ≤ θ*b^v by positivity)
    have h₃ : (5*b)^v ≤ A^v := pow_le_pow_left₀ (by positivity) hA _
    apply hFail.trans_le (h₂.trans _)
    rw [mul_pow] at h₃
    have h := mul_le_mul_of_nonneg_right h₃ hθ.le
    exact (le_of_eq (by ring)).trans h
  have hΔ : 1 < Δ := by
    unfold Δ s gaussianWidthRiskPower
    change 1 < A^((v:ℝ)/(ρ:ℝ))*θ^(1/(ρ:ℝ))
    rw [div_eq_mul_inv,Real.rpow_mul hA₀.le,one_div,← Real.mul_rpow (Real.rpow_nonneg hA₀.le _) hθ.le,
      Real.rpow_natCast,← Real.one_rpow (ρ:ℝ)⁻¹]
    exact Real.rpow_lt_rpow zero_le_one hv' (inv_pos.mpr hρ)
  have hexp : Real.exp (1/2) ≤ 2 := by
    apply (Real.le_log_iff_exp_le (by norm_num : (0:ℝ) < 2)).1
    have h := Real.one_sub_inv_le_log_of_pos (by norm_num : (0:ℝ) < 2)
    norm_num at h ⊢
    exact h
  have hConst : (4:ℝ) ≤ 8+17*(4+4^s) := by
    linarith only [Real.rpow_nonneg (show (0:ℝ) ≤ 4 by norm_num) s]
  rw [gaussian_width_remainder_formula r hA₀.le hθ.le]
  change 2*Real.exp (1/2) ≤ R+(8+17*(4+4^s))*(R^(1-1/s)*Δ^(1/s)+Δ)
  have h := mul_le_mul hConst (hΔ.le.trans (le_add_of_nonneg_left
      (show 0 ≤ R^(1-1/s)*Δ^(1/s) by positivity)))
    (by norm_num : (0:ℝ) ≤ 1) (show 0 ≤ 8+17*(4+4^s) by positivity)
  linarith only [hexp,h,hR]

end
end NeuralGeneralization.Agnostic
