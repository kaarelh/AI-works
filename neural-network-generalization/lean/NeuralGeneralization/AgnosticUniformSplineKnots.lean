import NeuralGeneralization.AgnosticUniformSpline

/-! A uniform spline only changes cells that contain an original knot.
Slope jumps of the spline occur next to such knots. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8500000

def HasIntervalKnots (f : ℝ → ℝ) (T : Finset ℝ) : Prop :=
  ∀ {a b : ℝ}, -1 ≤ a → a ≤ b → b ≤ 1 →
    (∀ u ∈ T, u ∉ Ioo a b) → ∃ c d : ℝ, ∀ x ∈ Icc a b, f x = c*x+d

def intervalGridActive {m : ℕ} (f : ℝ → ℝ) : Finset ℕ :=
  (Finset.range (m-1)).filter (fun j => intervalGridJump m f j ≠ 0)

private theorem cell_slope_eq_affine {m j : ℕ} (hm : 0 < m) (f : ℝ → ℝ) (c d : ℝ)
    (hL : f (intervalGridPoint m j) = c*intervalGridPoint m j+d)
    (hR : f (intervalGridPoint m (j+1)) = c*intervalGridPoint m (j+1)+d) :
    intervalGridSlope m f j = c := by
  unfold intervalGridSlope
  rw [hL,hR,interval_grid_point_succ]
  have he : c*(intervalGridPoint m j+intervalGridSpacing m)+d-(c*intervalGridPoint m j+d) =
      c*intervalGridSpacing m := by ring
  rw [he,mul_div_cancel_right₀ _ (interval_grid_spacing_pos hm).ne']

theorem interval_grid_spline_eq_on_clear_cell {m j : ℕ} (hm : 0 < m) (hj : j < m)
    {f : ℝ → ℝ} {T : Finset ℝ} (hT : HasIntervalKnots f T)
    (hClear : ∀ u ∈ T, u ∉ Ioo (intervalGridPoint m j) (intervalGridPoint m (j+1)))
    {x : ℝ} (hx : x ∈ Icc (intervalGridPoint m j) (intervalGridPoint m (j+1))) :
    intervalGridSpline m f x = f x := by
  let p := intervalGridPoint m
  have hOrd : p j ≤ p (j+1) := interval_grid_point_mono m (Nat.le_succ _)
  obtain ⟨a,b,h⟩ := hT (interval_grid_point_mem hm hj.le).1 hOrd (interval_grid_point_mem hm (by omega)).2 hClear
  have h₀ := h (p j) ⟨le_rfl,hOrd⟩
  have h₁ := h (p (j+1)) ⟨hOrd,le_rfl⟩
  have hSlope := cell_slope_eq_affine hm f a b h₀ h₁
  have hP := interval_grid_spline_difference hj f ⟨le_rfl,hOrd⟩ hx
  rw [interval_grid_spline_endpoint hm hj.le,hSlope,h₀] at hP
  rw [h x hx]
  linarith only [hP]

private theorem interval_grid_jump_eq_zero_of_clear_pair {m j : ℕ} (hm : 0 < m) (hj : j+2 ≤ m)
    {f : ℝ → ℝ} {T : Finset ℝ} (hT : HasIntervalKnots f T)
    (hClear : ∀ u ∈ T, u ∉ Ioo (intervalGridPoint m j) (intervalGridPoint m (j+2))) :
    intervalGridJump m f j = 0 := by
  let p := intervalGridPoint m
  have hL : p j ≤ p (j+1) := interval_grid_point_mono m (by omega)
  have hR : p (j+1) ≤ p (j+2) := interval_grid_point_mono m (by omega)
  obtain ⟨a,b,h⟩ := hT (interval_grid_point_mem hm (by omega : j ≤ m)).1
    (hL.trans hR) (interval_grid_point_mem hm hj).2 hClear
  have h₀ := h (p j) ⟨le_rfl,hL.trans hR⟩
  have h₁ := h (p (j+1)) ⟨hL,hR⟩
  have h₂ := h (p (j+2)) ⟨hL.trans hR,le_rfl⟩
  unfold intervalGridJump
  rw [cell_slope_eq_affine hm f a b h₁ h₂,cell_slope_eq_affine hm f a b h₀ h₁,sub_self]

private theorem interval_grid_knot_pair_card_le_two (m : ℕ) (u : ℝ)
    [DecidablePred (fun j : ℕ => u ∈ Ioo (intervalGridPoint m j) (intervalGridPoint m (j+2)))] :
    ((Finset.range (m-1)).filter (fun j => u ∈ Ioo (intervalGridPoint m j) (intervalGridPoint m (j+2)))).card ≤ 2 := by
  let B := (Finset.range (m-1)).filter (fun j => u ∈ Ioo (intervalGridPoint m j) (intervalGridPoint m (j+2)))
  let p := intervalGridPoint m
  by_cases hB : B.Nonempty
  · let j := B.min' hB
    have hj := B.min'_mem hB
    have hPair : u ∈ Ioo (p j) (p (j+2)) := (Finset.mem_filter.mp hj).2
    have hSub : B ⊆ {j,j+1} := by
      intro k hk
      have hK := B.min'_le k hk
      have hK' : j ≤ k := hK
      have hI : u ∈ Ioo (p k) (p (k+2)) := (Finset.mem_filter.mp hk).2
      have hB : k < j+2 := by
        by_contra! h
        exact (not_lt_of_ge (interval_grid_point_mono m h)) (hI.1.trans hPair.2)
      simp only [Finset.mem_insert,Finset.mem_singleton]
      omega
    exact (Finset.card_le_card hSub).trans Finset.card_le_two
  · change B.card ≤ 2
    rw [Finset.not_nonempty_iff_eq_empty.mp hB,Finset.card_empty]
    decide

theorem interval_grid_active_card {m : ℕ} (hm : 0 < m) {f : ℝ → ℝ}
    {T : Finset ℝ} (hT : HasIntervalKnots f T) :
    (intervalGridActive (m := m) f).card ≤ 2*T.card := by
  classical
  let K (u : ℝ) := (Finset.range (m-1)).filter (fun j => u ∈ Ioo (intervalGridPoint m j) (intervalGridPoint m (j+2)))
  have hSub : intervalGridActive (m := m) f ⊆ T.biUnion K := by
    intro j hj
    obtain ⟨hJ,hActive⟩ := Finset.mem_filter.mp hj
    have hJ' := Finset.mem_range.mp hJ
    have h : ∃ u ∈ T, u ∈ Ioo (intervalGridPoint m j) (intervalGridPoint m (j+2)) := by
      by_contra! h
      exact hActive (interval_grid_jump_eq_zero_of_clear_pair hm (by omega) hT h)
    obtain ⟨u,hu,hI⟩ := h
    exact Finset.mem_biUnion.mpr ⟨u,hu,Finset.mem_filter.mpr ⟨hJ,hI⟩⟩
  apply ((Finset.card_le_card hSub).trans Finset.card_biUnion_le).trans
  calc
    _ ≤ ∑ _u ∈ T, (2:ℕ) := Finset.sum_le_sum (fun u _ => interval_grid_knot_pair_card_le_two m u)
    _ = _ := by simp [Nat.mul_comm]

private theorem interval_grid_knot_cell_card_le_one (m : ℕ) (u : ℝ)
    [DecidablePred (fun j : ℕ => u ∈ Ioo (intervalGridPoint m j) (intervalGridPoint m (j+1)))] :
    ((Finset.range m).filter (fun j => u ∈ Ioo (intervalGridPoint m j) (intervalGridPoint m (j+1)))).card ≤ 1 := by
  apply Finset.card_le_one.mpr
  intro i hi j hj
  have hI := (Finset.mem_filter.mp hi).2
  have hJ := (Finset.mem_filter.mp hj).2
  rcases lt_trichotomy i j with h | h | h
  · exact False.elim <| (not_lt_of_ge (interval_grid_point_mono m (Nat.succ_le_of_lt h))) (hJ.1.trans hI.2)
  · exact h
  · exact False.elim <| (not_lt_of_ge (interval_grid_point_mono m (Nat.succ_le_of_lt h))) (hI.1.trans hJ.2)

def intervalGridMarked (m : ℕ) (T : Finset ℝ) : Finset ℕ :=
  (Finset.range m).filter (fun j => ∃ u ∈ T, u ∈ Ioo (intervalGridPoint m j) (intervalGridPoint m (j+1)))

theorem interval_grid_marked_card (m : ℕ) (T : Finset ℝ) : (intervalGridMarked m T).card ≤ T.card := by
  classical
  let K (u : ℝ) := (Finset.range m).filter (fun j => u ∈ Ioo (intervalGridPoint m j) (intervalGridPoint m (j+1)))
  have hSub : intervalGridMarked m T ⊆ T.biUnion K := by
    intro j hj
    obtain ⟨hJ,u,hu,hI⟩ := Finset.mem_filter.mp hj
    exact Finset.mem_biUnion.mpr ⟨u,hu,Finset.mem_filter.mpr ⟨hJ,hI⟩⟩
  apply ((Finset.card_le_card hSub).trans Finset.card_biUnion_le).trans
  calc
    _ ≤ ∑ _u ∈ T, (1:ℕ) := Finset.sum_le_sum (fun u _ => interval_grid_knot_cell_card_le_one m u)
    _ = _ := by simp

theorem interval_grid_spline_abs_le_one {m : ℕ} (hm : 0 < m) {f : ℝ → ℝ}
    (hB : ∀ x ∈ Icc (-1:ℝ) 1, |f x| ≤ 1) {x : ℝ} (hx : x ∈ Icc (-1:ℝ) 1) :
    |intervalGridSpline m f x| ≤ 1 := by
  obtain ⟨j,hj,hX⟩ := interval_grid_covers hm hx
  let u := (x-intervalGridPoint m j)/intervalGridSpacing m
  have hu₀ : 0 ≤ u := div_nonneg (sub_nonneg.mpr hX.1) (interval_grid_spacing_pos hm).le
  have hu₁ : u ≤ 1 := by
    apply (div_le_one₀ (interval_grid_spacing_pos hm)).2
    have h := hX.2
    rw [interval_grid_point_succ] at h
    linarith only [h]
  rw [interval_grid_spline_chord hm hj f hX]
  change |(1-u)*f (intervalGridPoint m j)+u*f (intervalGridPoint m (j+1))| ≤ _
  have h₀ := hB _ (interval_grid_point_mem hm hj.le)
  have h₁ := hB _ (interval_grid_point_mem hm (Nat.succ_le_of_lt hj))
  apply (abs_add_le _ _).trans
  rw [abs_mul,abs_mul,abs_of_nonneg (sub_nonneg.mpr hu₁),abs_of_nonneg hu₀]
  exact (add_le_add (mul_le_mul_of_nonneg_left h₀ (sub_nonneg.mpr hu₁)) (mul_le_mul_of_nonneg_left h₁ hu₀)).trans_eq
    (by ring)

end
end NeuralGeneralization.Agnostic
