import NeuralGeneralization.AgnosticGaussianLocalizedSelection
import NeuralGeneralization.AgnosticAllScaleGridBudget

/-! The confidence-weighted entropy of each fixed dictionary is
bounded uniformly by the powers used in the localized variance estimate. -/

namespace NeuralGeneralization.Agnostic
open Set

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7200000

def gaussianLocalizedGridLogArgument (d r : ℕ) (U : ℝ) : ℝ :=
  4*((d:ℝ)+1)*(512*U)*(8*allScaleFinestIndexMultiplier U*gaussianLocalizedAccuracyScale r)^2

def gaussianLocalizedGridLogFactor (d r : ℕ) (U : ℝ) : ℝ :=
  gaussianProgramEntropyConstant r*((d:ℝ)+1)*
    (Real.log (gaussianLocalizedGridLogArgument d r U)/Real.log 2+4)+
    (Real.log (32*U*allScaleFinestIndexMultiplier U)/Real.log 2+3)

def gaussianLocalizedGridBudget (d r n : ℕ) (U δ : ℝ) : ℝ :=
  4*gaussianLocalizedGridLogFactor d r U*Real.log (2*(n:ℝ)/δ)/(n:ℝ)

theorem gaussian_localized_grid_factors (d r : ℕ) {U : ℝ} (hU : 1 ≤ U) :
    1 ≤ gaussianLocalizedGridLogArgument d r U ∧
    1 ≤ gaussianLocalizedGridLogFactor d r U := by
  have hA := allScaleFinestIndexMultiplier_lower U
  have hs := gaussian_localized_accuracy_scale_lower r
  have hd : 1 ≤ (d:ℝ)+1 := le_add_of_nonneg_left (Nat.cast_nonneg _)
  have hG : 1 ≤ gaussianLocalizedGridLogArgument d r U := by
    unfold gaussianLocalizedGridLogArgument
    exact one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le
        (one_le_mul_of_one_le_of_one_le (by norm_num) hd)
        (one_le_mul_of_one_le_of_one_le (by norm_num) hU))
      (one_le_pow₀ (one_le_mul_of_one_le_of_one_le
        (one_le_mul_of_one_le_of_one_le (by norm_num) hA) hs))
  have hJ : 1 ≤ 32*U*allScaleFinestIndexMultiplier U :=
    one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hU) hA
  refine ⟨hG,?_⟩
  unfold gaussianLocalizedGridLogFactor
  have h₂ := Real.log_pos (show (1:ℝ) < 2 by norm_num)
  have hg := Real.log_nonneg hG
  have hj := div_nonneg (Real.log_nonneg hJ) h₂.le
  have hC : 0 ≤ gaussianProgramEntropyConstant r := by unfold gaussianProgramEntropyConstant; positivity
  have hp : 0 ≤ gaussianProgramEntropyConstant r*((d:ℝ)+1)*
    (Real.log (gaussianLocalizedGridLogArgument d r U)/Real.log 2+4) := by positivity
  linarith only [hj,hp]

theorem gaussian_localized_grid_accuracy_range {n r : ℕ} {U : ℝ}
    (i : AllScaleGridIndex (2*n) U) :
    0 < gaussianLocalizedGridAccuracy r i ∧ gaussianLocalizedGridAccuracy r i ≤ 1 := by
  have hs := gaussian_localized_accuracy_scale_lower r
  have he : 0 < allScaleGridAccuracy i := by unfold allScaleGridAccuracy; positivity
  have he₁ : allScaleGridAccuracy i ≤ 1 := by
    unfold allScaleGridAccuracy
    apply inv_le_one_of_one_le₀
    exact one_le_mul_of_one_le_of_one_le (by norm_num) (one_le_pow₀ (by norm_num))
  exact ⟨div_pos he (zero_lt_one.trans_le hs), (div_le_iff₀ (zero_lt_one.trans_le hs)).2 (by
    rw [one_mul]
    exact he₁.trans hs)⟩

theorem gaussian_localized_grid_variance_le {d r n : ℕ} (hr : 0 < r) (hn : 0 < n)
    {U δ : ℝ} (hU : 1 ≤ U) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (i : AllScaleGridIndex (2*n) U) :
    0 ≤ gaussianLocalizedGridVariance d r δ i ∧
      gaussianLocalizedGridVariance d r δ i ≤
        gaussianLocalizedGridBudget d r n U δ*(allScaleGridCap i)^gaussianLocalizedP r/
          (gaussianLocalizedGridAccuracy r i)^gaussianLocalizedQ r := by
  let N := (n:ℝ)
  let k := allScaleGridCap i
  let a := gaussianLocalizedGridAccuracy r i
  let C := gaussianProgramEntropyConstant r*((d:ℝ)+1)
  let A := allScaleFinestIndexMultiplier U
  let s := gaussianLocalizedAccuracyScale r
  let G := gaussianLocalizedGridLogArgument d r U
  let J := 32*U*A
  let B := Real.log (2*N/δ)
  let c := (Fintype.card (GaussianLocalizedGridCodes d r n U i):ℝ)
  let η := δ/(2*(Fintype.card (AllScaleGridIndex (2*n) U):ℝ))
  let P := gaussianProgramPowerBound r k a
  have hN : 1 ≤ N := by
    change (1:ℝ) ≤ (n:ℝ)
    exact_mod_cast hn
  have hN₀ : 0 < N := zero_lt_one.trans_le hN
  have hA : 1 ≤ A := allScaleFinestIndexMultiplier_lower U
  have hs : 1 ≤ s := gaussian_localized_accuracy_scale_lower r
  have hB : 0 ≤ B := (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)).trans (sample_log_lower hN hδ hδ₁)
  have hC : 0 ≤ C := by unfold C gaussianProgramEntropyConstant; positivity
  have hG : 1 ≤ G := (gaussian_localized_grid_factors d r hU).1
  have hJ : 1 ≤ J :=
    one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hU) hA
  have hPlan := all_scale_grid_plan_bounds (show 0 < 2*n by omega) hU
  obtain ⟨hk,hkTop,heL,_⟩ := hPlan.2 i
  have hk₁ : 1 ≤ k := (by norm_num : (1:ℝ) ≤ 128).trans hk
  have hkTop' : k ≤ 512*U*N := by
    change k ≤ 256*U*((2*n:ℕ):ℝ) at hkTop
    push_cast at hkTop
    exact hkTop.trans_eq (by ring)
  obtain ⟨ha,ha₁⟩ := gaussian_localized_grid_accuracy_range (r := r) i
  have hAinv : a⁻¹ ≤ 8*A*s*N := by
    have heL' : (8*A*N)⁻¹ ≤ allScaleGridAccuracy i := by
      change (4*A*((2*n:ℕ):ℝ))⁻¹ ≤ allScaleGridAccuracy i at heL
      push_cast at heL
      rwa [show 4*A*(2*N) = 8*A*N by ring] at heL
    have heI := (inv_anti₀ (by positivity) heL').trans_eq (inv_inv _)
    change (allScaleGridAccuracy i/s)⁻¹ ≤ _
    rw [inv_div,div_eq_mul_inv]
    exact (mul_le_mul_of_nonneg_left heI (zero_le_one.trans hs)).trans_eq (by ring)
  have hP : 1 ≤ P := by
    unfold P gaussianProgramPowerBound
    exact (le_div_iff₀ (pow_pos ha _)).2
      ((one_mul _).le.trans ((pow_le_one₀ ha.le ha₁).trans (one_le_pow₀ hk₁)))
  have hGridArg : 4*((d:ℝ)+1)*k/(a*a) ≤ G*N^(3:ℝ)/δ := by
    rw [div_eq_mul_inv,mul_inv,← pow_two,show (3:ℝ) = ((3:ℕ):ℝ) by norm_num,Real.rpow_natCast]
    have h := mul_le_mul
      (mul_le_mul_of_nonneg_left hkTop' (by positivity : 0 ≤ 4*((d:ℝ)+1)))
      (pow_le_pow_left₀ (inv_nonneg.mpr ha.le) hAinv 2)
      (sq_nonneg _) (by positivity : 0 ≤ 4*((d:ℝ)+1)*(512*U*N))
    have hEq : 4*((d:ℝ)+1)*(512*U*N)*(8*A*s*N)^2 = G*N^3 := by
      unfold G gaussianLocalizedGridLogArgument A s
      ring
    exact (h.trans_eq hEq).trans ((le_div_iff₀ hδ).2 (mul_le_of_le_one_right (by positivity) hδ₁))
  have hGridLog : Real.log (4*((d:ℝ)+1)*k/(a*a)) ≤ (Real.log G/Real.log 2+4)*B := by
    exact (Real.log_le_log (by positivity) hGridArg).trans
      ((log_scaled_sample_le hG hN (by norm_num : (0:ℝ) ≤ 3) hδ hδ₁).trans_eq (by ring))
  have hI : (Fintype.card (AllScaleGridIndex (2*n) U):ℝ) ≤ 16*U*A*N^2 := by
    have h := hPlan.1
    change _ ≤ 4*U*A*((2*n:ℕ):ℝ)^2 at h
    push_cast at h
    exact h.trans_eq (by ring)
  have hUnionArg : η⁻¹ ≤ J*N^(2:ℝ)/δ := by
    unfold η J
    rw [inv_div,Real.rpow_two]
    exact div_le_div_of_nonneg_right ((mul_le_mul_of_nonneg_left hI (by norm_num : (0:ℝ) ≤ 2)).trans_eq (by ring)) hδ.le
  have hη : 0 < η := by unfold η; positivity
  have hUnionLog : Real.log η⁻¹ ≤ (Real.log J/Real.log 2+3)*B := by
    exact (Real.log_le_log (inv_pos.mpr hη) hUnionArg).trans
      ((log_scaled_sample_le hJ hN (by norm_num : (0:ℝ) ≤ 2) hδ hδ₁).trans_eq (by ring))
  have hη₁ : η ≤ 1 := by
    apply (div_le_iff₀ (by positivity : 0 < 2*(Fintype.card (AllScaleGridIndex (2*n) U):ℝ))).2
    have hJ₁ : (1:ℝ) ≤ (Fintype.card (AllScaleGridIndex (2*n) U):ℝ) := by
      exact_mod_cast Fintype.card_pos (α := AllScaleGridIndex (2*n) U)
    linarith only [hδ₁,hJ₁]
  have hc : 1 ≤ c := by
    change (1:ℝ) ≤ (Fintype.card (GaussianLocalizedGridCodes d r n U i):ℝ)
    exact_mod_cast Fintype.card_pos (α := GaussianLocalizedGridCodes d r n U i)
  have hCard := gaussian_common_program_log_card (d := d) hr hk₁ ha ha₁ ha
    (ha₁.trans (Real.one_le_sqrt.mpr hk₁))
  change Real.log c ≤ C*P*Real.log (4*((d:ℝ)+1)*k/(a*a)) at hCard
  have hLog : Real.log (c/η) ≤ gaussianLocalizedGridLogFactor d r U*P*B := by
    rw [Real.log_div (zero_lt_one.trans_le hc).ne' hη.ne',sub_eq_add_neg,← Real.log_inv]
    have hOne := hCard.trans (mul_le_mul_of_nonneg_left hGridLog (mul_nonneg hC (zero_le_one.trans hP)))
    have hTwo := hUnionLog.trans (le_mul_of_one_le_left
      (mul_nonneg (by positivity [Real.log_nonneg hJ,Real.log_pos (by norm_num : (1:ℝ) < 2)]) hB) hP)
    change Real.log c+Real.log η⁻¹ ≤
      (C*(Real.log G/Real.log 2+4)+(Real.log J/Real.log 2+3))*P*B
    calc
      _ ≤ C*P*((Real.log G/Real.log 2+4)*B)+P*((Real.log J/Real.log 2+3)*B) :=
        add_le_add hOne hTwo
      _ = _ := by ring
  change 0 ≤ 4*k*Real.log (c/η)/N ∧
    4*k*Real.log (c/η)/N ≤ gaussianLocalizedGridBudget d r n U δ*k^gaussianLocalizedP r/a^gaussianLocalizedQ r
  constructor
  · exact div_nonneg (mul_nonneg (by positivity)
      (Real.log_nonneg ((le_div_iff₀ hη).2 (by simpa only [one_mul] using hη₁.trans hc)))) hN₀.le
  · refine (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hLog (by positivity)) hN₀.le).trans_eq ?_
    have hp : (r+1)^2+2*(r+1)-3+1 = gaussianLocalizedP r := by unfold gaussianLocalizedP; omega
    have hq := (gaussian_localized_powers r).1
    unfold gaussianLocalizedGridBudget P gaussianProgramPowerBound
    rw [hq,← hp,pow_succ]
    ring

end
end NeuralGeneralization.Agnostic
