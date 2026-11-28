import NeuralGeneralization.AgnosticAdaptiveComparison

/-! Population-risk arithmetic after comparison with the fixed
risk minimizer in each teacher class. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 1400000

theorem adaptive_empiricalRisk_upper_from_bernstein {R u D : ℝ}
    (hR : 0 ≤ R) (hu : 0 ≤ u) (hD : 0 ≤ D)
    (hBound : u ≤ R+Real.sqrt (8*R*D)+8*D/3) :
    Real.sqrt u ≤ Real.sqrt R+2*Real.sqrt D := by
  have h8 : Real.sqrt 8 ≤ 4 := by rw [Real.sqrt_le_iff]; norm_num
  have hRoot : Real.sqrt (8*R*D) ≤ 4*Real.sqrt R*Real.sqrt D := by
    rw [Real.sqrt_mul (by positivity : 0 ≤ 8*R),Real.sqrt_mul (by norm_num : 0 ≤ (8:ℝ))]
    exact mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right h8 (Real.sqrt_nonneg _))
      (Real.sqrt_nonneg _)
  apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
  nlinarith only [hBound,hRoot,Real.sq_sqrt hu,Real.sq_sqrt hR,Real.sq_sqrt hD,hD]

theorem adaptive_shallow_population_compare {R u D : ℝ}
    (hR : 0 ≤ R) (hu : 0 ≤ u) (hD : 0 ≤ D)
    (hBound : u ≤ R+Real.sqrt (8*R*D)+8*D/3) :
    u+4*Real.sqrt (D*u)+20*D ≤ R+32*(Real.sqrt (D*R)+D) := by
  have h4 : Real.sqrt 8 ≤ 4 := by rw [Real.sqrt_le_iff]; norm_num
  have h₁ : Real.sqrt (8*R*D) ≤ 4*Real.sqrt (D*R) := by
    rw [show 8*R*D = 8*(D*R) by ring,Real.sqrt_mul (by norm_num : 0 ≤ (8:ℝ))]
    exact mul_le_mul_of_nonneg_right h4 (Real.sqrt_nonneg _)
  have hS := adaptive_empiricalRisk_upper_from_bernstein hR hu hD hBound
  have h₂ := mul_le_mul_of_nonneg_left hS (Real.sqrt_nonneg D)
  rw [← Real.sqrt_mul hD, mul_add,← Real.sqrt_mul hD] at h₂
  nlinarith only [h₁,h₂,hBound,Real.sq_sqrt hD,Real.sqrt_nonneg (D*R),hD]

private theorem sqrt_product_le_adaptive_terms {r : ℝ} (hr : 2 ≤ r)
    {R D : ℝ} (hR : 0 ≤ R) (hD : 0 ≤ D) :
    Real.sqrt (R*D) ≤ R^(1-(r:ℝ)⁻¹)*D^((r:ℝ)⁻¹)+D := by
  by_cases hz : D = 0
  · rw [hz,mul_zero,Real.sqrt_zero,add_zero]
    positivity
  have hD' : 0 < D := lt_of_le_of_ne hD (Ne.symm hz)
  let h := (r:ℝ)⁻¹
  let p := 1-h
  have hp : 1/2 ≤ p := by
    unfold p h
    have h := inv_anti₀ (by norm_num : 0 < (2:ℝ)) hr
    linarith only [h]
  rcases le_or_gt R D with hRD | hRD
  · have h := Real.sqrt_le_sqrt (mul_le_mul_of_nonneg_right hRD hD)
    rw [← sq, Real.sqrt_sq hD] at h
    exact h.trans (le_add_of_nonneg_left (by positivity))
  have hRatio : 1 ≤ R/D := (le_div_iff₀ hD').2 (by simpa only [one_mul] using hRD.le)
  have hMono := Real.rpow_le_rpow_of_exponent_le hRatio hp
  have he : Real.sqrt (R*D) = D*(R/D)^((1:ℝ)/2) := by
    rw [← Real.sqrt_eq_rpow,Real.sqrt_div hR,Real.sqrt_mul hR]
    have hs : 0 < Real.sqrt D := Real.sqrt_pos_of_pos hD'
    field_simp
    nlinarith only [congrArg (fun x : ℝ => Real.sqrt R*x) (Real.sq_sqrt hD)]
  have he' : D*(R/D)^p = R^p*D^h := by
    rw [Real.div_rpow hR hD,← mul_div_assoc]
    have hPos : D^p ≠ 0 := (Real.rpow_pos_of_pos hD' p).ne'
    apply (div_eq_iff hPos).2
    rw [mul_assoc,← Real.rpow_add hD']
    have he : h+p=1 := by unfold p; ring
    rw [he,Real.rpow_one]
    ring
  have hT := mul_le_mul_of_nonneg_left hMono hD
  rw [← he,he'] at hT
  exact hT.trans (le_add_of_nonneg_right hD)

theorem adaptive_deep_population_compare_real {r : ℝ} (hr : 2 ≤ r)
    {R u D C : ℝ} (hR : 0 ≤ R) (hu : 0 ≤ u) (hD : 0 ≤ D) (hC : 0 ≤ C)
    (hBound : u ≤ R+Real.sqrt (8*R*D)+8*D/3) :
    u+C*(u^(1-(r:ℝ)⁻¹)*D^((r:ℝ)⁻¹)+D) ≤
      R+(8+17*C)*(R^(1-(r:ℝ)⁻¹)*D^((r:ℝ)⁻¹)+D) := by
  let h := (r:ℝ)⁻¹
  let p := 1-h
  let B := R^p*D^h+D
  have hr0 : 0 < (r:ℝ) := by linarith only [hr]
  have hp : 0 ≤ p := by
    unfold p h
    exact sub_nonneg.mpr (inv_le_one_of_one_le₀ (by linarith only [hr]))
  have hp1 : p ≤ 1 := by unfold p h; linarith only [inv_nonneg.mpr hr0.le]
  have hBD : D ≤ B := le_add_of_nonneg_left (by positivity)
  have h4 : Real.sqrt 8 ≤ 4 := by rw [Real.sqrt_le_iff]; norm_num
  have hS : Real.sqrt (8*R*D) ≤ 4*Real.sqrt (R*D) := by
    rw [show 8*R*D = 8*(R*D) by ring,Real.sqrt_mul (by norm_num : 0 ≤ (8:ℝ))]
    exact mul_le_mul_of_nonneg_right h4 (Real.sqrt_nonneg _)
  have hRoot := sqrt_product_le_adaptive_terms hr hR hD
  have hu' : u ≤ R+8*B := by linarith only [hBound,hS,hRoot,hBD,hD]
  have hSq := adaptive_empiricalRisk_upper_from_bernstein hR hu hD hBound
  have hU : u ≤ 16*max R D := by
    have he := (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mpr hSq
    rw [Real.sq_sqrt hu] at he
    have hA := le_max_left R D
    have hB := le_max_right R D
    nlinarith only [he,hA,hB,Real.sq_sqrt hR,Real.sq_sqrt hD,
      sq_nonneg (Real.sqrt R-2*Real.sqrt D),show 0 ≤ max R D from hR.trans hA]
  have hPow : u^p*D^h ≤ 16*B := by
    have hP := Real.rpow_le_rpow hu hU hp
    rw [Real.mul_rpow (by norm_num : 0 ≤ (16:ℝ)) (hR.trans (le_max_left _ _))] at hP
    have h₁ : (16:ℝ)^p ≤ 16 := by simpa only [Real.rpow_one] using
      Real.rpow_le_rpow_of_exponent_le (by norm_num : (1:ℝ) ≤ 16) hp1
    have h₂ := mul_le_mul_of_nonneg_right (hP.trans (mul_le_mul_of_nonneg_right h₁ (by positivity)))
      (show 0 ≤ D^h by positivity)
    rcases le_total D R with hd | hd
    · rw [max_eq_left hd] at h₂
      unfold B
      nlinarith only [h₂,hD]
    rw [max_eq_right hd] at h₂
    have he : D^p*D^h = D := by
      by_cases hD0 : D = 0
      · have hh : h ≠ 0 := inv_ne_zero hr0.ne'
        simp [hD0,Real.zero_rpow hh]
      rw [← Real.rpow_add (lt_of_le_of_ne hD (Ne.symm hD0)),show p+h=1 by unfold p; ring,Real.rpow_one]
    rw [mul_assoc,he] at h₂
    nlinarith only [h₂,hBD]
  change u+C*(u^p*D^h+D) ≤ R+(8+17*C)*B
  nlinarith only [hu',mul_le_mul_of_nonneg_left hPow hC,mul_le_mul_of_nonneg_left hBD hC]

theorem adaptive_deep_population_compare {r : ℕ} (hr : 2 ≤ r)
    {R u D C : ℝ} (hR : 0 ≤ R) (hu : 0 ≤ u) (hD : 0 ≤ D) (hC : 0 ≤ C)
    (hBound : u ≤ R+Real.sqrt (8*R*D)+8*D/3) :
    u+C*(u^(1-(r:ℝ)⁻¹)*D^((r:ℝ)⁻¹)+D) ≤
      R+(8+17*C)*(R^(1-(r:ℝ)⁻¹)*D^((r:ℝ)⁻¹)+D) :=
  adaptive_deep_population_compare_real (by exact_mod_cast hr) hR hu hD hC hBound

theorem adaptive_deep_population_resources {r : ℕ} (hr : 2 ≤ r)
    {R u a B B₀ C : ℝ} (hR : 0 ≤ R) (hu : 0 ≤ u) (ha : 0 ≤ a) (hB₀ : 0 ≤ B₀)
    (hB : B₀ ≤ B) (hC : 0 ≤ C)
    (hBound : let D := a^2*B^r; u ≤ R+Real.sqrt (8*R*D)+8*D/3) :
    u+C*(B₀*u^(1-(r:ℝ)⁻¹)*a^(2/(r:ℝ))+B₀^r*a^2) ≤
      R+(8+17*C)*(B*R^(1-(r:ℝ)⁻¹)*a^(2/(r:ℝ))+B^r*a^2) := by
  let D := a^2*B^r
  have hB' : 0 ≤ B := hB₀.trans hB
  have hD : 0 ≤ D := by unfold D; positivity
  have hrR : 0 < (r:ℝ) := Nat.cast_pos.mpr (by omega)
  have hD' : D^((r:ℝ)⁻¹) = B*a^(2/(r:ℝ)) := by
    unfold D
    rw [Real.mul_rpow (sq_nonneg _) (pow_nonneg hB' _),
      ← Real.rpow_natCast a,← Real.rpow_mul ha,← Real.rpow_natCast B,← Real.rpow_mul hB',
      mul_inv_cancel₀ hrR.ne',Real.rpow_one]
    norm_num [div_eq_mul_inv,mul_comm]
  have h := adaptive_deep_population_compare hr hR hu hD hC hBound
  rw [hD'] at h
  unfold D at h
  have hU := mul_le_mul_of_nonneg_right hB
    (show 0 ≤ u^(1-(r:ℝ)⁻¹)*a^(2/(r:ℝ)) by positivity)
  have hP := mul_le_mul_of_nonneg_right (pow_le_pow_left₀ hB₀ hB r) (sq_nonneg a)
  nlinarith only [h,mul_le_mul_of_nonneg_left hU hC,mul_le_mul_of_nonneg_left hP hC]


end
end NeuralGeneralization.Agnostic
