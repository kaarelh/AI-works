import NeuralGeneralization.AgnosticRawWidthGrowthQuantities
import Mathlib.Analysis.SpecialFunctions.Pow.Asymptotics

/-! The growing reference widths fit inside the paper's prescribed
learner width once powers of logarithms are absorbed. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Filter

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8600000

def rawCompilerGrowthBase (d m h n : ℕ) : ℕ :=
  4*((d+1)*(m+1)^h)+booleanCompilerPrecision (rawWidthAccuracy n)+2

theorem raw_compiler_growth_base_bound {c h : ℕ} (hc : 0 < c) (hh : 0 < h)
    {D : ℝ} (hD : 0 ≤ D) :
    ∃ K ≥ (1:ℝ), ∀ {n d : ℕ}, 0 < n → (d:ℝ) ≤ D*rawSampleLog n →
      let m := rawGrowingTeacherWidth c h n
      (rawCompilerGrowthBase d m h n:ℝ) ≤ K*rawSampleLog n*((n:ℝ)+2)^(1/(c:ℝ)) := by
  obtain ⟨T,hT,hPrec⟩ := raw_boolean_precision_log_bound
  let K := 4*(D+1)*(2:ℝ)^h+T+2
  have hK : 1 ≤ K := by
    unfold K
    have h : 0 ≤ 4*(D+1)*(2:ℝ)^h := by positivity
    linarith only [h,hT]
  refine ⟨K,hK,?_⟩
  intro n d hn hd m
  let L := rawSampleLog n
  let X := (n:ℝ)+2
  let a := 1/(c:ℝ)
  have hA : 0 ≤ a := by unfold a; positivity
  have hX : 1 ≤ X := by unfold X; linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hXa : 1 ≤ X^a := Real.one_le_rpow hX hA
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hd' : (d:ℝ)+1 ≤ (D+1)*L := by change (d:ℝ) ≤ D*L at hd; nlinarith only [hd,hL]
  have hm : ((m:ℝ)+1)^h ≤ (2:ℝ)^h*X^a := (raw_growing_teacher_width_bound hc hh hn).2
  have ht := Nat.cast_le.mpr (rawBooleanOraclePrecision_ge n) |>.trans (hPrec n)
  have hT' : (booleanCompilerPrecision (rawWidthAccuracy n):ℝ)+2 ≤ (T+2)*L := by
    change (booleanCompilerPrecision (rawWidthAccuracy n):ℝ) ≤ T*L at ht
    nlinarith only [ht,hL]
  have hU := mul_le_mul_of_nonneg_left (mul_le_mul hd' hm (pow_nonneg (by positivity) _)
    (mul_nonneg (by positivity) (zero_le_one.trans hL))) (show 0 ≤ (4:ℝ) by norm_num)
  have hT₀ : 0 ≤ (T+2)*L := by positivity [zero_le_one.trans hT,zero_le_one.trans hL]
  have hV := hT'.trans (le_mul_of_one_le_right hT₀ hXa)
  unfold rawCompilerGrowthBase
  push_cast
  have heq : 4*((D+1)*L*((2:ℝ)^h*X^a))+(T+2)*L*X^a = K*L*X^a := by unfold K; ring
  rw [add_assoc]
  exact (add_le_add hU hV).trans_eq heq

theorem raw_sample_log_eventually_absorbed (K : ℝ) (hK : 0 < K) (k : ℕ) {δ : ℝ} (hδ : 0 < δ) :
    ∀ᶠ n : ℕ in atTop, K*(rawSampleLog n)^k ≤ ((n:ℝ)+2)^δ := by
  have h₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  let A := 1+(Real.log 2)⁻¹
  have hA : 0 < A := by unfold A; positivity
  let C := K*A^k
  have hC : 0 < C := mul_pos hK (pow_pos hA _)
  have h := (isLittleO_log_rpow_rpow_atTop (k:ℝ) hδ).bound (one_div_pos.mpr hC)
  have hX : Tendsto (fun n : ℕ => (n:ℝ)+2) atTop atTop :=
    tendsto_atTop_add_const_right _ 2 tendsto_natCast_atTop_atTop
  filter_upwards [hX.eventually h] with n hn
  let X := (n:ℝ)+2
  have hX₀ : 0 < X := by unfold X; positivity
  have hL : Real.log 2 ≤ Real.log X := Real.log_le_log (by norm_num) (le_add_of_nonneg_left (Nat.cast_nonneg _))
  have hL₀ : 0 ≤ Real.log X := h₂.le.trans hL
  have hG : rawSampleLog n ≤ A*Real.log X := by
    have hOne := (one_le_div₀ h₂).mpr hL
    unfold A rawSampleLog
    change 1+Real.log X ≤ (1+(Real.log 2)⁻¹)*Real.log X
    rw [add_mul,one_mul,inv_mul_eq_div]
    linarith only [hOne]
  change ‖(Real.log X)^(k:ℝ)‖ ≤ (1/C)*‖X^δ‖ at hn
  rw [Real.rpow_natCast,Real.norm_of_nonneg (pow_nonneg hL₀ _),
    Real.norm_of_nonneg (Real.rpow_nonneg hX₀.le _)] at hn
  have hP := pow_le_pow_left₀ (zero_le_one.trans (raw_sample_log_ge_one n)) hG k
  rw [mul_pow] at hP
  apply (mul_le_mul_of_nonneg_left hP hK.le).trans
  rw [← mul_assoc]
  change C*(Real.log X)^k ≤ X^δ
  have hR := mul_le_mul_of_nonneg_left hn hC.le
  exact hR.trans_eq (by field_simp)

theorem raw_growing_compiler_width_fits {c h : ℕ} (hc : 0 < c) (hh : 0 < h)
    (hs : (32:ℝ)/(c:ℝ) < 1/2) {D : ℝ} (hD : 0 ≤ D) :
    ∃ n₀ : ℕ, 2 ≤ n₀ ∧ ∀ {n d : ℕ}, n₀ ≤ n → (d:ℝ) ≤ D*rawSampleLog n →
      rawBooleanOracleWidth d (rawGrowingTeacherWidth c h n) h n ≤ n := by
  obtain ⟨K,hK,hBase⟩ := raw_compiler_growth_base_bound hc hh hD
  let δ := 1/2-(32:ℝ)/(c:ℝ)
  have hδ : 0 < δ := sub_pos.mpr hs
  obtain ⟨n₀,hn₀⟩ := eventually_atTop.1
    (raw_sample_log_eventually_absorbed (K^32) (pow_pos (zero_lt_one.trans_le hK) _) 32 hδ)
  refine ⟨max 2 n₀,le_max_left _ _,?_⟩
  intro n d hn hd
  have hn' : 2 ≤ n := (le_max_left _ _).trans hn
  have hn₀' : 0 < n := (by decide : (0:ℕ) < 2).trans_le hn'
  let X := (n:ℝ)+2
  let L := rawSampleLog n
  let m := rawGrowingTeacherWidth c h n
  have hX : 0 < X := by unfold X; positivity
  have hB := hBase hn₀' hd
  have hPow := pow_le_pow_left₀ (Nat.cast_nonneg (α := ℝ) (rawCompilerGrowthBase d m h n)) hB 32
  have hP : (rawBooleanOracleWidth d m h n:ℝ) ≤ K^32*L^32*X^((32:ℝ)/(c:ℝ)) := by
    rw [show rawBooleanOracleWidth d m h n = (rawCompilerGrowthBase d m h n)^32 from rfl,Nat.cast_pow]
    apply hPow.trans_eq
    change (K*L*X^(1/(c:ℝ)))^32 = _
    rw [mul_pow,mul_pow,← Real.rpow_natCast (x := X^(1/(c:ℝ))),← Real.rpow_mul hX.le]
    congr 2
    norm_num [div_eq_mul_inv,mul_comm]
  have hL := hn₀ n ((le_max_right _ _).trans hn)
  have hW := hP.trans (mul_le_mul_of_nonneg_right hL (Real.rpow_nonneg hX.le _))
  rw [← Real.rpow_add hX,show δ+32/(c:ℝ) = 1/2 by unfold δ; ring,← Real.sqrt_eq_rpow] at hW
  have hZ : Real.sqrt X ≤ n := by
    apply (sq_le_sq₀ (Real.sqrt_nonneg _) (Nat.cast_nonneg _)).mp
    rw [Real.sq_sqrt hX.le]
    have hN : (2:ℝ) ≤ n := by exact_mod_cast hn'
    unfold X
    nlinarith only [mul_nonneg (show 0 ≤ (n:ℝ)-2 by linarith only [hN])
      (show 0 ≤ (n:ℝ)+1 by positivity)]
  exact_mod_cast (hW.trans hZ)

end
end NeuralGeneralization.Agnostic
