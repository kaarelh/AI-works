import NeuralGeneralization.AgnosticRawVarianceContinuousWidth
import NeuralGeneralization.AgnosticRawSlabWidthOracle

/-! A common resource controls the compiler law's relative entropy
for an arbitrary comparison range. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8900000

theorem raw_grid_compiler_cost_le_resource (C : SharedRawWindowConstants) {ν θ : ℝ}
    (hν : 1 < ν) (hθ₁ : θ ≤ 1) :
    ∃ c > (0:ℝ), ∀ {d J m r H n : ℕ}, 0 < d → 0 < J →
      2*J+32*(r+2)+3 ≤ H+1 → ∀ {κ α M : ℝ}, 1 ≤ κ → 0 < α → 0 ≤ M →
      let ζ := rawWidthAccuracy n
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      let ρ := rawSlabGridStripRadius d J κ α ζ
      ρ ≤ 1/4 →
      rawGridCompilerCost C ν θ d J m r H n ρ M ≤
        c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α ζ M := by
  obtain ⟨c,hc,hLog⟩ := rawQuantizedWindowLog_le_log_resources C hν hθ₁
  let k₀ := 48*(6*c)/Real.log 2+18
  have h₂ := Real.log_pos (by norm_num : (1:ℝ) < 2)
  refine ⟨k₀,by unfold k₀; positivity,?_⟩
  intro d J m r H n hd hJ hH κ α M hκ hα hM ζ W ρ hρ₁
  let t := booleanCompilerPrecision ζ
  let S := rawSlabCompilerSize d J m (r+1) t
  let s := H-(2*J+1+(rawBooleanCoreDepth r-1))
  let τ := rawQuantizerScale J ρ
  let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
  let S' := rawQuantizedProxySize S τ k
  let ζ' := rawQuantizedProxyTolerance τ ζ
  let Λ := rawCountingWindowLog C ν θ d S' ζ' M
  let L := rawSlabOracleLog d J W (H+1) κ α ζ M
  let U := rawSlabOracleCount d J W (r+1) (H+1) (rawBooleanOraclePrecision n)
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hρ : 0 < ρ := by unfold ρ rawSlabGridStripRadius; positivity
  have hS : S+1 ≤ W := rawSlabCompilerSize_le_width d J m (r+1) n hJ (Nat.succ_pos r)
  have hSA : d*(J+1) ≤ S+1 := (le_max_right _ _).trans (Nat.le_succ _)
  have hs : rawQuantizedDepth J (rawBooleanLearnerDepth r s) = H := by
    unfold s rawQuantizedDepth rawBooleanLearnerDepth rawBooleanCoreDepth
    omega
  have hCount : (rawSlabMarkerBudget d J S r s t:ℝ) ≤ 16*(U:ℝ) := by
    have h := rawSlabMarkerBudget_le_oracleCount d J S r s t W (rawBooleanOraclePrecision n) hS hSA
      (rawBooleanOraclePrecision_ge n)
    rw [hs] at h
    exact_mod_cast h
  obtain ⟨hL,hLX⟩ := rawSlab_resource_log_bounds (J := J) (H := H+1) hd ((Nat.le_succ S).trans hS)
    hκ hα hζ hζ₁ hM
  have hΛ' : Λ ≤ (6*c)*L := by
    change Real.log (rawQuantizedResourceArgument d S J ζ M ρ) ≤ 6*L at hLX
    exact ((hLog d S J hζ hζ₁ hM hρ hρ₁).trans
      (mul_le_mul_of_nonneg_left hLX hc.le)).trans_eq (by ac_rfl)
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S'
    (lt_min hζ (by unfold τ rawQuantizerScale; positivity)) ((min_le_left _ _).trans hζ₁) hM).1
  exact rawQuantized_marker_cost_le hCount (Nat.cast_nonneg _) hΛ hΛ' hL (by positivity)

theorem raw_boolean_compiler_cost_le_resource (C : SharedRawWindowConstants) {ν θ : ℝ}
    (hν : 1 < ν) (hθ₁ : θ ≤ 1) :
    ∃ c > (0:ℝ), ∀ {d m r H n : ℕ} {M : ℝ}, 0 ≤ M → 32*(r+2) ≤ H+1 →
      let ζ := rawWidthAccuracy n
      let W := rawBooleanOracleWidth d m (r+1) n
      rawBooleanCompilerCost C ν θ d m r H n M ≤
        c*rawSlabOracleResource d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n) 1 1 ζ M := by
  obtain ⟨c,hc,hLog⟩ := rawCountingWindowLog_le_log_resources C hν hθ₁
  let k₀ := 48*c/Real.log 2+18
  have h₂ := Real.log_pos (by norm_num : (1:ℝ) < 2)
  refine ⟨k₀,by unfold k₀; positivity,?_⟩
  intro d m r H n M hM hH ζ W
  let t := booleanCompilerPrecision ζ
  let S := binaryCompilerBudget d m (r+1) t
  let s := H-(rawBooleanCoreDepth r-1)
  let Λ := rawCountingWindowLog C ν θ d S ζ M
  let L := rawSlabOracleLog d 0 W (H+1) 1 1 ζ M
  let U := rawSlabOracleCount d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n)
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hs : rawBooleanLearnerDepth r s = H := by
    unfold s rawBooleanLearnerDepth rawBooleanCoreDepth
    omega
  have hSW : S+1 ≤ W := (binaryCompilerBudget_power d m (r+1) t (Nat.succ_pos r)).trans
    (Nat.pow_le_pow_right (by omega : 0 < 4*((d+1)*(m+1)^(r+1))+t+2) (by decide))
  have hCount : (rawBooleanMarkerBudget d S r s t:ℝ) ≤ 16*(U:ℝ) := by
    have h := rawBooleanMarkerBudget_le_oracleCount d m r s n
    rw [hs] at h
    have he : rawBooleanOracleCount d m (r+1) (H+1) n ≤ U := by
      change rawBooleanOracleCount d m (r+1) (H+1) n ≤
        (d+1)^2*(0+2)^4+((d+1)*(r+1+1)*(W+1)^2)+(H+1+1)*(rawBooleanOraclePrecision n+2)^2
      let a := (d+1)^2*(0+2)^4
      let b := (d+1)*(r+1+1)*(W+1)^2
      let c := (H+1+1)*(rawBooleanOraclePrecision n+2)^2
      change b+c ≤ a+b+c
      exact Nat.add_le_add_right (Nat.le_add_left b a) c
    have he' := (Nat.mul_le_mul (by decide : 15 ≤ 16) he)
    exact_mod_cast h.trans he'
  have hA : 2 ≤ rawCountingResourceArgument d S ζ M :=
    (rawCountingResourceArgument_bounds d S hζ hζ₁ hM).1
  let A := ((H+1:ℕ):ℝ)+2
  let F := A*((W:ℝ)+2)*((d:ℝ)+2)*3*(M+2)/ζ
  have hRes : rawCountingResourceArgument d S ζ M ≤ F := by
    unfold rawCountingResourceArgument F
    apply div_le_div_of_nonneg_right _ hζ.le
    have hW : (S:ℝ)+2 ≤ (W:ℝ)+2 :=
      add_le_add_left (Nat.cast_le.mpr ((Nat.le_succ S).trans hSW)) _
    have hA₁ : 1 ≤ A*3 := by unfold A; linarith only [Nat.cast_nonneg (α := ℝ) (H+1)]
    have hd₀ : 0 ≤ (d:ℝ)+2 := add_nonneg (Nat.cast_nonneg _) (by norm_num)
    have hM₂ : 0 ≤ M+2 := add_nonneg hM (by norm_num)
    let P := ((d:ℝ)+2)*((W:ℝ)+2)*(M+2)
    have he : ((d:ℝ)+2)*((S:ℝ)+2)*(M+2) ≤ P :=
      mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hW hd₀) hM₂
    have hP : 0 ≤ P := mul_nonneg (mul_nonneg hd₀ (add_nonneg (Nat.cast_nonneg _) (by norm_num))) hM₂
    have hRP : P ≤ A*((W:ℝ)+2)*((d:ℝ)+2)*3*(M+2) := by
      calc
        P ≤ A*3*P := le_mul_of_one_le_left hP hA₁
        _ = _ := by unfold P; ring
    exact he.trans hRP
  have hF : Real.log (rawCountingResourceArgument d S ζ M) ≤ Real.log F :=
    Real.log_le_log ((by norm_num : (0:ℝ) < 2).trans_le hA) hRes
  have hLg : Real.log 2 ≤ Real.log F := Real.log_le_log (by norm_num) (hA.trans hRes)
  have hLA : Real.log F ≤ L := by
    have h := le_mul_of_one_le_left (h₂.le.trans hLg) (by norm_num : (1:ℝ) ≤ 2)
    unfold L rawSlabOracleLog F A
    rw [Nat.cast_zero,zero_add,inv_one,show (1:ℝ)+1 = 2 by norm_num,show (1:ℝ)+2 = 3 by norm_num]
    exact h
  have hΛ' : Λ ≤ c*L := (hLog d S hζ hζ₁ hM).trans (mul_le_mul_of_nonneg_left (hF.trans hLA) hc.le)
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S hζ hζ₁ hM).1
  exact rawQuantized_marker_cost_le hCount (Nat.cast_nonneg _) hΛ hΛ' (hLg.trans hLA) hc.le


theorem raw_grid_variance_cost_le_resource (C : SharedRawWindowConstants) {ν θ : ℝ}
    (hν : 1 < ν) (hθ₁ : θ ≤ 1) :
    ∃ c > (0:ℝ), ∀ {d J m r H n : ℕ}, 0 < d → 0 < J → 0 < n →
      2*J+32*(r+2)+3 ≤ H+1 → ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α →
      let ζ := rawWidthAccuracy n
      let M := rawFiniteVarianceLabelRange n
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      let ρ := rawSlabGridStripRadius d J κ α ζ
      ρ ≤ 1/4 →
      rawGridVarianceCost C ν θ d J m r H n ρ ≤
        c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α ζ M := by
  obtain ⟨c,hc,h⟩ := raw_grid_compiler_cost_le_resource C hν hθ₁
  refine ⟨c,hc,?_⟩
  intro d J m r H n hd hJ hn hH κ α hκ hα ζ M W ρ hρ
  exact h hd hJ hH hκ hα (zero_le_one.trans (raw_finite_variance_range_le hn).1) hρ

theorem raw_boolean_variance_cost_le_resource (C : SharedRawWindowConstants) {ν θ : ℝ}
    (hν : 1 < ν) (hθ₁ : θ ≤ 1) :
    ∃ c > (0:ℝ), ∀ {d m r H n : ℕ}, 0 < n → 32*(r+2) ≤ H+1 →
      let ζ := rawWidthAccuracy n
      let M := rawFiniteVarianceLabelRange n
      let W := rawBooleanOracleWidth d m (r+1) n
      rawBooleanVarianceCost C ν θ d m r H n ≤
        c*rawSlabOracleResource d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n) 1 1 ζ M := by
  obtain ⟨c,hc,h⟩ := raw_boolean_compiler_cost_le_resource C hν hθ₁
  refine ⟨c,hc,?_⟩
  intro d m r H n hn hH ζ M W
  exact h (zero_le_one.trans (raw_finite_variance_range_le hn).1) hH

end
end NeuralGeneralization.Agnostic
