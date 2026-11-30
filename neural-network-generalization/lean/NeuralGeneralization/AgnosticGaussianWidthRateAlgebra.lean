import NeuralGeneralization.AgnosticGaussianWidthCompilerOracle

/-! Power and sample-budget identities for the Gaussian oracle. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 3000000

theorem gaussian_width_risk_exponents (H : ℕ) :
    0 < (gaussianLocalizedV H:ℝ) ∧ 0 < (gaussianLocalizedRho H:ℝ) ∧
    2 ≤ gaussianWidthRiskPower H ∧
    gaussianWidthRiskPower H/(gaussianLocalizedV H:ℝ) = 1/(gaussianLocalizedRho H:ℝ) := by
  have hρ : 0 < gaussianLocalizedRho H := by unfold gaussianLocalizedRho; positivity
  have hv : 0 < gaussianLocalizedV H := by unfold gaussianLocalizedV; positivity
  have hρ' : 0 < (gaussianLocalizedRho H:ℝ) := Nat.cast_pos.mpr hρ
  have hv' : 0 < (gaussianLocalizedV H:ℝ) := Nat.cast_pos.mpr hv
  refine ⟨hv',hρ',gaussian_width_risk_power_lower H,?_⟩
  unfold gaussianWidthRiskPower
  field_simp

theorem gaussian_width_action_terms {H : ℕ} {n L A θ K T a k q : ℝ}
    (hn : 0 < n) (hL : 0 < L) (hA : 0 ≤ A) (hθ : 0 ≤ θ)
    (hK : 0 < K) (hT : 0 < T)
    (hAction : A ≤ K*n^(2*a)*L^k) (hCal : θ ≤ T*L^q/n) :
    let v := (gaussianLocalizedV H:ℝ)
    let ρ := (gaussianLocalizedRho H:ℝ)
    let r := gaussianWidthRiskPower H
    A*θ^(1/v) ≤ K*T^(1/v)*L^(k+q/v)*n^(-1/v+2*a) ∧
    A^r*θ^(1/ρ) ≤ K^r*T^(1/ρ)*L^(k*r+q/ρ)*n^(-1/ρ+2*r*a) := by
  intro v ρ r
  obtain ⟨hv,hρ,hr,_⟩ := gaussian_width_risk_exponents H
  have hr₀ : 0 ≤ r := (by norm_num : (0:ℝ) ≤ 2).trans hr
  have hAc₀ : 0 ≤ K*n^(2*a)*L^k := by positivity
  have hTh₀ : 0 ≤ T*L^q/n := by positivity
  constructor
  · apply (mul_le_mul hAction (Real.rpow_le_rpow hθ hCal (by positivity))
      (Real.rpow_nonneg hθ _) hAc₀).trans_eq
    rw [Real.div_rpow (by positivity) hn.le,Real.mul_rpow hT.le (Real.rpow_nonneg hL.le _),
      ← Real.rpow_mul hL.le,show q*(1/v) = q/v by ring]
    rw [show -1/v = -(1/v) by ring,Real.rpow_add hL,Real.rpow_add hn,Real.rpow_neg hn.le]
    ring
  · apply (mul_le_mul (Real.rpow_le_rpow hA hAction hr₀)
      (Real.rpow_le_rpow hθ hCal (by positivity)) (Real.rpow_nonneg hθ _) (Real.rpow_nonneg hAc₀ _)).trans_eq
    rw [Real.mul_rpow (by positivity) (Real.rpow_nonneg hL.le _),
      Real.mul_rpow hK.le (Real.rpow_nonneg hn.le _),Real.div_rpow (by positivity) hn.le,
      Real.mul_rpow hT.le (Real.rpow_nonneg hL.le _)]
    rw [← Real.rpow_mul hL.le,← Real.rpow_mul hn.le,← Real.rpow_mul hL.le,
      show q*(1/ρ) = q/ρ by ring,show 2*a*r = 2*r*a by ring,
      show -1/ρ = -(1/ρ) by ring,Real.rpow_add hL,Real.rpow_add hn,Real.rpow_neg hn.le]
    ring

theorem gaussian_width_boolean_budget {H : ℕ} {A θ ε : ℝ} (hA : 0 ≤ A) (hθ : 0 ≤ θ)
    (hε : 0 < ε) (hε₁ : ε ≤ 1) (hBudget : A^(gaussianLocalizedV H)*θ ≤ ε^(gaussianLocalizedV H)) :
    A*θ^(1/(gaussianLocalizedV H:ℝ)) ≤ ε ∧
      A^gaussianWidthRiskPower H*θ^(1/(gaussianLocalizedRho H:ℝ)) ≤ ε^gaussianWidthRiskPower H ∧
      ε^gaussianWidthRiskPower H ≤ ε := by
  let v := (gaussianLocalizedV H:ℝ)
  let ρ := (gaussianLocalizedRho H:ℝ)
  let r := gaussianWidthRiskPower H
  obtain ⟨hv,hρ,hr,hRel⟩ := gaussian_width_risk_exponents H
  have hv₀ : v ≠ 0 := hv.ne'
  have hV : v*(1/v) = 1 := by field_simp
  have hR : v*(1/ρ) = r := by unfold v ρ r gaussianWidthRiskPower; ring
  have hBudget' : A^v*θ ≤ ε^v := by simpa only [v,Real.rpow_natCast] using hBudget
  have h₁ := Real.rpow_le_rpow (by positivity : 0 ≤ A^v*θ) hBudget' (by positivity : 0 ≤ 1/v)
  rw [Real.mul_rpow (Real.rpow_nonneg hA _) hθ,← Real.rpow_mul hA,← Real.rpow_mul hε.le,hV,
    Real.rpow_one,Real.rpow_one] at h₁
  have h₂ := Real.rpow_le_rpow (by positivity : 0 ≤ A^v*θ) hBudget' (by positivity : 0 ≤ 1/ρ)
  rw [Real.mul_rpow (Real.rpow_nonneg hA _) hθ,← Real.rpow_mul hA,← Real.rpow_mul hε.le,hR] at h₂
  exact ⟨h₁,h₂,(Real.rpow_le_rpow_of_exponent_ge hε hε₁ ((by norm_num : (1:ℝ) ≤ 2).trans hr)).trans_eq
    (Real.rpow_one _)⟩

end
end NeuralGeneralization.Agnostic
