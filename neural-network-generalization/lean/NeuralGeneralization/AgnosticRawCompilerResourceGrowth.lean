import NeuralGeneralization.AgnosticRawWidthGrowthResource
import NeuralGeneralization.AgnosticRawSlabWidthOracle

/-! A single scalar resource calculation covers both finite-variance
and deterministic-temperature growing-width schedules. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Filter

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9200000

theorem raw_compiler_resource_growth (d h : ℕ)
    {κ α A B E : ℝ} (hκ : 1 ≤ κ) (hα : 0 < α)
    (hB : 0 ≤ B) (hE : 0 ≤ E) :
    ∃ C > (0:ℝ), ∀ {n W J H : ℕ} {M Y : ℝ}, 1 ≤ Y → 0 ≤ M → M ≤ n → H ≤ n → W ≤ n →
      let L := rawSampleLog n
      let ζ := rawWidthAccuracy n
      (W:ℝ) ≤ A*L^32*Y → (J:ℝ) ≤ B*L → (H:ℝ) ≤ Y^2 → M^2 ≤ E*(L^66*Y^2) →
      rawSlabOracleResource d J W h H (rawBooleanOraclePrecision n) κ α ζ M ≤ C*L^66*Y^2 := by
  obtain ⟨T,hT,hPrec⟩ := raw_boolean_precision_log_bound
  let K := (((d:ℝ)+1)^2*(B+2)^4+((d:ℝ)+1)*((h:ℝ)+1)*(A+1)^2+2*(T+2)^2)
  let R := (1+α⁻¹)*(B+Real.log (((d:ℝ)+2)*(κ+2))+11)
  let C := 1+K*R^2+E
  have hK : 0 ≤ K := by unfold K; positivity
  refine ⟨C,by unfold C; positivity,?_⟩
  intro n W J H M Y hY hM hMn hHn hWn L ζ hW hJ hH hMSq
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hL₀ : 0 ≤ L := zero_le_one.trans hL
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  let U := (rawSlabOracleCount d J W h H (rawBooleanOraclePrecision n):ℝ)
  let G := rawSlabOracleLog d J W H κ α ζ M
  have hU : U ≤ K*L^64*Y^2 :=
    raw_compiler_oracle_count_growth d J W h H (rawBooleanOraclePrecision n)
      hL hY hB (zero_le_one.trans hT) hW hJ hH (hPrec n)
  have hLg := raw_compiler_resource_log_growth d H W n
    (show 1 ≤ κ+2 by linarith only [hκ]) hM hMn hHn hWn
  have hG : G ≤ R*L := by
    unfold G rawSlabOracleLog
    have hBound : (J:ℝ)+Real.log (((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*(κ+2)*(M+2)/ζ) ≤
        (B+Real.log (((d:ℝ)+2)*(κ+2))+11)*L := by
      change Real.log (((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*(κ+2)*(M+2)/ζ) ≤
        (Real.log (((d:ℝ)+2)*(κ+2))+11)*L at hLg
      nlinarith only [hLg,hJ]
    unfold R
    exact (mul_le_mul_of_nonneg_left hBound (by positivity)).trans_eq (by ring)
  have hG₀ : 0 ≤ G := by
    unfold G rawSlabOracleLog
    have hOne : 1 ≤ ((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*(κ+2)*(M+2) := by
      apply one_le_mul_of_one_le_of_one_le _ (by linarith only [hM])
      apply one_le_mul_of_one_le_of_one_le _ (by linarith only [hκ])
      apply one_le_mul_of_one_le_of_one_le
      · exact one_le_mul_of_one_le_of_one_le
          (by linarith only [Nat.cast_nonneg (α := ℝ) H])
          (by linarith only [Nat.cast_nonneg (α := ℝ) W])
      · linarith only [Nat.cast_nonneg (α := ℝ) d]
    have hpos := Real.log_nonneg ((one_le_div₀ hζ).mpr (hζ₁.trans hOne))
    positivity [hpos,hα]
  have hU₀ : 0 ≤ U := Nat.cast_nonneg _
  have hGB := (pow_le_pow_left₀ hG₀ hG 2).trans_eq (mul_pow _ _ _)
  have hUG := mul_le_mul hU hGB (sq_nonneg G) (by positivity : 0 ≤ K*L^64*Y^2)
  change U*G^2+M^2 ≤ C*L^66*Y^2
  calc
    _ ≤ K*L^64*Y^2*(R^2*L^2)+E*(L^66*Y^2) := add_le_add hUG hMSq
    _ = (K*R^2+E)*(L^66*Y^2) := by ring
    _ ≤ _ := (mul_le_mul_of_nonneg_right (le_add_of_nonneg_left zero_le_one)
      (show 0 ≤ L^66*Y^2 by positivity)).trans_eq (by unfold C; ring)

theorem raw_sample_rpow_convert {n : ℕ} (hn : 0 < n) {a : ℝ} (ha : 0 ≤ a) (ha₁ : a ≤ 1) :
    ((n:ℝ)+2)^a ≤ 3*(n:ℝ)^a := by
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hn₀ : (0:ℝ) ≤ n := Nat.cast_nonneg _
  apply (Real.rpow_le_rpow (by positivity) (show (n:ℝ)+2 ≤ 3*(n:ℝ) by linarith only [hn₁]) ha).trans
  rw [Real.mul_rpow (by norm_num : (0:ℝ) ≤ 3) hn₀]
  have h := Real.rpow_le_rpow_of_exponent_le (by norm_num : (1:ℝ) ≤ 3) ha₁
  rw [Real.rpow_one] at h
  exact mul_le_mul_of_nonneg_right h (Real.rpow_nonneg hn₀ _)

end
end NeuralGeneralization.Agnostic
