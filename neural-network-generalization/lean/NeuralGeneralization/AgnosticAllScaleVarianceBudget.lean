import NeuralGeneralization.AgnosticAllScaleGridBudget

/-! Substituting the selected grid accuracy into its Bernstein budget. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 3600000

def allScaleGridVarianceConstant (d : ℕ) (C β U : ℝ) : ℝ :=
  9*C^2*allScaleGridLogConstant d C β U*(2*allScaleAccuracyDenominator U)^d

def allScaleStatisticalConstant (d : ℕ) (C L β U : ℝ) : ℝ :=
  let a₀ := β+(d:ℝ)*L/2
  1024^2*allScaleGridVarianceConstant d C β U*(32:ℝ)^(allScaleExtraPower d a₀)/(Real.log 2)^5+
    ((Real.log 2)^6)⁻¹

def allScaleStatisticalCoefficient (d n : ℕ) (C L β U δ : ℝ) : ℝ :=
  allScaleStatisticalConstant d C L β U*(Real.log (2*(n:ℝ)/δ))^6/(n:ℝ)

private theorem inverse_accuracy_power_le {d : ℕ} {u l k a D : ℝ}
    (hu : 0 < u) (hl : 0 < l) (hk : 0 < k) (ha : 0 < a) (hD : 0 < D)
    (hA : l*k/(2*D*Real.sqrt u) ≤ a) :
    a^(-(d:ℝ)) ≤ (2*D)^d*(u^((d:ℝ)/2)*l^(-(d:ℝ))*k^(-(d:ℝ))) := by
  have hP : 0 < l*k := mul_pos hl hk
  have hInv := inv_anti₀ (div_pos hP (by positivity : 0 < 2*D*Real.sqrt u)) hA
  rw [inv_div] at hInv
  have h := pow_le_pow_left₀ (inv_nonneg.mpr ha.le) hInv d
  rw [inv_pow,← Real.rpow_natCast a,← Real.rpow_neg ha.le] at h
  apply h.trans_eq
  rw [div_pow,mul_pow,mul_pow,Real.sqrt_eq_rpow,← Real.rpow_mul_natCast hu.le,
    show (1:ℝ)/2*(d:ℝ) = (d:ℝ)/2 by ring]
  simp only [Real.rpow_neg hl.le,Real.rpow_neg hk.le,Real.rpow_natCast,div_eq_mul_inv]
  ring

theorem all_scale_calibration_coefficient_floor {d n : ℕ} (hn : 0 < n) {C L β U δ : ℝ}
    (hC : 1 ≤ C) (hβ : 0 ≤ β) (hU : 1 ≤ U) (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    (n:ℝ)⁻¹ ≤ allScaleStatisticalCoefficient d n C L β U δ := by
  let T := Real.log (2*(n:ℝ)/δ)
  let A := allScaleGridVarianceConstant d C β U
  let s := allScaleExtraPower d (β+(d:ℝ)*L/2)
  have hA : 0 ≤ A := by
    unfold A allScaleGridVarianceConstant
    positivity [all_scale_grid_log_constant_nonneg d hC hβ hU,allScaleAccuracyDenominator_lower U]
  have h₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hT : Real.log 2 ≤ T := sample_log_lower (by exact_mod_cast hn) hδ hδ1
  have h₆ := pow_le_pow_left₀ h₂.le hT 6
  change (n:ℝ)⁻¹ ≤ ((1024^2*A*(32:ℝ)^s/(Real.log 2)^5)+((Real.log 2)^6)⁻¹)*T^6/n
  rw [inv_eq_one_div]
  apply div_le_div_of_nonneg_right _ hnR.le
  have h := mul_le_mul_of_nonneg_left h₆ (by positivity : 0 ≤ ((Real.log 2)^6)⁻¹)
  rw [inv_mul_cancel₀ (pow_ne_zero 6 h₂.ne')] at h
  have hp : 0 ≤ 1024^2*A*(32:ℝ)^s/(Real.log 2)^5 := by positivity
  nlinarith only [h,mul_nonneg hp (by positivity : 0 ≤ T^6)]

theorem all_scale_grid_selected_variance {d n : ℕ} (hn : 0 < n) {C L β U δ : ℝ}
    (hC : 1 ≤ C) (hL : 0 ≤ L) (hβ : 0 ≤ β) (hU : 1 ≤ U) (hδ : 0 < δ) (hδ1 : δ ≤ 1)
    (j : AllScaleGridIndex n U) {u l : ℝ} (hu : 0 < u) (hl : 0 < l) :
    let k := allScaleGridCap j
    let a := allScaleGridAccuracy j
    let a₀ := β+(d:ℝ)*L/2
    let M := C*k^(β/2)
    let t := Real.log ((Fintype.card (AllScaleGridCodes d C L β j):ℝ)/allScaleGridConfidence (n := n) (U := U) δ)
    let v := (9*M^2)*t/(n:ℝ)
    let θ := allScaleStatisticalCoefficient d n C L β U δ
    l*k ≤ 32*u → l*k/(2*allScaleAccuracyDenominator U*Real.sqrt u) ≤ a →
      θ*u^(allScaleRiskPower d a₀) ≤ l^(allScalePower d a₀) →
      0 ≤ v ∧ Real.sqrt (v*u) ≤ l*k/1024 ∧ v ≤ l*k/1024 := by
  intro k a a₀ M t v θ hP hLower hRoot
  let D := allScaleAccuracyDenominator U
  let T := Real.log (2*(n:ℝ)/δ)
  let A := allScaleGridLogConstant d C β U
  let C₁ := 9*C^2*A*(2*D)^d
  let α := C₁*T/(n:ℝ)
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have h₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hT : Real.log 2 ≤ T := sample_log_lower (by exact_mod_cast hn) hδ hδ1
  have hT0 : 0 ≤ T := h₂.le.trans hT
  have hA : 0 ≤ A := all_scale_grid_log_constant_nonneg d hC hβ hU
  have hD : 0 < D := (by norm_num : (0:ℝ) < 1024).trans_le (allScaleAccuracyDenominator_lower U)
  have hC₁ : 0 ≤ C₁ := by unfold C₁; positivity
  have hα : 0 ≤ α := by unfold α; positivity
  obtain ⟨hk128,_,haLow,_⟩ := (all_scale_grid_plan_bounds hn hU).2 j
  have hk1 : 1 ≤ k := (by norm_num : (1:ℝ) ≤ 128).trans hk128
  have hk : 0 < k := zero_lt_one.trans_le hk1
  have ha : 0 < a := (by positivity [allScaleFinestIndexMultiplier_lower U] :
    0 < (4*allScaleFinestIndexMultiplier U*(n:ℝ))⁻¹).trans_le haLow
  have hCard : (1:ℝ) ≤ Fintype.card (AllScaleGridCodes d C L β j) := by
    exact_mod_cast (Fintype.card_pos (α := AllScaleGridCodes d C L β j))
  have hGridCount : (1:ℝ) ≤ Fintype.card (AllScaleGridIndex n U) := by
    exact_mod_cast (Fintype.card_pos (α := AllScaleGridIndex n U))
  have hη0 : 0 < allScaleGridConfidence (n := n) (U := U) δ := by unfold allScaleGridConfidence; positivity
  have hη1 : allScaleGridConfidence (n := n) (U := U) δ ≤ 1 := by
    unfold allScaleGridConfidence
    exact (div_le_one (by positivity)).2 (by linarith only [hδ1,hGridCount])
  have ht : 0 ≤ t := Real.log_nonneg ((le_div_iff₀ hη0).2 (by linarith only [hCard,hη1]))
  have hv : 0 ≤ v := by unfold v; positivity
  have hLog := all_scale_grid_confidence_log_le (d := d) hn hC hL hβ hU hδ hδ1 j
  change t ≤ A*(k^((d:ℝ)*L/2)*a^(-(d:ℝ)))*T at hLog
  have hV : v ≤ α*(u^((d:ℝ)/2)*l^(-(d:ℝ))*k^(a₀-(d:ℝ))) := by
    have hM : M^2 = C^2*k^β := by
      unfold M
      rw [mul_pow,← Real.rpow_mul_natCast hk.le,show β/2*(↑(2:ℕ):ℝ) = β by norm_num]
    have h := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hLog (show 0 ≤ 9*M^2 by positivity)) hnR.le
    change v ≤ _ at h
    apply h.trans
    rw [hM]
    have he : 9*(C^2*k^β)*(A*(k^((d:ℝ)*L/2)*a^(-(d:ℝ)))*T)/n =
        (9*C^2*A*T/(n:ℝ))*k^a₀*a^(-(d:ℝ)) := by
      unfold a₀
      rw [Real.rpow_add hk]
      ring
    rw [he]
    have hp := inverse_accuracy_power_le (d := d) hu hl hk ha hD hLower
    apply (mul_le_mul_of_nonneg_left hp (show 0 ≤ (9*C^2*A*T/(n:ℝ))*k^a₀ by positivity)).trans_eq
    unfold α C₁
    rw [Real.rpow_sub hk,Real.rpow_neg hk.le,div_eq_mul_inv (k^a₀)]
    ring
  have hBudget : α*(32:ℝ)^(allScaleExtraPower d a₀) ≤ θ/(1024:ℝ)^2 := by
    let s := allScaleExtraPower d a₀
    let c := 1024^2*C₁*(32:ℝ)^s
    have hc : 0 ≤ c := by unfold c; positivity
    have h₅ := pow_le_pow_left₀ h₂.le hT 5
    have hPower : (Real.log 2)^5*T ≤ T^6 := by
      have h := mul_le_mul_of_nonneg_right h₅ hT0
      rw [← pow_succ] at h
      exact h
    have h := mul_le_mul_of_nonneg_left hPower (show 0 ≤ c/(Real.log 2)^5 by positivity)
    have he : c/(Real.log 2)^5*((Real.log 2)^5*T) = c*T := by field_simp
    rw [he] at h
    have h' := div_le_div_of_nonneg_right h hnR.le
    change C₁*T/(n:ℝ)*(32:ℝ)^s ≤
      ((c/(Real.log 2)^5+((Real.log 2)^6)⁻¹)*T^6/(n:ℝ))/(1024:ℝ)^2
    have hPos : 0 ≤ ((Real.log 2)^6)⁻¹*T^6/(n:ℝ) := by positivity
    apply (le_div_iff₀ (by norm_num : 0 < (1024:ℝ)^2)).mpr
    calc
      _ = c*T/(n:ℝ) := by unfold c; ring
      _ ≤ (c/(Real.log 2)^5+((Real.log 2)^6)⁻¹)*T^6/(n:ℝ) :=
        h'.trans (by rw [add_mul,add_div]; exact le_add_of_nonneg_right hPos)
  exact ⟨hv,all_scale_bernstein_budget_from_root hu hl hk1 hv hα hP hRoot hBudget hV⟩

end
end NeuralGeneralization.Agnostic
