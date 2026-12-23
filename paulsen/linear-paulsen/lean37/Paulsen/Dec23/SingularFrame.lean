module

public import Paulsen.Dec23.FrameBasic

@[expose] public section

/-! A right singular basis and the energy of its columns. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
open scoped ComplexOrder

def rd (𝕜 : Type*) [RCLike 𝕜] (v : Fin d → ℝ) : Mat 𝕜 d :=
  diagonal (fun k => (v k : 𝕜))

theorem rd_star (v : Fin d → ℝ) : (rd 𝕜 v)ᴴ = rd 𝕜 v := by
  apply Matrix.ext
  intro i j
  by_cases h : i = j
  · subst j; simp [rd, RCLike.star_def]
  · simp [rd, h, Ne.symm h]

theorem rd_trace (v : Fin d → ℝ) : re ((rd 𝕜 v).trace) = ∑ j, v j := by
  simp [rd, Matrix.trace, map_sum]

theorem right_column_energy {Y : Frame 𝕜 n d} {v : Fin d → ℝ}
    (h : Yᴴ * Y = rd 𝕜 v) (j : Fin d) : (∑ i, ‖Y i j‖ ^ 2) = v j := by
  rw [← column_energy, h, rd, diagonal_apply_eq, ofReal_re]

theorem singular_basis (X : Frame 𝕜 n d) :
    ∃ (V : Mat 𝕜 d) (v : Fin d → ℝ), Vᴴ * V = 1 ∧ V * Vᴴ = 1 ∧
      (X * V)ᴴ * (X * V) = rd 𝕜 v := by
  have h := (Matrix.posSemidef_conjTranspose_mul_self X).isHermitian
  let V : Mat 𝕜 d := h.eigenvectorUnitary
  have ht : Vᴴ * V = 1 := Unitary.coe_star_mul_self h.eigenvectorUnitary
  have hv : V * Vᴴ = 1 := Unitary.coe_mul_star_self h.eigenvectorUnitary
  have hdec : Xᴴ * X = V * rd 𝕜 h.eigenvalues * Vᴴ := by
    conv_lhs => rw [h.spectral_theorem]
    rw [Unitary.conjStarAlgAut_apply]
    rfl
  refine ⟨V, h.eigenvalues, ht, hv, ?_⟩
  calc
    _ = Vᴴ * (Xᴴ * X) * V := by rw [conjTranspose_mul]; simp only [Matrix.mul_assoc]
    _ = _ := by
      conv_lhs => rw [hdec]
      simp only [← Matrix.mul_assoc, ht, Matrix.one_mul]
      rw [Matrix.mul_assoc, ht, Matrix.mul_one]

theorem right_scale_sq (Y : Frame 𝕜 n d) (v : Fin d → ℝ) (i : Fin n) (j : Fin d) :
    ‖(Y * rd 𝕜 v) i j‖ ^ 2 = ‖Y i j‖ ^ 2 * v j ^ 2 := by
  rw [rd, Matrix.mul_diagonal, norm_mul, norm_ofReal, mul_pow, sq_abs]

end
end Paulsen.Dec23
