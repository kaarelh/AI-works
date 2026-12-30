module

public import Mathlib.Algebra.BigOperators.Field
public import Paulsen.Dec23.Rotation
public import Paulsen.Dec23.SamplingMoments

@[expose] public section

/-! The two normalized columns define a legal plane for either scalar field. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

theorem normalizedColumn_fixed {n d : ℕ} {P : Mat 𝕜 n}
    (hP : IsRankProjection d P) (j : Fin n) :
    P *ᵥ normalizedColumn P j = normalizedColumn P j := by
  funext i
  simp only [Matrix.mulVec, dotProduct, normalizedColumn, ← mul_div_assoc, ← Finset.sum_div]
  have h := congrArg (fun A : Mat 𝕜 n => A i j) hP.2.1
  change (∑ k, P i k * P k j) = P i j at h
  rw [h]

theorem normalizedColumn_unit {n d : ℕ} {P : Mat 𝕜 n}
    (hP : IsRankProjection d P) (j : Fin n) (hj : 0 < p P j) :
    star (normalizedColumn P j) ⬝ᵥ normalizedColumn P j = 1 := by
  calc
    _ = ((∑ i, ‖normalizedColumn P j i‖ ^ 2 : ℝ) : 𝕜) := by
      rw [RCLike.ofReal_sum]
      apply Finset.sum_congr rfl
      intro i _
      rw [Pi.star_apply, RCLike.star_def, RCLike.conj_mul, RCLike.ofReal_pow]
    _ = _ := by
      simp_rw [norm_column_sq hP]
      rw [← Finset.sum_div, hP.column_squares j, div_self hj.ne', ofReal_one]

theorem fixed_kernel_orthogonal {n d : ℕ} {P : Mat 𝕜 n}
    (hP : IsRankProjection d P) {x y : Vec 𝕜 n}
    (hx : P *ᵥ x = x) (hy : P *ᵥ y = 0) : star x ⬝ᵥ y = 0 := by
  have hsym : star x ᵥ* P = star x := by
    have h := star_mulVec P x
    rw [hP.1, hx] at h
    exact h.symm
  have hz : star x ⬝ᵥ (P *ᵥ y) = 0 := by rw [hy, dotProduct_zero]
  rwa [dotProduct_mulVec, hsym] at hz

/-- The sampled pair in Section 3.2 really defines a permissible plane.
The sampling weights only choose `j` with positive `p_j` and `l` with `p_l < 1`.
-/
def sampledPlane {n d : ℕ} {P : Mat 𝕜 n} (hP : IsRankProjection d P)
    (hdn : d ≤ n) (j l : Fin n) (hj : 0 < p P j) (hl : p P l < 1) : Plane P := by
  let x := normalizedColumn P j
  let y := normalizedColumn (1 - P) l
  have hQ := hP.complement hdn
  have hlQ : 0 < p (1 - P) l := by simpa [p_complement] using sub_pos.mpr hl
  have hx : P *ᵥ x = x := normalizedColumn_fixed hP j
  have hQy : (1 - P) *ᵥ y = y := normalizedColumn_fixed hQ l
  have hy : P *ᵥ y = 0 := by
    rw [Matrix.sub_mulVec, Matrix.one_mulVec] at hQy
    exact sub_eq_self.mp hQy
  exact ⟨x, y, hx, hy, normalizedColumn_unit hP j hj,
    normalizedColumn_unit hQ l hlQ, fixed_kernel_orthogonal hP hx hy⟩


end
end Paulsen.Dec23
