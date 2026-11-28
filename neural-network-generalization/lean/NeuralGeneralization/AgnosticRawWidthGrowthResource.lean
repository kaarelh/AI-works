import NeuralGeneralization.AgnosticRawWidthGrowthSchedules

/-! Growth of the architecture count and logarithmic resource in
the manuscript's Boolean and continuous width bounds. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Filter

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8900000

theorem raw_compiler_width_growth_bound {c h : ℕ} (hc : 0 < c) (hh : 0 < h)
    {D : ℝ} (hD : 0 ≤ D) :
    ∃ K ≥ (1:ℝ), ∀ {n d : ℕ}, 0 < n → (d:ℝ) ≤ D*rawSampleLog n →
      let m := rawGrowingTeacherWidth c h n
      (rawBooleanOracleWidth d m h n:ℝ) ≤ K*(rawSampleLog n)^32*((n:ℝ)+2)^((32:ℝ)/(c:ℝ)) := by
  obtain ⟨K,hK,hBase⟩ := raw_compiler_growth_base_bound hc hh hD
  refine ⟨K^32,one_le_pow₀ hK,?_⟩
  intro n d hn hd m
  let X := (n:ℝ)+2
  let L := rawSampleLog n
  have hX : 0 ≤ X := by unfold X; positivity
  have hPow := pow_le_pow_left₀ (Nat.cast_nonneg (α := ℝ) (rawCompilerGrowthBase d m h n)) (hBase hn hd) 32
  rw [show rawBooleanOracleWidth d m h n = rawCompilerGrowthBase d m h n ^ 32 from rfl,Nat.cast_pow]
  apply hPow.trans_eq
  change (K*L*X^(1/(c:ℝ)))^32 = K^32*L^32*X^((32:ℝ)/(c:ℝ))
  rw [mul_pow,mul_pow,← Real.rpow_natCast (x := X^(1/(c:ℝ))),← Real.rpow_mul hX]
  congr 2
  norm_num [div_eq_mul_inv,mul_comm]

theorem raw_compiler_oracle_count_growth (d J W h H t : ℕ) {L Y A B C : ℝ}
    (hL : 1 ≤ L) (hY : 1 ≤ Y) (hB : 0 ≤ B) (hC : 0 ≤ C)
    (hW : (W:ℝ) ≤ A*L^32*Y) (hJ : (J:ℝ) ≤ B*L) (hH : (H:ℝ) ≤ Y^2) (ht : (t:ℝ) ≤ C*L) :
    (rawSlabOracleCount d J W h H t:ℝ) ≤
      (((d:ℝ)+1)^2*(B+2)^4+((d:ℝ)+1)*((h:ℝ)+1)*(A+1)^2+2*(C+2)^2)*L^64*Y^2 := by
  have hL₀ := zero_le_one.trans hL
  have hY₀ := zero_le_one.trans hY
  have hBase : 1 ≤ L^32*Y := one_le_mul_of_one_le_of_one_le (one_le_pow₀ hL) hY
  have hW' : (W:ℝ)+1 ≤ (A+1)*(L^32*Y) := by nlinarith only [hW,hBase]
  have hJ' : (J:ℝ)+2 ≤ (B+2)*L := by nlinarith only [hJ,hL]
  have ht' : (t:ℝ)+2 ≤ (C+2)*L := by nlinarith only [ht,hL]
  have hH' : (H:ℝ)+1 ≤ 2*Y^2 := by linarith only [hH,one_le_pow₀ (n := 2) hY]
  have hA₁ : ((J:ℝ)+2)^4 ≤ (B+2)^4*(L^64*Y^2) := by
    have h := pow_le_pow_left₀ (by positivity : 0 ≤ (J:ℝ)+2) hJ' 4
    rw [mul_pow] at h
    have hp : L^4 ≤ L^64*Y^2 :=
      (pow_le_pow_right₀ hL (by decide : (4:ℕ) ≤ 64)).trans
        (le_mul_of_one_le_right (pow_nonneg hL₀ _) (one_le_pow₀ hY))
    exact h.trans (mul_le_mul_of_nonneg_left hp (by positivity))
  have hA₂ : ((W:ℝ)+1)^2 ≤ (A+1)^2*(L^64*Y^2) := by
    apply (pow_le_pow_left₀ (by positivity : 0 ≤ (W:ℝ)+1) hW' 2).trans_eq
    rw [mul_pow,mul_pow,← pow_mul L 32 2]
  have hA₃ : ((H:ℝ)+1)*((t:ℝ)+2)^2 ≤ 2*(C+2)^2*(L^64*Y^2) := by
    have hSq := pow_le_pow_left₀ (by positivity : 0 ≤ (t:ℝ)+2) ht' 2
    rw [mul_pow] at hSq
    have h := mul_le_mul hH' hSq (sq_nonneg _) (by positivity : 0 ≤ 2*Y^2)
    apply h.trans
    have he : 2*Y^2*((C+2)^2*L^2) = 2*(C+2)^2*(L^2*Y^2) := by ring
    rw [he]
    apply mul_le_mul_of_nonneg_left _ (by positivity)
    exact mul_le_mul_of_nonneg_right (pow_le_pow_right₀ hL (by decide)) (sq_nonneg _)
  have h' := add_le_add (add_le_add (mul_le_mul_of_nonneg_left hA₁ (sq_nonneg ((d:ℝ)+1)))
    (mul_le_mul_of_nonneg_left hA₂ (show 0 ≤ ((d:ℝ)+1)*((h:ℝ)+1) by positivity))) hA₃
  unfold rawSlabOracleCount
  push_cast
  exact h'.trans_eq (by ring)

theorem raw_compiler_resource_log_growth (d H W n : ℕ) {K M : ℝ}
    (hK : 1 ≤ K) (hM : 0 ≤ M) (hMn : M ≤ n) (hH : H ≤ n) (hW : W ≤ n) :
    Real.log (((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*K*(M+2)/rawWidthAccuracy n) ≤
      (Real.log (((d:ℝ)+2)*K)+11)*rawSampleLog n := by
  let X := (n:ℝ)+2
  let L := rawSampleLog n
  let A := ((d:ℝ)+2)*K
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hX : 0 < X := by unfold X; positivity
  have hA : 1 ≤ A := one_le_mul_of_one_le_of_one_le
    (by linarith only [Nat.cast_nonneg (α := ℝ) d]) hK
  have hζ : rawWidthAccuracy n = 1/X^8 := rfl
  have hW' : (W:ℝ)+2 ≤ X := by unfold X; exact add_le_add_left (Nat.cast_le.mpr hW) _
  have hH' : (H:ℝ)+2 ≤ X := by unfold X; exact add_le_add_left (Nat.cast_le.mpr hH) _
  have hM' : M+2 ≤ X := by unfold X; exact add_le_add_left hMn _
  have hP : ((H:ℝ)+2)*((W:ℝ)+2)*A*(M+2) ≤ X*X*A*X := by
    apply mul_le_mul _ hM' (by positivity) (by positivity)
    apply mul_le_mul_of_nonneg_right _ (zero_le_one.trans hA)
    exact mul_le_mul hH' hW' (by positivity) hX.le
  have hAX : ((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*K*(M+2)/rawWidthAccuracy n ≤ A*X^11 := by
    rw [hζ,div_div_eq_mul_div,div_one]
    have he : ((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*K*(M+2) =
        ((H:ℝ)+2)*((W:ℝ)+2)*A*(M+2) := by unfold A; ring
    rw [he]
    exact (mul_le_mul_of_nonneg_right hP (pow_nonneg hX.le _)).trans_eq (by ring)
  have hL₁ : Real.log (((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*K*(M+2)/rawWidthAccuracy n) ≤
      Real.log A+11*Real.log X := by
    apply (Real.log_le_log (by positivity [(rawWidthAccuracy_properties n).1]) hAX).trans_eq
    rw [Real.log_mul (zero_lt_one.trans_le hA).ne' (pow_pos hX _).ne',Real.log_pow]
    norm_num
  have ha := mul_le_mul_of_nonneg_left hL (Real.log_nonneg hA)
  have hl : Real.log X ≤ L := by unfold L rawSampleLog X; linarith
  exact hL₁.trans (by nlinarith only [ha,hl])

end
end NeuralGeneralization.Agnostic
