import NeuralGeneralization.AgnosticBoundedReadoutGrowingResource

/-! The original input grids contribute logarithmic factors for
arbitrary compiler-eligible teacher widths. -/

namespace NeuralGeneralization.Agnostic
noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6000000

def boundedReadoutRateLog (J m H n : ℕ) : ℝ :=
  rawSampleLog n+(J:ℝ)+Real.log ((m:ℝ)+2)+Real.log ((H:ℝ)+3)

theorem raw_width_accuracy_antitone : Antitone rawWidthAccuracy := by
  intro m n h
  unfold rawWidthAccuracy
  have hm : 0 < (m:ℝ)+2 := by positivity
  have hmn := add_le_add_left (Nat.cast_le.mpr h : (m:ℝ) ≤ n) 2
  apply div_le_div_of_nonneg_left zero_le_one (pow_pos hm _)
  exact pow_le_pow_left₀ hm.le hmn 8

theorem raw_density_grid_width_log (d h : ℕ) (hd : 0 < d) {K : ℝ} :
    ∃ C ≥ (1:ℝ), ∀ m n : ℕ,
      (rawDensityGridExponent d m h K (rawWidthAccuracy n):ℝ) ≤ C*rawSampleLog (n+m) := by
  obtain ⟨C,hC,hLog⟩ := raw_density_grid_upper_log d h hd (κ := K)
  refine ⟨C,hC,?_⟩
  intro m n
  have hAcc := raw_width_accuracy_antitone (Nat.le_add_right n m)
  have hJ : rawDensityGridExponent d m h K (rawWidthAccuracy n) ≤
      rawDensityGridExponent d m h K (rawWidthAccuracy (n+m)) := by
    unfold rawDensityGridExponent
    apply Nat.ceil_mono
    apply div_le_div_of_nonneg_right _ (Real.log_pos (by norm_num)).le
    have hA : 0 < 128*max 1 K*(d:ℝ)*((m+1:ℕ):ℝ)^h := by
      positivity [lt_of_lt_of_le zero_lt_one (le_max_left 1 K)]
    have hn := (rawWidthAccuracy_properties n).1
    exact Real.log_le_log (div_pos hA hn)
      (div_le_div_of_nonneg_left hA.le (rawWidthAccuracy_properties (n+m)).1 hAcc)
  exact (Nat.cast_le.mpr hJ).trans (hLog (Nat.le_add_left m n))

theorem raw_slab_grid_width_log (d h : ℕ) {K α : ℝ} (hK : 0 < K) (hα : 0 < α) :
    ∃ C ≥ (1:ℝ), ∀ m n : ℕ,
      (rawSlabGridExponent d m h K α (rawWidthAccuracy n):ℝ) ≤ C*rawSampleLog (n+m) := by
  obtain ⟨C,hC,hLog⟩ := raw_slab_grid_upper_log d h hK hα
  refine ⟨C,hC,?_⟩
  intro m n
  have hAcc := raw_width_accuracy_antitone (Nat.le_add_right n m)
  have hζ := (rawWidthAccuracy_properties n).1
  have hε := (rawWidthAccuracy_properties (n+m)).1
  have hF : rawSlabTestCount d m h (rawWidthAccuracy n) ≤
      rawSlabTestCount d m h (rawWidthAccuracy (n+m)) := by
    unfold rawSlabTestCount rawSlabLevelCount
    have hh := Nat.ceil_mono (div_le_div_of_nonneg_left (by norm_num : (0:ℝ) ≤ 8) hε hAcc)
    exact Nat.mul_le_mul_right _ (Nat.add_le_add_right (Nat.add_le_add_left hh _) _)
  have hF' : (rawSlabTestCount d m h (rawWidthAccuracy n):ℝ) ≤
      (rawSlabTestCount d m h (rawWidthAccuracy (n+m)):ℝ) := Nat.cast_le.mpr hF
  have hU : 8*K*(rawSlabTestCount d m h (rawWidthAccuracy n):ℝ)/rawWidthAccuracy n ≤
      8*K*(rawSlabTestCount d m h (rawWidthAccuracy (n+m)):ℝ)/rawWidthAccuracy (n+m) := by
    exact (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hF' (by positivity)) hζ.le).trans
      (div_le_div_of_nonneg_left (by positivity) hε hAcc)
  have hJ : rawSlabGridExponent d m h K α (rawWidthAccuracy n) ≤
      rawSlabGridExponent d m h K α (rawWidthAccuracy (n+m)) := by
    unfold rawSlabGridExponent
    apply Nat.ceil_mono
    apply div_le_div_of_nonneg_right _ (Real.log_pos (by norm_num)).le
    apply Real.log_le_log ((by norm_num : (0:ℝ) < 8).trans_le (le_max_left _ _))
    apply max_le_max le_rfl
    exact mul_le_mul_of_nonneg_left (Real.rpow_le_rpow (by positivity) hU (by positivity)) (by positivity)
  exact (Nat.cast_le.mpr hJ).trans (hLog (Nat.le_add_left m n))

theorem bounded_readout_rate_log_le {J m H n : ℕ} {C : ℝ} (hC : 0 ≤ C)
    (hJ : (J:ℝ) ≤ C*rawSampleLog (n+m)) :
    boundedReadoutRateLog J m H n ≤ (C+3)*rawSampleLog (n+m+H+1) := by
  let L := rawSampleLog (n+m+H+1)
  have hlog (i j : ℕ) (h : i ≤ j) : Real.log ((i:ℝ)+2) ≤ Real.log ((j:ℝ)+2) :=
    Real.log_le_log (by positivity) (add_le_add_left (Nat.cast_le.mpr h) 2)
  have hn : rawSampleLog n ≤ L := add_le_add_right (hlog _ _ (by omega)) 1
  have hmₙ : rawSampleLog (n+m) ≤ L := add_le_add_right (hlog _ _ (by omega)) 1
  have hh := hlog (H+1) (n+m+H+1) (by omega)
  have hhm := hlog m (n+m+H+1) (by omega)
  have hH : Real.log ((H:ℝ)+3) ≤ L := by
    unfold L rawSampleLog
    have h : ((H+1:ℕ):ℝ)+2 = (H:ℝ)+3 := by push_cast; ring
    rw [h] at hh
    linarith only [hh]
  have hm : Real.log ((m:ℝ)+2) ≤ L := by unfold L rawSampleLog; linarith only [hhm]
  have h' := hJ.trans (mul_le_mul_of_nonneg_left hmₙ hC)
  change rawSampleLog n+(J:ℝ)+Real.log ((m:ℝ)+2)+Real.log ((H:ℝ)+3) ≤ (C+3)*L
  nlinarith only [hn,hm,hH,h']

end
end NeuralGeneralization.Agnostic
