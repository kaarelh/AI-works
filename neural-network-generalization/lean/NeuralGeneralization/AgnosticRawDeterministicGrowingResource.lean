import NeuralGeneralization.AgnosticRawCompilerResourceGrowth

/-! Compiler resources for the growing-width oracle with deterministic
temperature and a fixed sub-Gaussian label scale. -/

namespace NeuralGeneralization.Agnostic
open Filter

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8700000

def rawDeterministicGrowingTeacherWidth (r n : ℕ) : ℕ :=
  rawGrowingTeacherWidth (8*32) (r+1) n

theorem raw_boolean_oracle_resource_le_slab (d m h H n : ℕ) (K : ℝ) :
    rawBooleanOracleResource d m h H n K ≤
      rawSlabOracleResource d 0 (rawBooleanOracleWidth d m h n) h H
        (rawBooleanOraclePrecision n) 1 1 (rawWidthAccuracy n) (rawWidthLabelRange K n) := by
  let L := rawBooleanOracleLog d m h H n K
  have hL : rawSlabOracleLog d 0 (rawBooleanOracleWidth d m h n) H 1 1
      (rawWidthAccuracy n) (rawWidthLabelRange K n) = 2*L := by
    unfold L rawBooleanOracleLog rawSlabOracleLog
    rw [Nat.cast_zero,zero_add,inv_one,show (1:ℝ)+1 = 2 by norm_num,show (1:ℝ)+2 = 3 by norm_num]
  rw [rawSlabOracleResource,hL]
  unfold rawBooleanOracleResource
  change _*L^2+_ * L^2+_ ≤ _
  unfold rawBooleanOracleCount rawSlabOracleCount
  push_cast
  norm_num only [Nat.cast_zero,zero_add,show (2:ℝ)^4 = 16 by norm_num]
  let W := (rawBooleanOracleWidth d m h n:ℝ)+1
  let t := (rawBooleanOraclePrecision n:ℝ)+2
  change ((d:ℝ)+1)^2*16*L^2+(((d:ℝ)+1)*((h:ℝ)+1)*W^2+((H:ℝ)+1)*t^2)*L^2+_ ≤
    (((d:ℝ)+1)^2*16+((d:ℝ)+1)*((h:ℝ)+1)*W^2+((H:ℝ)+1)*t^2)*(2*L)^2+_
  rw [show (2*L)^2 = 4*L^2 by ring]
  apply add_le_add_left
  rw [show ((d:ℝ)+1)^2*16*L^2+(((d:ℝ)+1)*((h:ℝ)+1)*W^2+((H:ℝ)+1)*t^2)*L^2 =
      (((d:ℝ)+1)^2*16+((d:ℝ)+1)*((h:ℝ)+1)*W^2+((H:ℝ)+1)*t^2)*L^2 by ring]
  gcongr
  exact le_mul_of_one_le_left (sq_nonneg _) (by norm_num)

theorem raw_deterministic_range_growth {K : ℝ} (hK : 0 < K) :
    ∃ B > (0:ℝ), (∀ n, (rawWidthLabelRange K n)^2 ≤ B*rawSampleLog n) ∧
      ∀ᶠ n : ℕ in atTop, rawWidthLabelRange K n ≤ n := by
  let B := 1+20*K^2
  have hB : 0 < B := by unfold B; positivity
  have hBound (n : ℕ) : (rawWidthLabelRange K n)^2 ≤ B*rawSampleLog n := by
    apply (rawWidthLabelRange_sq_upper hK n).trans
    unfold B rawSampleLog
    have hL : 0 ≤ Real.log ((n:ℝ)+2) :=
      Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) n])
    nlinarith only [hL,sq_nonneg K]
  refine ⟨B,hB,hBound,?_⟩
  filter_upwards [raw_sample_log_eventually_absorbed B hB 1 (show (0:ℝ) < 1 by norm_num),
    eventually_ge_atTop (2:ℕ)] with n hn hn₂
  rw [pow_one,Real.rpow_one] at hn
  have hn₂' : (2:ℝ) ≤ n := by exact_mod_cast hn₂
  have hM : 0 ≤ rawWidthLabelRange K n := zero_le_one.trans (rawWidthLabelRange_one_le K n)
  exact (sq_le_sq₀ hM (Nat.cast_nonneg _)).mp
    ((hBound n).trans (hn.trans (by nlinarith only [hn₂',sq_nonneg ((n:ℝ)-2)])))

theorem raw_marginal_label_growing_resource (d r : ℕ) {c : ℕ} (hc : 64 < c) {K κ α A B : ℝ}
    (hK : 0 < K) (hκ : 1 ≤ κ) (hα : 0 < α) (hA : 0 ≤ A) (hB : 0 ≤ B) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {n d' J H : ℕ}, n₀ ≤ n → (d':ℝ) ≤ A*rawSampleLog n →
      (J:ℝ) ≤ B*rawSampleLog n → ((H+1:ℕ):ℝ) ≤ (n:ℝ)^((64:ℝ)/c) →
      let m := rawGrowingTeacherWidth c (r+1) n
      let W := rawBooleanOracleWidth d' m (r+1) n
      W ≤ n ∧ rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α
          (rawWidthAccuracy n) (rawWidthLabelRange K n) ≤
        C*(rawSampleLog n)^66*(n:ℝ)^((64:ℝ)/c) := by
  have hc₀ : (0:ℝ) < c := by exact_mod_cast (show 0 < c by omega)
  have hp : (0:ℝ) ≤ 64/(c:ℝ) := by positivity
  have hp₁ : (64:ℝ)/(c:ℝ) ≤ 1 := (div_le_one₀ hc₀).mpr (by exact_mod_cast hc.le)
  obtain ⟨V,hV,hWidth⟩ := raw_compiler_width_growth_bound (c := c) (h := r+1)
    (by omega) (Nat.succ_pos _) hA
  obtain ⟨n₁,hn₁,hFit⟩ := raw_growing_compiler_width_fits (c := c) (h := r+1)
    (by omega) (Nat.succ_pos _) (by
      have hh : (64:ℝ) < c := by exact_mod_cast hc
      exact (div_lt_iff₀ hc₀).mpr (by linarith only [hh])) hA
  obtain ⟨E,hE,hLabel,hLabelFit⟩ := raw_deterministic_range_growth hK
  obtain ⟨n₂,hn₂⟩ := eventually_atTop.1 hLabelFit
  obtain ⟨C,hC,hResource⟩ := raw_compiler_resource_growth d (r+1) hκ hα
    hB hE.le
  refine ⟨3*C,by positivity,max n₁ n₂,hn₁.trans (le_max_left _ _),?_⟩
  intro n d' J H hn hd' hJ hH m W
  have hn' : n₁ ≤ n := (le_max_left _ _).trans hn
  have hn₀ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₁.trans hn')
  have hn₂' : (1:ℝ) ≤ n := by exact_mod_cast hn₀
  have hN : W ≤ n := hFit hn' hd'
  let X := (n:ℝ)+2
  let Y := X^((32:ℝ)/c)
  let L := rawSampleLog n
  have hX : 0 ≤ X := by unfold X; positivity
  have hX₁ : 1 ≤ X := by unfold X; linarith only [hn₂']
  have hY : 1 ≤ Y := Real.one_le_rpow hX₁ (by positivity)
  have hYsq : Y^2 = X^((64:ℝ)/c) := by
    unfold Y
    rw [← Real.rpow_ofNat,← Real.rpow_mul hX]
    congr 1
    ring
  have hHp : H+1 ≤ n := by
    have h := Real.rpow_le_rpow_of_exponent_le hn₂' hp₁
    rw [Real.rpow_one] at h
    exact_mod_cast (hH.trans h)
  have hHy : ((H+1:ℕ):ℝ) ≤ Y^2 := by
    rw [hYsq]
    exact hH.trans (Real.rpow_le_rpow (Nat.cast_nonneg _) (le_add_of_nonneg_right
      (by norm_num : (0:ℝ) ≤ 2)) hp)
  have hM : 0 ≤ rawWidthLabelRange K n := zero_le_one.trans (rawWidthLabelRange_one_le K n)
  have hM' : (rawWidthLabelRange K n)^2 ≤ E*(L^66*Y^2) := by
    apply (hLabel n).trans
    apply mul_le_mul_of_nonneg_left _ hE.le
    have hp : L ≤ L^66 := by simpa only [pow_one] using
      (pow_le_pow_right₀ (raw_sample_log_ge_one n) (by decide : (1:ℕ) ≤ 66))
    exact hp.trans (le_mul_of_one_le_right (by positivity) (one_le_pow₀ hY))
  have hW : (W:ℝ) ≤ V*L^32*Y := hWidth hn₀ hd'
  have h := hResource hY hM (hn₂ n ((le_max_right _ _).trans hn)) hHp hN hW hJ hHy hM'
  refine ⟨hN,h.trans ?_⟩
  rw [hYsq]
  exact (mul_le_mul_of_nonneg_left (raw_sample_rpow_convert hn₀ hp hp₁) (show 0 ≤ C*L^66 by positivity)).trans_eq (by ring)

theorem raw_deterministic_growing_resource (d r : ℕ) {K κ α A B : ℝ}
    (hK : 0 < K) (hκ : 1 ≤ κ) (hα : 0 < α) (hA : 0 ≤ A) (hB : 0 ≤ B) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {n d' J H : ℕ}, n₀ ≤ n → (d':ℝ) ≤ A*rawSampleLog n →
      (J:ℝ) ≤ B*rawSampleLog n → ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/4:ℝ) →
      let m := rawDeterministicGrowingTeacherWidth r n
      let W := rawBooleanOracleWidth d' m (r+1) n
      W ≤ n ∧ rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α
          (rawWidthAccuracy n) (rawWidthLabelRange K n) ≤
        C*(rawSampleLog n)^66*(n:ℝ)^(1/4:ℝ) := by
  simpa only [rawDeterministicGrowingTeacherWidth,show (64:ℝ)/((8*32:ℕ):ℝ) = 1/4 by norm_num]
    using raw_marginal_label_growing_resource d r (c := 8*32) (by decide) hK hκ hα hA hB

end
end NeuralGeneralization.Agnostic
