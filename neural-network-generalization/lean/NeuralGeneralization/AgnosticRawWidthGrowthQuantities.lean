import NeuralGeneralization.AgnosticRawVarianceContinuousWidth

/-! Scalar schedules shared by the growing-width raw compiler
corollaries. The teacher width and quantizer precision are explicit. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8300000

def rawSampleLog (n : ℕ) : ℝ := 1+Real.log ((n:ℝ)+2)

def rawGrowingTeacherWidth (c h n : ℕ) : ℕ := ⌊(n:ℝ)^(1/((c:ℝ)*h))⌋₊

theorem raw_sample_log_ge_one (n : ℕ) : 1 ≤ rawSampleLog n := by
  unfold rawSampleLog
  apply le_add_of_nonneg_right
  apply Real.log_nonneg
  linarith only [Nat.cast_nonneg (α := ℝ) n]

theorem raw_growing_teacher_width_bound {c h n : ℕ} (hc : 0 < c) (hh : 0 < h) (hn : 0 < n) :
    let m := rawGrowingTeacherWidth c h n
    m ≤ n ∧ ((m:ℝ)+1)^h ≤ (2:ℝ)^h*((n:ℝ)+2)^(1/(c:ℝ)) := by
  intro m
  let s := 1/((c:ℝ)*h)
  have hc₀ : 0 < (c:ℝ) := Nat.cast_pos.mpr hc
  have hh₀ : 0 < (h:ℝ) := Nat.cast_pos.mpr hh
  have hc₁ : (1:ℝ) ≤ c := by exact_mod_cast hc
  have hh₁ : (1:ℝ) ≤ h := by exact_mod_cast hh
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hs : 0 < s := one_div_pos.mpr (mul_pos hc₀ hh₀)
  have hs₁ : s ≤ 1 := (div_le_one (mul_pos hc₀ hh₀)).mpr (one_le_mul_of_one_le_of_one_le hc₁ hh₁)
  have hm : (m:ℝ) ≤ (n:ℝ)^s := Nat.floor_le (Real.rpow_nonneg hn₀.le _)
  constructor
  · have he : (m:ℝ) ≤ n := hm.trans ((Real.rpow_le_rpow_of_exponent_le hn₁ hs₁).trans_eq (Real.rpow_one _))
    exact_mod_cast he
  · have hmn := hm.trans (Real.rpow_le_rpow hn₀.le (le_add_of_nonneg_right (by norm_num : 0 ≤ (2:ℝ))) hs.le)
    have hN : 1 ≤ ((n:ℝ)+2)^s := Real.one_le_rpow (by linarith only [hn₁]) hs.le
    apply (pow_le_pow_left₀ (by positivity : 0 ≤ (m:ℝ)+1)
      (show (m:ℝ)+1 ≤ 2*((n:ℝ)+2)^s by linarith only [hmn,hN]) h).trans_eq
    rw [mul_pow,← Real.rpow_natCast (x := ((n:ℝ)+2)^s),← Real.rpow_mul (by positivity : 0 ≤ (n:ℝ)+2)]
    have he : s*(h:ℝ) = 1/(c:ℝ) := by unfold s; field_simp
    rw [he]

theorem raw_bound_ceil_log {n : ℕ} {A R k : ℝ} (hA : 1 ≤ A) (hR : 1 ≤ R) (hk : 0 ≤ k)
    (hBound : R ≤ A*((n:ℝ)+2)^k) :
    ((⌈Real.log R/Real.log 2⌉₊:ℕ):ℝ) ≤ ((Real.log A+k)/Real.log 2+1)*rawSampleLog n := by
  let L := rawSampleLog n
  let X := (n:ℝ)+2
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hlog : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hX : 0 < X := by unfold X; positivity
  have hQ := (Nat.ceil_lt_add_one (div_nonneg (Real.log_nonneg hR) hlog.le)).le
  have hR' : Real.log R ≤ Real.log A+k*Real.log X := by
    apply (Real.log_le_log (zero_lt_one.trans_le hR) hBound).trans_eq
    rw [Real.log_mul (zero_lt_one.trans_le hA).ne' (Real.rpow_pos_of_pos hX _).ne',Real.log_rpow hX]
  have h := mul_le_mul_of_nonneg_left hL (Real.log_nonneg hA)
  have hk' := mul_le_mul_of_nonneg_left
    (show Real.log X ≤ L by unfold X L rawSampleLog; linarith) hk
  have hU : Real.log R ≤ (Real.log A+k)*L := by nlinarith only [hR',h,hk']
  apply hQ.trans
  have hDiv := div_le_div_of_nonneg_right hU hlog.le
  calc
    _ ≤ (Real.log A+k)*L/Real.log 2+L := add_le_add hDiv hL
    _ = _ := by ring

theorem raw_boolean_precision_log_bound :
    ∃ C ≥ (1:ℝ), ∀ n : ℕ, (rawBooleanOraclePrecision n:ℝ) ≤ C*rawSampleLog n := by
  let C := (Real.log 128+8)/Real.log 2+1
  have h := Real.log_nonneg (by norm_num : (1:ℝ) ≤ 128)
  have hlog : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hC : 1 ≤ C := le_add_of_nonneg_left (div_nonneg (by linarith only [h]) hlog.le)
  refine ⟨C,hC,?_⟩
  intro n
  let X := (n:ℝ)+2
  have hX : 1 ≤ X := by unfold X; linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hζ : rawWidthAccuracy n = 1/X^8 := rfl
  have hR : 128/rawWidthAccuracy n = 128*X^(8:ℝ) := by
    rw [hζ,div_div_eq_mul_div,div_one,Real.rpow_ofNat]
  unfold rawBooleanOraclePrecision
  rw [hR]
  exact raw_bound_ceil_log (A := 128) (k := 8) (by norm_num)
    (one_le_mul_of_one_le_of_one_le (by norm_num) (Real.one_le_rpow hX (by norm_num)))
    (by norm_num) le_rfl

theorem raw_density_grid_upper_log (d h : ℕ) (hd : 0 < d) {κ : ℝ} :
    ∃ C ≥ (1:ℝ), ∀ {m n : ℕ}, m ≤ n →
      (rawDensityGridExponent d m h κ (rawWidthAccuracy n):ℝ) ≤ C*rawSampleLog n := by
  let A := 128*max 1 κ*(d:ℝ)
  let k := (h:ℝ)+8
  let C := (Real.log A+k)/Real.log 2+1
  have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hA : 1 ≤ A := one_le_mul_of_one_le_of_one_le
    (one_le_mul_of_one_le_of_one_le (by norm_num) (le_max_left _ _)) hd₁
  have hk : 0 ≤ k := by unfold k; positivity
  have hC : 1 ≤ C := le_add_of_nonneg_left (div_nonneg (add_nonneg (Real.log_nonneg hA) hk)
    (Real.log_pos (by norm_num : (1:ℝ) < 2)).le)
  refine ⟨C,hC,?_⟩
  intro m n hm
  let X := (n:ℝ)+2
  let Y := ((m+1:ℕ):ℝ)
  have hY : 1 ≤ Y := by unfold Y; exact_mod_cast Nat.succ_pos m
  have hXY : Y ≤ X := by
    unfold X Y
    push_cast
    have hh : (m:ℝ) ≤ n := by exact_mod_cast hm
    linarith only [hh]
  have hX : 0 < X := by unfold X; positivity
  have hζ : rawWidthAccuracy n = 1/X^8 := rfl
  have h₂ : A*Y^h/rawWidthAccuracy n = A*Y^h*X^8 := by rw [hζ,div_div_eq_mul_div,div_one]
  have hR₀ : 1 ≤ A*Y^h/rawWidthAccuracy n := by
    rw [h₂]
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hA (one_le_pow₀ hY))
      (one_le_pow₀ (hY.trans hXY))
  have hR : A*Y^h/rawWidthAccuracy n ≤ A*X^k := by
    rw [h₂,show k = (h:ℝ)+(8:ℕ) by unfold k; norm_num,Real.rpow_add hX,Real.rpow_natCast,Real.rpow_natCast]
    have h := pow_le_pow_left₀ (zero_le_one.trans hY) hXY h
    exact (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left h (zero_le_one.trans hA))
      (pow_nonneg hX.le _)).trans_eq (by ring)
  exact raw_bound_ceil_log hA hR₀ hk hR

theorem raw_slab_test_count_polynomial (d h : ℕ) {m n : ℕ} (hm : m ≤ n) :
    (rawSlabTestCount d m h (rawWidthAccuracy n):ℝ) ≤
      ((h:ℝ)+10)*((n:ℝ)+2)^(8+d*h) := by
  let X := (n:ℝ)+2
  let L := rawSlabLevelCount (rawWidthAccuracy n)
  have hX : 0 ≤ X := by unfold X; positivity
  have hX₁ : 1 ≤ X := by unfold X; linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hζ : rawWidthAccuracy n = 1/X^8 := rfl
  have hL : (L:ℝ) ≤ 8*X^8+1 := by
    unfold L rawSlabLevelCount
    rw [hζ,div_div_eq_mul_div,div_one]
    exact (Nat.ceil_lt_add_one (by positivity : 0 ≤ 8*X^8)).le
  have hN : (n:ℝ) ≤ X^8 := (le_add_of_nonneg_right (by norm_num)).trans
    (le_self_pow₀ hX₁ (by decide : (8:ℕ) ≠ 0))
  have hW : (m:ℝ) ≤ X^8 := (Nat.cast_le.mpr hm).trans hN
  have hP := mul_le_mul_of_nonneg_left hW (Nat.cast_nonneg (α := ℝ) h)
  have hA : (h:ℝ)*(m:ℝ)+(L:ℝ)+1 ≤ ((h:ℝ)+10)*X^8 := by
    nlinarith only [hP,hL,one_le_pow₀ (n := 8) hX₁]
  have hM : (m:ℝ)+1 ≤ X := by unfold X; linarith [show (m:ℝ) ≤ n by exact_mod_cast hm]
  have hh := pow_le_pow_left₀ (by positivity : 0 ≤ (m:ℝ)+1) hM (d*h)
  unfold rawSlabTestCount
  push_cast
  change ((h:ℝ)*(m:ℝ)+(L:ℝ)+1)*((m:ℝ)+1)^(d*h) ≤ ((h:ℝ)+10)*X^(8+d*h)
  exact (mul_le_mul hA hh (by positivity) (by positivity)).trans_eq (by rw [pow_add]; ring)

theorem raw_slab_grid_upper_log (d h : ℕ) {κ α : ℝ} (hκ : 0 < κ) (hα : 0 < α) :
    ∃ C ≥ (1:ℝ), ∀ {m n : ℕ}, m ≤ n →
      (rawSlabGridExponent d m h κ α (rawWidthAccuracy n):ℝ) ≤ C*rawSampleLog n := by
  let B := 8*κ*((h:ℝ)+10)
  let A := 8+4*Real.sqrt d*B^(1/α)
  let k := ((16+d*h:ℕ):ℝ)/α
  let C := (Real.log A+k)/Real.log 2+1
  have hB : 0 < B := by unfold B; positivity
  have hA : 1 ≤ A := by
    unfold A
    have h : 0 ≤ 4*Real.sqrt (d:ℝ)*B^(1/α) := by positivity
    linarith only [h]
  have hk : 0 ≤ k := by unfold k; positivity
  have hC : 1 ≤ C :=
    le_add_of_nonneg_left (div_nonneg (add_nonneg (Real.log_nonneg hA) hk)
      (Real.log_pos (by norm_num : (1:ℝ) < 2)).le)
  refine ⟨C,hC,?_⟩
  intro m n hm
  let X := (n:ℝ)+2
  let U := 8*κ*(rawSlabTestCount d m h (rawWidthAccuracy n):ℝ)/rawWidthAccuracy n
  let R := max 8 (4*Real.sqrt d*U^(1/α))
  have hX : 0 ≤ X := by unfold X; positivity
  have hX₁ : 1 ≤ X := by unfold X; linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hU : 0 ≤ U := by unfold U; positivity [(rawWidthAccuracy_properties n).1.le]
  have hζ : rawWidthAccuracy n = 1/X^8 := rfl
  have hUp : U ≤ B*X^(16+d*h) := by
    unfold U
    rw [hζ,div_div_eq_mul_div,div_one]
    have hb := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left
      (raw_slab_test_count_polynomial d h hm) (show 0 ≤ 8*κ by positivity)) (pow_nonneg hX 8)
    exact hb.trans_eq (by unfold B X; rw [show 16+d*h = 8+(8+d*h) by omega,pow_add]; ring)
  have hU₁ : U^(1/α:ℝ) ≤ B^(1/α:ℝ)*X^k := by
    apply (Real.rpow_le_rpow hU hUp (by positivity)).trans_eq
    rw [Real.mul_rpow hB.le (pow_nonneg hX _),← Real.rpow_natCast (x := X),← Real.rpow_mul hX]
    unfold k
    congr 1
    congr 1
    ring
  have hR : R ≤ A*X^k := by
    have hP : 1 ≤ X^k := Real.one_le_rpow hX₁ hk
    unfold R A
    apply max_le
    · exact (le_mul_of_one_le_right (by norm_num : (0:ℝ) ≤ 8) hP).trans
        (mul_le_mul_of_nonneg_right (le_add_of_nonneg_right (by positivity)) (zero_le_one.trans hP))
    · have h := mul_le_mul_of_nonneg_left hU₁ (show 0 ≤ 4*Real.sqrt (d:ℝ) by positivity)
      exact h.trans ((by ring : 4*Real.sqrt (d:ℝ)*(B^(1/α)*X^k) =
        (4*Real.sqrt (d:ℝ)*B^(1/α))*X^k).le.trans
        (mul_le_mul_of_nonneg_right (le_add_of_nonneg_left (by norm_num)) (zero_le_one.trans hP)))
  exact raw_bound_ceil_log hA ((by norm_num : (1:ℝ) ≤ 8).trans (le_max_left _ _)) hk hR

end
end NeuralGeneralization.Agnostic
