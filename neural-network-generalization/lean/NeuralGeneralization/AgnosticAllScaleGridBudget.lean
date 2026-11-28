import NeuralGeneralization.AgnosticAllScaleGridEvent
import NeuralGeneralization.AgnosticAllScaleGridPlan

/-! The finite cover count contributes only one logarithm of the
sample size and confidence. The larger power in the calibration
absorbs all fixed constants. -/

namespace NeuralGeneralization.Agnostic
open Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3900000

def allScaleGridLogConstant (d : ℕ) (C β U : ℝ) : ℝ :=
  let A := allScaleFinestIndexMultiplier U
  let G := 28*C*A*(256*U)^(β/2)
  let J := 8*U*A
  (6*C)^d*(Real.log G/Real.log 2+β/2+2)+(Real.log J/Real.log 2+3)

def allScaleGridConfidence {n : ℕ} {U : ℝ} (δ : ℝ) : ℝ :=
  δ/(2*(Fintype.card (AllScaleGridIndex n U):ℝ))

abbrev AllScaleGridCodes (d : ℕ) (C L β : ℝ) {n : ℕ} {U : ℝ} (j : AllScaleGridIndex n U) :=
  CubeGridCover d (C*(allScaleGridCap j)^(L/2)) (C*(allScaleGridCap j)^(β/2))
    (allScaleGridAccuracy j)

theorem all_scale_grid_log_constant_nonneg (d : ℕ) {C β U : ℝ}
    (hC : 1 ≤ C) (hβ : 0 ≤ β) (hU : 1 ≤ U) : 0 ≤ allScaleGridLogConstant d C β U := by
  have hA := allScaleFinestIndexMultiplier_lower U
  have hG : 1 ≤ 28*C*allScaleFinestIndexMultiplier U*(256*U)^(β/2) :=
    one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hC) hA)
      (Real.one_le_rpow (one_le_mul_of_one_le_of_one_le (by norm_num) hU) (by positivity))
  have hJ : 1 ≤ 8*U*allScaleFinestIndexMultiplier U :=
    one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hU) hA
  unfold allScaleGridLogConstant
  positivity [Real.log_nonneg hG,Real.log_nonneg hJ,Real.log_pos (by norm_num : (1:ℝ) < 2)]

theorem all_scale_grid_confidence_log_le {d n : ℕ} (hn : 0 < n) {C L β U δ : ℝ}
    (hC : 1 ≤ C) (hL : 0 ≤ L) (hβ : 0 ≤ β) (hU : 1 ≤ U)
    (hδ : 0 < δ) (hδ1 : δ ≤ 1) (j : AllScaleGridIndex n U) :
    let k := allScaleGridCap j
    let a := allScaleGridAccuracy j
    let t := Real.log ((Fintype.card (AllScaleGridCodes d C L β j):ℝ)/allScaleGridConfidence (n := n) (U := U) δ)
    t ≤ allScaleGridLogConstant d C β U*(k^((d:ℝ)*L/2)*a^(-(d:ℝ)))*Real.log (2*(n:ℝ)/δ) := by
  intro k a t
  let A := allScaleFinestIndexMultiplier U
  let G := 28*C*A*(256*U)^(β/2)
  let J := 8*U*A
  let T := Real.log (2*(n:ℝ)/δ)
  let v := k^((d:ℝ)*L/2)*a^(-(d:ℝ))
  let M := C*k^(β/2)
  let η := allScaleGridConfidence (n := n) (U := U) δ
  have hA : 1 ≤ A := allScaleFinestIndexMultiplier_lower U
  have hN : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hnR : 0 < (n:ℝ) := zero_lt_one.trans_le hN
  have hBound := all_scale_grid_plan_bounds hn hU
  obtain ⟨hk,hkTop,haLow,haTop⟩ := hBound.2 j
  change 128 ≤ k at hk
  change k ≤ 256*U*(n:ℝ) at hkTop
  change (4*A*(n:ℝ))⁻¹ ≤ a at haLow
  change a ≤ 1/2 at haTop
  have ha : 0 < a := (by positivity : 0 < (4*A*(n:ℝ))⁻¹).trans_le haLow
  have haInv : a⁻¹ ≤ 4*A*(n:ℝ) := (inv_anti₀ (by positivity) haLow).trans_eq (inv_inv _)
  have hk1 : 1 ≤ k := (by norm_num : (1:ℝ) ≤ 128).trans hk
  have hTop : a ≤ 1 := haTop.trans (by norm_num)
  have hM : 1 ≤ M := one_le_mul_of_one_le_of_one_le hC (Real.one_le_rpow hk1 (by positivity))
  have hT : 0 ≤ T := (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)).trans (sample_log_lower hN hδ hδ1)
  have hv : 1 ≤ v := by
    unfold v
    apply one_le_mul_of_one_le_of_one_le (Real.one_le_rpow hk1 (by positivity))
    rw [Real.rpow_neg ha.le,← Real.inv_rpow ha.le]
    exact Real.one_le_rpow (one_le_inv₀ ha |>.2 hTop) (Nat.cast_nonneg _)
  have hG : 1 ≤ G :=
    one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hC) hA)
      (Real.one_le_rpow (one_le_mul_of_one_le_of_one_le (by norm_num) hU) (by positivity))
  have hJ : 1 ≤ J :=
    one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hU) hA
  have hGridArg : 7*M/a ≤ G*(n:ℝ)^(β/2+1)/δ := by
    have hMTop : M ≤ C*(256*U)^(β/2)*(n:ℝ)^(β/2) := by
      have h := mul_le_mul_of_nonneg_left (Real.rpow_le_rpow (zero_le_one.trans hk1) hkTop
        (by positivity : 0 ≤ β/2)) (zero_le_one.trans hC)
      rw [Real.mul_rpow (by positivity : 0 ≤ 256*U) hnR.le] at h
      exact h.trans_eq (by ring)
    have h := mul_le_mul (mul_le_mul_of_nonneg_left hMTop (by norm_num : 0 ≤ (7:ℝ))) haInv
      (inv_nonneg.mpr ha.le) (by positivity : 0 ≤ 7*(C*(256*U)^(β/2)*(n:ℝ)^(β/2)))
    rw [div_eq_mul_inv]
    apply h.trans
    have he : (7*(C*(256*U)^(β/2)*(n:ℝ)^(β/2)))*(4*A*(n:ℝ)) = G*(n:ℝ)^(β/2+1) := by
      unfold G
      rw [Real.rpow_add hnR,Real.rpow_one]
      ring
    rw [he]
    exact (le_div_iff₀ hδ).2 (mul_le_of_le_one_right (by positivity) hδ1)
  have hGridLog : Real.log (7*M/a) ≤ (Real.log G/Real.log 2+β/2+2)*T := by
    apply (Real.log_le_log (by positivity) hGridArg).trans
    have h := log_scaled_sample_le hG hN (by positivity : 0 ≤ β/2+1) hδ hδ1
    apply h.trans_eq
    unfold T
    ring
  have hUnionArg : η⁻¹ ≤ J*(n:ℝ)^(2:ℝ)/δ := by
    have hC := hBound.1
    change (Fintype.card (AllScaleGridIndex n U):ℝ) ≤ 4*U*A*(n:ℝ)^2 at hC
    unfold η allScaleGridConfidence J
    rw [inv_div, Real.rpow_two]
    exact div_le_div_of_nonneg_right (by linarith only [hC]) hδ.le
  have hUnionLog : Real.log η⁻¹ ≤ (Real.log J/Real.log 2+3)*T := by
    have hη : 0 < η := by unfold η allScaleGridConfidence; positivity
    apply (Real.log_le_log (inv_pos.mpr hη) hUnionArg).trans
    have h := log_scaled_sample_le hJ hN (by norm_num : 0 ≤ (2:ℝ)) hδ hδ1
    apply h.trans_eq
    unfold T
    ring
  have hCard := cubeGridCover_shell_log_card (d := d) hC hk1 ha hTop hL hβ
  let c := (Fintype.card (AllScaleGridCodes d C L β j):ℝ)
  change Real.log c ≤ (6*C)^d*v*Real.log (7*M/a) at hCard
  have hc : 0 < c := Nat.cast_pos.mpr Fintype.card_pos
  have hη : 0 < η := by unfold η allScaleGridConfidence; positivity
  have hCeil : 0 ≤ Real.log J/Real.log 2+3 := by
    positivity [Real.log_nonneg hJ,Real.log_pos (by norm_num : (1:ℝ) < 2)]
  change Real.log (c/η) ≤ _
  rw [div_eq_mul_inv,Real.log_mul hc.ne' (inv_pos.mpr hη).ne']
  have hOne := hCard.trans (mul_le_mul_of_nonneg_left hGridLog (by positivity : 0 ≤ (6*C)^d*v))
  have hTwo := hUnionLog.trans (le_mul_of_one_le_left (mul_nonneg hCeil hT) hv)
  unfold allScaleGridLogConstant
  change Real.log c+Real.log η⁻¹ ≤ ((6*C)^d*(Real.log G/Real.log 2+β/2+2)+
    (Real.log J/Real.log 2+3))*v*T
  nlinarith only [hOne,hTwo]

end
end NeuralGeneralization.Agnostic
