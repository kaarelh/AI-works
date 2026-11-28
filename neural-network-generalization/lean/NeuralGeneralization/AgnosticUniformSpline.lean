import NeuralGeneralization.AgnosticShallowReluPath

/-! Uniform linear interpolation on the interval. Grid cells and adjacent
cell pairs identify which errors and slope jumps can arise from old knots. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7400000

def intervalGridPoint (m j : ℕ) : ℝ := 2*(j:ℝ)/(m:ℝ)-1

def intervalGridSpacing (m : ℕ) : ℝ := 2/(m:ℝ)

theorem interval_grid_spacing_pos {m : ℕ} (hm : 0 < m) : 0 < intervalGridSpacing m := by
  have h : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  unfold intervalGridSpacing
  positivity

theorem interval_grid_point_zero (m : ℕ) : intervalGridPoint m 0 = -1 := by
  simp [intervalGridPoint]

theorem interval_grid_point_final {m : ℕ} (hm : 0 < m) : intervalGridPoint m m = 1 := by
  have h : (m:ℝ) ≠ 0 := Nat.cast_ne_zero.mpr hm.ne'
  unfold intervalGridPoint
  field_simp
  ring

theorem interval_grid_point_mono (m : ℕ) : Monotone (intervalGridPoint m) := by
  intro j k h
  unfold intervalGridPoint
  exact sub_le_sub_right
    (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left (Nat.cast_le.mpr h) (by norm_num))
      (Nat.cast_nonneg _)) _

theorem interval_grid_point_succ (m j : ℕ) :
    intervalGridPoint m (j+1) = intervalGridPoint m j+intervalGridSpacing m := by
  unfold intervalGridPoint intervalGridSpacing
  rw [Nat.cast_succ]
  ring

theorem interval_grid_point_mem {m j : ℕ} (hm : 0 < m) (hj : j ≤ m) :
    intervalGridPoint m j ∈ Icc (-1:ℝ) 1 := by
  have h₁ := interval_grid_point_mono m (Nat.zero_le j)
  have h₂ := interval_grid_point_mono m hj
  rw [interval_grid_point_zero] at h₁
  rw [interval_grid_point_final hm] at h₂
  exact ⟨h₁,h₂⟩

theorem interval_grid_covers {m : ℕ} (hm : 0 < m) {x : ℝ} (hx : x ∈ Icc (-1:ℝ) 1) :
    ∃ j : ℕ, j < m ∧ x ∈ Icc (intervalGridPoint m j) (intervalGridPoint m (j+1)) := by
  let p := intervalGridPoint m
  have h₁ : p 0 ≤ x := (interval_grid_point_zero m).le.trans hx.1
  have h₂ : x ≤ p m := hx.2.trans (interval_grid_point_final hm).symm.le
  have hCover (k : ℕ) (hk : 0 < k) (hxk : x ≤ p k) :
      ∃ j : ℕ, j < k ∧ x ∈ Icc (p j) (p (j+1)) := by
    induction k with
    | zero => omega
    | succ k ih =>
      by_cases h : p k ≤ x
      · exact ⟨k,Nat.lt_succ_self _,h,hxk⟩
      have hk' : 0 < k := by
        by_contra! he
        have hz : k = 0 := Nat.eq_zero_of_le_zero he
        exact h (hz.symm ▸ h₁)
      obtain ⟨j,hj,hX⟩ := ih hk' (le_of_not_ge h)
      exact ⟨j,hj.trans (Nat.lt_succ_self _),hX⟩
  exact hCover m hm h₂

def intervalGridSlope (m : ℕ) (f : ℝ → ℝ) (j : ℕ) : ℝ :=
  (f (intervalGridPoint m (j+1))-f (intervalGridPoint m j))/intervalGridSpacing m

def intervalGridJump (m : ℕ) (f : ℝ → ℝ) (j : ℕ) : ℝ :=
  intervalGridSlope m f (j+1)-intervalGridSlope m f j

def intervalGridSpline (m : ℕ) (f : ℝ → ℝ) (x : ℝ) : ℝ :=
  f (intervalGridPoint m 0)+intervalGridSlope m f 0*BatchTwoActivation.relu (x-intervalGridPoint m 0)+
    ∑ j ∈ Finset.range (m-1),intervalGridJump m f j*BatchTwoActivation.relu (x-intervalGridPoint m (j+1))

theorem continuous_intervalGridSpline (m : ℕ) (f : ℝ → ℝ) : Continuous (intervalGridSpline m f) := by
  unfold intervalGridSpline BatchTwoActivation.relu
  fun_prop

private theorem interval_grid_slope_telescope (m : ℕ) (f : ℝ → ℝ) (k : ℕ) :
    (∑ j ∈ Finset.range k,intervalGridJump m f j) =
      intervalGridSlope m f k-intervalGridSlope m f 0 := by
  induction k with
  | zero => simp
  | succ k ih => rw [Finset.sum_range_succ,ih,intervalGridJump]; ring

theorem interval_grid_spline_difference {m k : ℕ} (hk : k < m) (f : ℝ → ℝ)
    {x y : ℝ} (hx : x ∈ Icc (intervalGridPoint m k) (intervalGridPoint m (k+1)))
    (hy : y ∈ Icc (intervalGridPoint m k) (intervalGridPoint m (k+1))) :
    intervalGridSpline m f y-intervalGridSpline m f x = intervalGridSlope m f k*(y-x) := by
  let p := intervalGridPoint m
  let s := intervalGridSlope m f
  let r := intervalGridJump m f
  let A (j : ℕ) (z : ℝ) := BatchTwoActivation.relu (z-p (j+1))
  have hX : p 0 ≤ x := (interval_grid_point_mono m (Nat.zero_le k)).trans hx.1
  have hY : p 0 ≤ y := (interval_grid_point_mono m (Nat.zero_le k)).trans hy.1
  have hAll (j : ℕ) : A j y-A j x = if j < k then y-x else 0 := by
    unfold A BatchTwoActivation.relu
    split_ifs with h
    · have hJ := interval_grid_point_mono m (Nat.succ_le_of_lt h)
      rw [max_eq_right (sub_nonneg.mpr (hJ.trans hy.1)),max_eq_right (sub_nonneg.mpr (hJ.trans hx.1))]
      ring
    · have hJ := interval_grid_point_mono m (Nat.succ_le_succ (le_of_not_gt h))
      rw [max_eq_left (sub_nonpos.mpr (hy.2.trans hJ)),max_eq_left (sub_nonpos.mpr (hx.2.trans hJ)),sub_self]
  have hRange : (Finset.range (m-1)).filter (fun j => j < k) = Finset.range k := by
    ext j
    simp only [Finset.mem_filter,Finset.mem_range]
    omega
  have he : (∑ j ∈ Finset.range (m-1),r j*A j y)-(∑ j ∈ Finset.range (m-1),r j*A j x) =
      (s k-s 0)*(y-x) := by
    rw [← Finset.sum_sub_distrib]
    simp_rw [← mul_sub,hAll,mul_ite,mul_zero]
    rw [← Finset.sum_filter,hRange,← Finset.sum_mul]
    exact congrArg (fun b : ℝ => b*(y-x)) (interval_grid_slope_telescope m f k)
  unfold intervalGridSpline
  rw [show BatchTwoActivation.relu (y-intervalGridPoint m 0) = y-p 0 from max_eq_right (sub_nonneg.mpr hY),
    show BatchTwoActivation.relu (x-intervalGridPoint m 0) = x-p 0 from max_eq_right (sub_nonneg.mpr hX)]
  change (f (p 0)+s 0*(y-p 0)+∑ j ∈ Finset.range (m-1),r j*A j y)-
    (f (p 0)+s 0*(x-p 0)+∑ j ∈ Finset.range (m-1),r j*A j x) = _
  linarith only [he]

theorem interval_grid_spline_endpoint {m k : ℕ} (hm : 0 < m) (hk : k ≤ m) (f : ℝ → ℝ) :
    intervalGridSpline m f (intervalGridPoint m k) = f (intervalGridPoint m k) := by
  let p := intervalGridPoint m
  induction k with
  | zero =>
    have hT (j : ℕ) : BatchTwoActivation.relu (p 0-p (j+1)) = 0 :=
      max_eq_left (sub_nonpos.mpr (interval_grid_point_mono m (Nat.zero_le _)))
    unfold intervalGridSpline
    change f (p 0)+intervalGridSlope m f 0*BatchTwoActivation.relu (p 0-p 0)+
      ∑ j ∈ Finset.range (m-1),intervalGridJump m f j*BatchTwoActivation.relu (p 0-p (j+1)) = _
    simp only [hT,mul_zero,Finset.sum_const_zero,add_zero,sub_self,show BatchTwoActivation.relu 0 = 0 by
      unfold BatchTwoActivation.relu; norm_num]
    rfl
  | succ k ih =>
    have hOrd := interval_grid_point_mono m (Nat.le_succ k)
    have h := interval_grid_spline_difference (Nat.lt_of_succ_le hk) f
      ⟨le_rfl,hOrd⟩ ⟨hOrd,le_rfl⟩
    rw [ih (Nat.le_of_succ_le hk),intervalGridSlope,interval_grid_point_succ m k] at h
    have hD := interval_grid_spacing_pos hm
    have he : (intervalGridPoint m k+intervalGridSpacing m)-intervalGridPoint m k =
        intervalGridSpacing m := add_sub_cancel_left _ _
    rw [he,div_mul_cancel₀ _ hD.ne'] at h
    rw [interval_grid_point_succ m k]
    linarith only [h]

theorem interval_grid_spline_chord {m j : ℕ} (hm : 0 < m) (hj : j < m) (f : ℝ → ℝ) {x : ℝ}
    (hx : x ∈ Icc (intervalGridPoint m j) (intervalGridPoint m (j+1))) :
    let u := (x-intervalGridPoint m j)/intervalGridSpacing m
    intervalGridSpline m f x = (1-u)*f (intervalGridPoint m j)+u*f (intervalGridPoint m (j+1)) := by
  intro u
  have h := interval_grid_spline_difference hj f ⟨le_rfl,interval_grid_point_mono m (Nat.le_succ _)⟩ hx
  rw [interval_grid_spline_endpoint hm hj.le,intervalGridSlope] at h
  calc
    _ = f (intervalGridPoint m j)+
        (f (intervalGridPoint m (j+1))-f (intervalGridPoint m j))/intervalGridSpacing m*
          (x-intervalGridPoint m j) := by linarith only [h]
    _ = _ := by unfold u; ring

end
end NeuralGeneralization.Agnostic
