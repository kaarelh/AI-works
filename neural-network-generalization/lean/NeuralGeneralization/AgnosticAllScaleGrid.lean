import NeuralGeneralization.AgnosticFiniteCover

/-! Explicit finite cube grids with approximation radius and
cardinality bounds common to every learner width. -/

namespace NeuralGeneralization.Agnostic
open Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2400000

def cubeGridMesh (L a : ℝ) : ℕ := ⌈4*L/a⌉₊

def cubeGridAmplitude (M a : ℝ) : ℕ := ⌈2*M/a⌉₊

abbrev CubeGridCover (d : ℕ) (L M a : ℝ) :=
  GridCode d (cubeGridMesh L a) (cubeGridAmplitude M a)

def cubeGridCenter {d : ℕ} {L M a : ℝ} (c : CubeGridCover d L M a) :
    (Fin d → ℝ) → ℝ := gridCenter (a/2) c

theorem cubeGridCenter_measurable {d : ℕ} {L M a : ℝ} (c : CubeGridCover d L M a) :
    Measurable (cubeGridCenter c) := gridCenter_measurable _ c

theorem cubeGridCenter_bound {d : ℕ} {L M a : ℝ} (ha : 0 < a) (hM : 0 ≤ M)
    (c : CubeGridCover d L M a) (x : Fin d → ℝ) : |cubeGridCenter c x| ≤ M+a/2 := by
  have h := gridCenter_bounded (show 0 ≤ a/2 by positivity) c x
  unfold cubeGridCenter
  apply h.trans
  have hUp := (Nat.ceil_lt_add_one (show 0 ≤ 2*M/a by positivity)).le
  have h' := mul_le_mul_of_nonneg_left hUp (show 0 ≤ a/2 by positivity)
  have he : a/2*(2*M/a+1) = M+a/2 := by field_simp
  rwa [he] at h'

theorem cubeGridCover_covers {d : ℕ} {L M a : ℝ} (hL : 0 < L) (ha : 0 < a)
    (f : (Fin d → ℝ) → ℝ) (hM : ∀ x, inCube x → |f x| ≤ M)
    (hLip : ∀ x y, inCube x → inCube y → |f x-f y| ≤ L*dist x y) :
    ∃ c : CubeGridCover d L M a, ∀ x, inCube x → |f x-cubeGridCenter c x| ≤ a := by
  let q := cubeGridMesh L a
  let B := cubeGridAmplitude M a
  have hq : 4*L/a ≤ (q:ℝ) := Nat.le_ceil _
  have hqR : 0 < (q:ℝ) := (by positivity : 0 < 4*L/a).trans_le hq
  have hq0 : 0 < q := Nat.cast_pos.mp hqR
  have hB : 2*M/a ≤ (B:ℝ) := Nat.le_ceil _
  have hM' (x : Fin d → ℝ) (hx : inCube x) : |f x| ≤ a/2*(B:ℝ) := by
    have h := (div_le_iff₀ ha).mp hB
    nlinarith only [h,hM x hx]
  obtain ⟨c,hc⟩ := cube_grid_covers (q := q) hq0 (show 0 < a/2 by positivity) hL.le f hM' hLip
  refine ⟨c,fun x hx => (hc x hx).trans ?_⟩
  have h := (div_le_iff₀ ha).mp hq
  have h' : L*(2/(q:ℝ)) ≤ a/2 := by
    rw [← mul_div_assoc]
    exact (div_le_iff₀ hqR).mpr (by nlinarith only [h])
  linarith only [h']

theorem cubeGridCover_log_card_le {d : ℕ} {L M a : ℝ}
    (hL : 1 ≤ L) (hM : 1 ≤ M) (ha : 0 < a) (ha1 : a ≤ 1) :
    Real.log (Fintype.card (CubeGridCover d L M a)) ≤ (6*L/a)^d*Real.log (7*M/a) := by
  let q := cubeGridMesh L a
  let B := cubeGridAmplitude M a
  change Real.log (Fintype.card (GridCode d q B)) ≤ _
  rw [card_gridCode,Nat.cast_pow,Real.log_pow]
  simp only [Nat.cast_pow,Nat.cast_add,Nat.cast_mul,Nat.cast_one,Nat.cast_ofNat]
  have hL' : 1 ≤ L/a := (le_div_iff₀ ha).mpr (by linarith only [hL,ha1])
  have hM' : 1 ≤ M/a := (le_div_iff₀ ha).mpr (by linarith only [hM,ha1])
  have hq : (q:ℝ)+1 ≤ 6*L/a := by
    have h := (Nat.ceil_lt_add_one (show 0 ≤ 4*L/a by positivity)).le
    change (q:ℝ) ≤ 4*L/a+1 at h
    rw [mul_div_assoc] at h ⊢
    linarith only [h,hL']
  have hB : 2*(B:ℝ)+1 ≤ 7*M/a := by
    have h := (Nat.ceil_lt_add_one (show 0 ≤ 2*M/a by positivity)).le
    change (B:ℝ) ≤ 2*M/a+1 at h
    rw [mul_div_assoc] at h ⊢
    linarith only [h,hM']
  exact mul_le_mul (pow_le_pow_left₀ (by positivity) hq d)
    (Real.log_le_log (by positivity) hB) (Real.log_nonneg (show 1 ≤ 2*(B:ℝ)+1 by linarith only [Nat.cast_nonneg (α := ℝ) B])) (by positivity)

end
end NeuralGeneralization.Agnostic
