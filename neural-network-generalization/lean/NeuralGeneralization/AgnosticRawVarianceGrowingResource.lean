import NeuralGeneralization.AgnosticRawCompilerResourceGrowth
import NeuralGeneralization.AgnosticRawVarianceGrowthRate

/-! Uniformly in the prescribed learner width, the growing reference
class has the stated entropy order and fits inside width n. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Filter

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9300000

theorem raw_variance_growing_resource (d r : ℕ) {κ α A B : ℝ}
    (hκ : 1 ≤ κ) (hα : 0 < α) (hA : 0 ≤ A) (hB : 0 ≤ B) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {n d' J H : ℕ}, n₀ ≤ n → (d':ℝ) ≤ A*rawSampleLog n →
      (J:ℝ) ≤ B*rawSampleLog n → ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/36:ℝ) →
      let m := rawVarianceGrowingTeacherWidth r n
      let W := rawBooleanOracleWidth d' m (r+1) n
      W ≤ n ∧ rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α
          (rawWidthAccuracy n) (rawFiniteVarianceLabelRange n) ≤
        C*(rawSampleLog n)^66*(n:ℝ)^(1/12:ℝ) := by
  obtain ⟨K,hK,hWidth⟩ := raw_compiler_width_growth_bound (c := 24*32) (h := r+1)
    (by decide) (Nat.succ_pos _) hA
  obtain ⟨n₀,hn₀,hFit⟩ := raw_growing_compiler_width_fits (c := 24*32) (h := r+1)
    (by decide) (Nat.succ_pos _) (by norm_num) hA
  obtain ⟨C,hC,hResource⟩ := raw_compiler_resource_growth d (r+1) hκ hα
    hB (E := 1) zero_le_one
  refine ⟨3*C,by positivity,n₀,hn₀,?_⟩
  intro n d' J H hn hd' hJ hH m W
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn)
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn'
  have hn₀' : (0:ℝ) ≤ n := Nat.cast_nonneg _
  have hN : W ≤ n := hFit hn hd'
  let X := (n:ℝ)+2
  let Y := X^(1/24:ℝ)
  let L := rawSampleLog n
  have hX : 0 ≤ X := by unfold X; positivity
  have hX₁ : 1 ≤ X := by unfold X; linarith only [hn₁]
  have hY : 1 ≤ Y := Real.one_le_rpow hX₁ (by norm_num)
  have hYsq : Y^2 = X^(1/12:ℝ) := by
    unfold Y
    rw [← Real.rpow_ofNat,← Real.rpow_mul hX]
    norm_num
  have hHp : (H+1) ≤ n := by
    have h := Real.rpow_le_rpow_of_exponent_le hn₁ (by norm_num : (1/36:ℝ) ≤ 1)
    rw [Real.rpow_one] at h
    exact_mod_cast (hH.trans h)
  have hHy : ((H+1:ℕ):ℝ) ≤ Y^2 := by
    rw [hYsq]
    exact (hH.trans (Real.rpow_le_rpow_of_exponent_le hn₁ (by norm_num))).trans
      (Real.rpow_le_rpow hn₀' (le_add_of_nonneg_right (by norm_num : (0:ℝ) ≤ 2)) (by norm_num))
  have hM := raw_finite_variance_range_le hn'
  have hM₀ : 0 ≤ rawFiniteVarianceLabelRange n := zero_le_one.trans hM.1
  have hM' : (rawFiniteVarianceLabelRange n)^2 ≤ 1*(L^66*Y^2) := by
    rw [raw_finite_variance_label_cap_sq hn',one_mul,hYsq]
    have h := Real.rpow_le_rpow hn₀' (le_add_of_nonneg_right (by norm_num : (0:ℝ) ≤ 2))
      (show (0:ℝ) ≤ 1/12 by norm_num)
    exact h.trans (le_mul_of_one_le_left (Real.rpow_nonneg hX _) (one_le_pow₀ (raw_sample_log_ge_one n)))
  have hW : (W:ℝ) ≤ K*L^32*Y := by
    have h := hWidth hn' hd'
    change (W:ℝ) ≤ K*L^32*X^((32:ℝ)/((24*32:ℕ):ℝ)) at h
    rw [show (32:ℝ)/((24*32:ℕ):ℝ) = 1/24 by norm_num] at h
    exact h
  have h := hResource hY hM₀ hM.2 hHp hN hW hJ hHy hM'
  refine ⟨hN,h.trans ?_⟩
  rw [hYsq]
  exact (mul_le_mul_of_nonneg_left (raw_sample_rpow_convert hn' (by norm_num : (0:ℝ) ≤ 1/12)
    (by norm_num : (1/12:ℝ) ≤ 1)) (show 0 ≤ C*L^66 by positivity)).trans_eq (by ring)

end
end NeuralGeneralization.Agnostic
