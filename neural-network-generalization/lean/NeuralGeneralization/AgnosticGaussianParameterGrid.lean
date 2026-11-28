import NeuralGeneralization.AgnosticFiniteCover

/-! A grid on the scalar parameter box. Grid points remain inside the box,
so perturbation estimates apply with the same bounds as at the original point. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3000000

def gaussianParameterMesh (B ε : ℝ) : ℕ := ⌈2*B/ε⌉₊

abbrev GaussianParameterCodes (J : Type*) (B ε : ℝ) := J → Fin (gaussianParameterMesh B ε+1)

def gaussianParameterGrid {J : Type*} {B ε : ℝ} (a : GaussianParameterCodes J B ε) (j : J) : ℝ :=
  B*(2*((a j).val:ℝ)/(gaussianParameterMesh B ε:ℝ)-1)

theorem gaussian_parameter_grid_bound {J : Type*} {B ε : ℝ} (hB : 0 < B) (hε : 0 < ε)
    (a : GaussianParameterCodes J B ε) (j : J) :
    |gaussianParameterGrid a j| ≤ B := by
  have hQ : 2*B/ε ≤ (gaussianParameterMesh B ε:ℝ) := Nat.le_ceil _
  have hQ' : 0 < (gaussianParameterMesh B ε:ℝ) := (by positivity : 0 < 2*B/ε).trans_le hQ
  let u : InputGrid 1 (gaussianParameterMesh B ε) := fun _ => a j
  have h := inputGridPoint_inCube (Nat.cast_pos.mp hQ') u (0 : Fin 1)
  change |2*((a j).val:ℝ)/(gaussianParameterMesh B ε:ℝ)-1| ≤ 1 at h
  unfold gaussianParameterGrid
  rw [abs_mul,abs_of_pos hB]
  exact mul_le_of_le_one_right hB.le h

theorem gaussian_parameter_grid_covers {J : Type*} {B ε : ℝ} (hB : 0 < B) (hε : 0 < ε)
    (a : J → ℝ) (hA : ∀ j, |a j| ≤ B) :
    ∃ c : GaussianParameterCodes J B ε, ∀ j, |a j-gaussianParameterGrid c j| ≤ ε := by
  let q := gaussianParameterMesh B ε
  have hQ : 2*B/ε ≤ (q:ℝ) := Nat.le_ceil _
  have hQ' : 0 < (q:ℝ) := (by positivity : 0 < 2*B/ε).trans_le hQ
  let u (j : J) : Fin 1 → ℝ := fun _ => a j/B
  let c (j : J) : Fin (q+1) := inputGridIndex q (u j) 0
  refine ⟨c,?_⟩
  intro j
  have hu : inCube (u j) := by
    intro i
    change |a j/B| ≤ 1
    rw [abs_div,abs_of_pos hB]
    exact (div_le_one hB).2 (hA j)
  have hD := (dist_pi_le_iff (show 0 ≤ 2/(q:ℝ) by positivity)).mp
    (inputGridPoint_distance (Nat.cast_pos.mp hQ') (u j) hu) 0
  rw [Real.dist_eq] at hD
  change |a j/B-(2*((c j).val:ℝ)/(q:ℝ)-1)| ≤ _ at hD
  have he : a j-gaussianParameterGrid c j = B*(a j/B-(2*((c j).val:ℝ)/(q:ℝ)-1)) := by
    change a j-B*(2*((c j).val:ℝ)/(q:ℝ)-1) = _
    field_simp [hB.ne',hQ'.ne']
  rw [he,abs_mul,abs_of_pos hB]
  apply (mul_le_mul_of_nonneg_left hD hB.le).trans
  rw [← mul_div_assoc]
  apply (div_le_iff₀ hQ').mpr
  rw [mul_comm B 2,mul_comm ε]
  exact (div_le_iff₀ hε).mp hQ

theorem gaussian_parameter_grid_log_card {J : Type*} [Fintype J] [DecidableEq J]
    {B ε : ℝ} (hB : 0 < B) (hε : 0 < ε) (hεB : ε ≤ B) :
    Real.log (Fintype.card (GaussianParameterCodes J B ε)) ≤
      (Fintype.card J:ℝ)*Real.log (4*B/ε) := by
  classical
  let q := gaussianParameterMesh B ε
  change Real.log (Fintype.card (J → Fin (q+1))) ≤ _
  rw [Fintype.card_fun,Fintype.card_fin,Nat.cast_pow,Real.log_pow]
  apply mul_le_mul_of_nonneg_left _ (Nat.cast_nonneg _)
  apply Real.log_le_log (by positivity)
  have h := (Nat.ceil_lt_add_one (show 0 ≤ 2*B/ε by positivity)).le
  change (q:ℝ) ≤ 2*B/ε+1 at h
  have hOne : 1 ≤ B/ε := (le_div_iff₀ hε).2 (by simpa using hεB)
  push_cast
  rw [mul_div_assoc] at h ⊢
  linarith only [h,hOne]

end
end NeuralGeneralization.Agnostic
