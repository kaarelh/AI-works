import NeuralGeneralization.AgnosticAdaptivePopulation
import NeuralGeneralization.AgnosticCalibration

/-! Population oracle arithmetic for the real exponents of the
operator-norm adaptive calibration. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 3300000

theorem all_scale_empirical_oracle_algebra {l θ ρ q F u A b B H : ℝ}
    (hl : 0 < l) (hθ : 0 < θ) (hρ : 0 < ρ) (hq : ρ ≤ q)
    (hF : 0 ≤ F) (hu : 0 ≤ u) (hA : 0 ≤ A) (hb : 0 < b) (hH : 0 ≤ H)
    (hB : A+b+2*H ≤ B)
    (hRoot : l^(ρ+q) = θ*(2*F+l*b)^q) (hComp : F ≤ u+l*A) :
    let p := ρ+q
    let r := p/ρ
    let Δ := B^r*θ^(1/ρ)
    F+2*H*l ≤ u+(4+4^r)*(u^(1-1/r)*Δ^(1/r)+Δ) := by
  intro p r Δ
  have hq0 : 0 ≤ q := hρ.le.trans hq
  have hp : 0 < p := add_pos_of_pos_of_nonneg hρ hq0
  have hB0 : 0 < B := (by linarith only [hA,hb,hH] : 0 < A+b+2*H).trans_le hB
  have hr : 2 ≤ r := (le_div_iff₀ hρ).2 (by unfold p; linarith only [hq])
  have hr0 : 0 < r := by linarith only [hr]
  have hpp : q/p = 1-1/r := by unfold r p; field_simp; ring
  have hpr : q/ρ = r-1 := by unfold r p; field_simp; ring
  have hR₁ : (θ*(4*u)^q)^(1/p) ≤ 4*(θ^(1/p)*u^(1-1/r)) := by
    rw [Real.mul_rpow hθ.le (by positivity),← Real.rpow_mul (by positivity),
      show q*(1/p) = q/p by ring,Real.mul_rpow (by norm_num : 0 ≤ (4:ℝ)) hu, hpp]
    have he : (4:ℝ)^(1-1/r) ≤ 4 := by
      nth_rw 2 [← Real.rpow_one 4]
      exact Real.rpow_le_rpow_of_exponent_le (by norm_num) (by linarith only [one_div_nonneg.mpr hr0.le])
    have h := mul_le_mul_of_nonneg_right he (show 0 ≤ θ^(1/p)*u^(1-1/r) by positivity)
    nlinarith only [h]
  have hR₂ : (θ*(4*A+2*b)^q)^(1/ρ) ≤ 4^r*(θ^(1/ρ)*B^(r-1)) := by
    rw [Real.mul_rpow hθ.le (by positivity),← Real.rpow_mul (by positivity),
      show q*(1/ρ) = q/ρ by ring,hpr]
    have hS : 4*A+2*b ≤ 4*B := by linarith only [hB,hH,hb]
    have h₁ := Real.rpow_le_rpow (by positivity : 0 ≤ 4*A+2*b) hS (by linarith only [hr] : 0 ≤ r-1)
    rw [Real.mul_rpow (by norm_num : 0 ≤ (4:ℝ)) hB0.le] at h₁
    have h₂ := Real.rpow_le_rpow_of_exponent_le (by norm_num : (1:ℝ) ≤ 4)
      (show r-1 ≤ r by linarith)
    have h := mul_le_mul_of_nonneg_left
      (h₁.trans (mul_le_mul_of_nonneg_right h₂ (by positivity))) (show 0 ≤ θ^(1/ρ) by positivity)
    nlinarith only [h]
  have hRange := (calibration_comparison hl hθ hρ hq0 hF hu hA hb hRoot hComp).trans (add_le_add hR₁ hR₂)
  have hF' : F+2*H*l ≤ u+B*l := by
    have h := mul_le_mul_of_nonneg_right hB hl.le
    nlinarith only [h,hComp,mul_nonneg hb.le hl.le]
  have hPaid := mul_le_mul_of_nonneg_left hRange hB0.le
  have hD₁ : Δ^(1/r) = B*θ^(1/p) := by
    unfold Δ
    rw [Real.mul_rpow (by positivity) (by positivity),← Real.rpow_mul hB0.le,
      ← Real.rpow_mul hθ.le,mul_one_div_cancel hr0.ne',Real.rpow_one]
    congr 2
    unfold r
    field_simp
  have hD₂ : B^(r-1)*B = B^r := by
    nth_rw 2 [← Real.rpow_one B]
    rw [← Real.rpow_add hB0,sub_add_cancel]
  have hE : B*(4*(θ^(1/p)*u^(1-1/r))+4^r*(θ^(1/ρ)*B^(r-1))) =
      4*(u^(1-1/r)*Δ^(1/r))+4^r*Δ := by
    rw [hD₁,mul_add]
    unfold Δ
    have hb : B*(4^r*(θ^(1/ρ)*B^(r-1))) = 4^r*((B^(r-1)*B)*θ^(1/ρ)) := by ring
    rw [hb,hD₂]
    ring
  rw [hE] at hPaid
  nlinarith only [hF',hPaid,mul_nonneg (Real.rpow_nonneg (by norm_num : 0 ≤ (4:ℝ)) r)
    (show 0 ≤ u^(1-1/r)*Δ^(1/r) by positivity),show 0 ≤ 4*Δ by positivity]

/-- The Bernstein comparison keeps the leading population risk
coefficient equal to one after enlarging the remainder constant. -/
theorem all_scale_population_oracle_algebra {r R u Δ C D : ℝ}
    (hr : 2 ≤ r) (hR : 0 ≤ R) (hu : 0 ≤ u) (hΔ : 0 ≤ Δ) (hC : 0 ≤ C) (hD : 1 ≤ D)
    (hBern : u ≤ R+Real.sqrt (8*R*(D*Δ))+8*(D*Δ)/3) :
    u+C*(u^(1-1/r)*Δ^(1/r)+Δ) ≤
      R+(8+17*C)*D*(R^(1-1/r)*Δ^(1/r)+Δ) := by
  have hD0 := zero_le_one.trans hD
  have hr0 : 0 < r := by linarith only [hr]
  have hi : 0 ≤ 1/r := by positivity
  have hi1 : 1/r ≤ 1 := by rw [div_le_iff₀ hr0]; linarith only [hr]
  have hB : Δ ≤ D*Δ := le_mul_of_one_le_left hΔ hD
  have hM := adaptive_deep_population_compare_real hr hR hu (mul_nonneg hD0 hΔ) hC hBern
  rw [← one_div] at hM
  have hL : u+C*(u^(1-1/r)*Δ^(1/r)+Δ) ≤ u+C*(u^(1-1/r)*(D*Δ)^(1/r)+D*Δ) := by
    apply add_le_add (le_refl u)
    apply mul_le_mul_of_nonneg_left _ hC
    exact add_le_add (mul_le_mul_of_nonneg_left (Real.rpow_le_rpow hΔ hB hi) (by positivity)) hB
  apply hL.trans (hM.trans _)
  have hE : (D*Δ)^(1/r) ≤ D*Δ^(1/r) := by
    rw [Real.mul_rpow hD0 hΔ]
    exact mul_le_mul_of_nonneg_right (by simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_le hD hi1)
      (by positivity)
  have h := mul_le_mul_of_nonneg_left hE (show 0 ≤ R^(1-1/r) by positivity)
  nlinarith only [mul_le_mul_of_nonneg_left h (show 0 ≤ 8+17*C by positivity)]

end
end NeuralGeneralization.Agnostic
