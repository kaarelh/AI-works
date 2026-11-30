import NeuralGeneralization.AgnosticBoundedGridComparison
import NeuralGeneralization.AgnosticBoundedResourceLog
import NeuralGeneralization.AgnosticRawVarianceCostResources

/-! The actual bounded-readout comparison laws use the width-only
resource at proof range one. -/

namespace NeuralGeneralization.Agnostic
noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9500000

theorem rawBoundedBooleanMarkerBudget_le (d S r s t : ℕ) :
    rawBoundedBooleanMarkerBudget d S r s t ≤ 2*rawBooleanMarkerBudget d S r s t := by
  have hc : 1 ≤ rawBooleanCoreDepth r := by unfold rawBooleanCoreDepth; omega
  have hcc : rawBooleanCoreDepth r+1 ≤ 2*rawBooleanCoreDepth r := by omega
  have hD : rawBoundedBooleanDepth r s ≤ 2*rawBooleanLearnerDepth r s := by
    unfold rawBoundedBooleanDepth rawBooleanLearnerDepth rawBooleanCoreDepth
    omega
  have hA := Nat.mul_le_mul_right ((S+1)*(S+2)) hcc
  have hP := Nat.mul_le_mul hD (Nat.mul_le_mul
    (show t+1 ≤ t+2 by omega) (show t+2 ≤ t+3 by omega))
  have hF : (S+1)*(d+1) ≤ 2*((S+1)*(d+1)) := by omega
  have hLast : t+2 ≤ 2*(t+3) := by omega
  calc
    _ ≤ 2*((S+1)*(d+1))+(2*rawBooleanCoreDepth r)*((S+1)*(S+2))+
        (2*rawBooleanLearnerDepth r s)*((t+2)*(t+3))+2*(t+3) :=
      Nat.add_le_add (Nat.add_le_add (Nat.add_le_add hF hA) hP) hLast
    _ = _ := by unfold rawBooleanMarkerBudget; ring

theorem rawBoundedGridMarkerBudget_le (d J S r s t : ℕ) :
    rawBoundedGridMarkerBudget d J S r s t ≤ 2*rawSlabMarkerBudget d J S r s t := by
  let w := d*(J+1)
  let A := w*(d+1)+2*J*w*(w+1)+(S+1)*(S+2)
  change A+rawBoundedBooleanMarkerBudget (d*J) S r s t ≤ 2*(A+rawBooleanMarkerBudget (d*J) S r s t)
  have h := rawBoundedBooleanMarkerBudget_le (d*J) S r s t
  omega

theorem bounded_readout_marker_cost_le {Q U Λ L c : ℝ}
    (hQ : Q ≤ 32*U) (hU : 0 ≤ U) (hΛ : 0 ≤ Λ) (hΛ' : Λ ≤ c*L)
    (hL : Real.log 2 ≤ L) (hc : 0 ≤ c) :
    3*Q*Λ ≤ 2*(48*c/Real.log 2+18)*(U*L^2+1) := by
  have h := rawQuantized_marker_cost_le (Q := Q) (U := 2*U) (M := 1)
    (by linarith only [hQ]) (by positivity) hΛ hΛ' hL hc
  have hcopy : 0 ≤ 48*c/Real.log 2+18 := by positivity [Real.log_pos (by norm_num : (1:ℝ) < 2)]
  have hz : 0 ≤ 18*(1:ℝ)^2 := by positivity
  calc
    _ ≤ 3*Q*Λ+18*(1:ℝ)^2 := le_add_of_nonneg_right hz
    _ ≤ _ := h
    _ ≤ _ := by nlinarith only [hcopy]

theorem raw_bounded_grid_compiler_cost_le_resource (C : SharedRawWindowConstants) {ν θ : ℝ}
    (hν : 1 < ν) (hθ₁ : θ ≤ 1) :
    ∃ c > (0:ℝ), ∀ {d J m r H n : ℕ}, 0 < d → 0 < J →
      2*J+32*(r+2)+3 ≤ H+1 → ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α →
      let ζ := rawWidthAccuracy n
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      let ρ := rawSlabGridStripRadius d J κ α ζ
      ρ ≤ 1/4 →
      let t := booleanCompilerPrecision ζ
      let S := rawSlabCompilerSize d J m (r+1) t
      let s := H-(2*J+1+rawBooleanCoreDepth r)
      let τ := rawQuantizerScale J ρ
      let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
      3*(rawBoundedGridMarkerBudget d J S r s t:ℝ)*
        boundedReadoutWindowLog C ν θ d (rawQuantizedProxySize S τ k) t (rawQuantizedProxyTolerance τ ζ) ≤
        c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α ζ 1 := by
  obtain ⟨c,hc,hLog⟩ := bounded_quantized_window_log_le_resources C hν hθ₁
  let k₀ := 2*(48*(6*c)/Real.log 2+18)
  have h₂ := Real.log_pos (by norm_num : (1:ℝ) < 2)
  refine ⟨k₀,by unfold k₀; positivity,?_⟩
  intro d J m r H n hd hJ hH κ α hκ hα ζ W ρ hρ₁ t S s τ k
  let S' := rawQuantizedProxySize S τ k
  let ζ' := rawQuantizedProxyTolerance τ ζ
  let Λ := boundedReadoutWindowLog C ν θ d S' t ζ'
  let L := rawSlabOracleLog d J W (H+1) κ α ζ 1
  let U := rawSlabOracleCount d J W (r+1) (H+1) (rawBooleanOraclePrecision n)
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hρ : 0 < ρ := by unfold ρ rawSlabGridStripRadius; positivity
  have hS : S+1 ≤ W := rawSlabCompilerSize_le_width d J m (r+1) n hJ (Nat.succ_pos r)
  have hSA : d*(J+1) ≤ S+1 := (le_max_right _ _).trans (Nat.le_succ _)
  have hs : rawQuantizedDepth J (rawBooleanLearnerDepth r s)+1 = H := by
    unfold s rawQuantizedDepth rawBooleanLearnerDepth rawBooleanCoreDepth
    omega
  have hCount : (rawBoundedGridMarkerBudget d J S r s t:ℝ) ≤ 32*(U:ℝ) := by
    have h := rawSlabMarkerBudget_le_oracleCount d J S r s t W (rawBooleanOraclePrecision n) hS hSA
      (rawBooleanOraclePrecision_ge n)
    have he : rawSlabOracleCount d J W (r+1) (rawQuantizedDepth J (rawBooleanLearnerDepth r s)+1)
        (rawBooleanOraclePrecision n) ≤ U := by
      rw [hs]
      unfold U rawSlabOracleCount
      gcongr
      omega
    have hh := (rawBoundedGridMarkerBudget_le d J S r s t).trans (Nat.mul_le_mul_left _ (h.trans
      (Nat.mul_le_mul_left _ he)))
    rw [← Nat.mul_assoc] at hh
    exact_mod_cast hh
  obtain ⟨hL,hLX⟩ := rawSlab_resource_log_bounds (J := J) (H := H+1) hd ((Nat.le_succ S).trans hS)
    hκ hα hζ hζ₁ (by norm_num : (0:ℝ) ≤ 1)
  have hΛ' : Λ ≤ (6*c)*L := by
    change Real.log (rawQuantizedResourceArgument d S J ζ 1 ρ) ≤ 6*L at hLX
    exact ((hLog d S J hζ hζ₁ hρ hρ₁).trans
      (mul_le_mul_of_nonneg_left hLX hc.le)).trans_eq (by ac_rfl)
  have hΛ : 0 ≤ Λ := bounded_readout_window_log_nonnegative C d S' t
    (lt_min hζ (by unfold τ rawQuantizerScale; positivity)) ((min_le_left _ _).trans hζ₁)
  simpa only [rawSlabOracleResource,one_pow] using
    (bounded_readout_marker_cost_le hCount (Nat.cast_nonneg _) hΛ hΛ' hL (by positivity))

theorem raw_bounded_boolean_compiler_cost_le_resource (C : SharedRawWindowConstants) {ν θ : ℝ}
    (hν : 1 < ν) (hθ₁ : θ ≤ 1) :
    ∃ c > (0:ℝ), ∀ {d m r H n : ℕ}, 32*(r+2) ≤ H+1 →
      let ζ := rawWidthAccuracy n
      let W := rawBooleanOracleWidth d m (r+1) n
      let t := booleanCompilerPrecision ζ
      let S := binaryCompilerBudget d m (r+1) t
      let s := H-rawBooleanCoreDepth r
      3*(rawBoundedBooleanMarkerBudget d S r s t:ℝ)*boundedReadoutWindowLog C ν θ d S t ζ ≤
        c*rawSlabOracleResource d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n) 1 1 ζ 1 := by
  obtain ⟨c,hc,hLog⟩ := bounded_readout_window_log_le_resources C hν hθ₁
  let k₀ := 2*(48*c/Real.log 2+18)
  have h₂ := Real.log_pos (by norm_num : (1:ℝ) < 2)
  refine ⟨k₀,by unfold k₀; positivity,?_⟩
  intro d m r H n hH ζ W t S s
  let Λ := boundedReadoutWindowLog C ν θ d S t ζ
  let L := rawSlabOracleLog d 0 W (H+1) 1 1 ζ 1
  let U := rawSlabOracleCount d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n)
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hs : rawBooleanLearnerDepth r s+1 = H := by
    unfold s rawBooleanLearnerDepth rawBooleanCoreDepth
    omega
  have hSW : S+1 ≤ W := (binaryCompilerBudget_power d m (r+1) t (Nat.succ_pos r)).trans
    (Nat.pow_le_pow_right (by omega : 0 < 4*((d+1)*(m+1)^(r+1))+t+2) (by decide))
  have hCount : (rawBoundedBooleanMarkerBudget d S r s t:ℝ) ≤ 32*(U:ℝ) := by
    have h := rawBooleanMarkerBudget_le_oracleCount d m r s n
    change rawBooleanMarkerBudget d S r s t ≤
      15*rawBooleanOracleCount d m (r+1) (rawBooleanLearnerDepth r s+1) n at h
    rw [hs] at h
    have he : rawBooleanOracleCount d m (r+1) H n ≤ U := by
      change rawBooleanOracleCount d m (r+1) H n ≤
        (d+1)^2*(0+2)^4+((d+1)*(r+1+1)*(W+1)^2)+(H+1+1)*(rawBooleanOraclePrecision n+2)^2
      let a := (d+1)^2*(0+2)^4
      let b := (d+1)*(r+1+1)*(W+1)^2
      let c := (H+1+1)*(rawBooleanOraclePrecision n+2)^2
      change b+(H+1)*(rawBooleanOraclePrecision n+2)^2 ≤ a+b+c
      have hh : (H+1)*(rawBooleanOraclePrecision n+2)^2 ≤ c := by unfold c; gcongr; omega
      omega
    have he' := (Nat.mul_le_mul (by decide : 15 ≤ 16) he)
    have hh := (rawBoundedBooleanMarkerBudget_le d S r s t).trans (Nat.mul_le_mul_left _ (h.trans he'))
    rw [← Nat.mul_assoc] at hh
    exact_mod_cast hh
  have hA : 2 ≤ rawCountingResourceArgument d S ζ 1 :=
    (rawCountingResourceArgument_bounds d S hζ hζ₁ (by norm_num : (0:ℝ) ≤ 1)).1
  let A := ((H+1:ℕ):ℝ)+2
  let F := A*((W:ℝ)+2)*((d:ℝ)+2)*3*((1:ℝ)+2)/ζ
  have hRes : rawCountingResourceArgument d S ζ 1 ≤ F := by
    unfold rawCountingResourceArgument F
    apply div_le_div_of_nonneg_right _ hζ.le
    have hW : (S:ℝ)+2 ≤ (W:ℝ)+2 :=
      add_le_add_left (Nat.cast_le.mpr ((Nat.le_succ S).trans hSW)) _
    have hA₁ : 1 ≤ A*3 := by unfold A; linarith only [Nat.cast_nonneg (α := ℝ) (H+1)]
    have hd₀ : 0 ≤ (d:ℝ)+2 := add_nonneg (Nat.cast_nonneg _) (by norm_num)
    have hM₂ : 0 ≤ (1:ℝ)+2 := by norm_num
    let P := ((d:ℝ)+2)*((W:ℝ)+2)*((1:ℝ)+2)
    have he : ((d:ℝ)+2)*((S:ℝ)+2)*((1:ℝ)+2) ≤ P :=
      mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hW hd₀) hM₂
    have hP : 0 ≤ P := mul_nonneg (mul_nonneg hd₀ (add_nonneg (Nat.cast_nonneg _) (by norm_num))) hM₂
    have hRP : P ≤ A*((W:ℝ)+2)*((d:ℝ)+2)*3*((1:ℝ)+2) := by
      calc
        P ≤ A*3*P := le_mul_of_one_le_left hP hA₁
        _ = _ := by unfold P; ring
    exact he.trans hRP
  have hF : Real.log (rawCountingResourceArgument d S ζ 1) ≤ Real.log F :=
    Real.log_le_log ((by norm_num : (0:ℝ) < 2).trans_le hA) hRes
  have hLg : Real.log 2 ≤ Real.log F := Real.log_le_log (by norm_num) (hA.trans hRes)
  have hLA : Real.log F ≤ L := by
    have h := le_mul_of_one_le_left (h₂.le.trans hLg) (by norm_num : (1:ℝ) ≤ 2)
    unfold L rawSlabOracleLog F A
    rw [Nat.cast_zero,zero_add,inv_one,show (1:ℝ)+1 = 2 by norm_num,show (1:ℝ)+2 = 3 by norm_num]
    simpa only [F,A,show (1:ℝ)+2 = 3 by norm_num] using h
  have hΛ' : Λ ≤ c*L := (hLog d S hζ le_rfl hζ₁).trans (mul_le_mul_of_nonneg_left (hF.trans hLA) hc.le)
  have hΛ : 0 ≤ Λ := bounded_readout_window_log_nonnegative C d S t hζ hζ₁
  simpa only [rawSlabOracleResource,one_pow] using
    (bounded_readout_marker_cost_le hCount (Nat.cast_nonneg _) hΛ hΛ' (hLg.trans hLA) hc.le)


end
end NeuralGeneralization.Agnostic
