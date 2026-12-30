module

public import Paulsen.Dec23.Rectangular

@[expose] public section

/-! Appendix A. Choose the sign of each column so its real correlation is nonnegative. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {U W : Frame 𝕜 n d} {ε : ℝ}

def correlation (U W : Frame 𝕜 n d) (j : Fin d) := re ((Uᴴ * W) j j)

theorem column_distance (hU : IsParseval U) (hW : IsParseval W)
    (r s : Fin d → ℝ) (j : Fin d) :
    (∑ i, ‖(U * rd 𝕜 r) i j - (W * rd 𝕜 s) i j‖ ^ 2) =
      (r j)^2 + (s j)^2 - 2 * r j * s j * correlation U W j := by
  let A := U * rd 𝕜 r - W * rd 𝕜 s
  have ha : Aᴴ * A = (rd 𝕜 r * rd 𝕜 r - rd 𝕜 r * (Uᴴ * W) * rd 𝕜 s) -
        (rd 𝕜 s * (Wᴴ * U) * rd 𝕜 r - rd 𝕜 s * rd 𝕜 s) := by
    unfold A
    simp only [conjTranspose_sub,conjTranspose_mul,rd_star,Matrix.sub_mul,Matrix.mul_sub]
    simp only [← Matrix.mul_assoc]
    rw [Matrix.mul_assoc (rd 𝕜 r) Uᴴ U, Matrix.mul_assoc (rd 𝕜 s) Wᴴ W,hU,hW,
      Matrix.mul_one, Matrix.mul_one]
    abel
  have he : re ((Wᴴ * U) j j) = correlation U W j := by
    rw [show Wᴴ * U = (Uᴴ * W)ᴴ by rw [conjTranspose_mul,conjTranspose_conjTranspose],
      conjTranspose_apply,RCLike.star_def,conj_re]
    rfl
  change (∑ i, ‖A i j‖ ^ 2) = _
  rw [← column_energy,ha]
  simp only [rd,Matrix.sub_apply,Matrix.mul_diagonal,Matrix.diagonal_mul,diagonal_apply_eq,
    map_sub,re_ofReal_mul,re_mul_ofReal,ofReal_re,he]
  unfold correlation
  ring

theorem rd_one : rd 𝕜 (fun _ : Fin d => 1) = 1 := by
  apply Matrix.ext
  intro i j
  simp only [rd,Matrix.diagonal_apply,ofReal_one,Matrix.one_apply]

theorem column_unscaled (hU : IsParseval U) (hW : IsParseval W) (j : Fin d) :
    (∑ i, ‖U i j - W i j‖ ^ 2) = 2 - 2 * correlation U W j := by
  have h := column_distance hU hW (fun _ => 1) (fun _ => 1) j
  rw [rd_one,Matrix.mul_one,Matrix.mul_one] at h
  linarith only [h]

def columnSigns (U W : Frame 𝕜 n d) (j : Fin d) : ℝ :=
  if 0 ≤ correlation U W j then 1 else -1

theorem columnSigns_sq (U W : Frame 𝕜 n d) (j : Fin d) : columnSigns U W j ^ 2 = 1 := by
  unfold columnSigns; split <;> norm_num

theorem columnSigns_unitary (U W : Frame 𝕜 n d) :
    (rd 𝕜 (columnSigns U W))ᴴ * rd 𝕜 (columnSigns U W) = 1 := by
  rw [rd_star]
  apply Matrix.ext
  intro i j
  rw [rd,Matrix.diagonal_mul_diagonal]
  simp only [Matrix.diagonal_apply,Matrix.one_apply,← pow_two,
    ← ofReal_pow,columnSigns_sq,ofReal_one]

theorem sign_cost {σ c : ℝ} (hs : 0 ≤ σ) (hc : 0 ≤ c) (hu : c ≤ 1)
    (he : 1-ε ≤ σ^2 ∧ σ^2 ≤ 1+ε) :
    σ^2 + 1 - 2 * σ * c ≤ 2 - 2 * c + ε := by
  rcases le_total 1 σ with h|h
  · linarith only [he.2,mul_nonneg (sub_nonneg.mpr h) hc]
  · linarith only [he.1,mul_nonneg (sub_nonneg.mpr h) (show 0 ≤ σ+1-c by linarith)]

theorem normalize_comparison (hU : IsParseval U) (hW : IsParseval W) (σ : Fin d → ℝ)
    (hs : ∀ j, 0 ≤ σ j) (he : ∀ j, 1-ε ≤ σ j ^ 2 ∧ σ j ^ 2 ≤ 1+ε) :
    sqDist (U * rd 𝕜 σ) (W * rd 𝕜 (columnSigns U W)) ≤ sqDist U W + ε*d := by
  have h (j : Fin d) :
      (∑ i, ‖(U * rd 𝕜 σ) i j - (W * rd 𝕜 (columnSigns U W)) i j‖ ^ 2)
        ≤ (∑ i, ‖U i j - W i j‖ ^ 2) + ε := by
    have hc : columnSigns U W j * correlation U W j = |correlation U W j| := by
      unfold columnSigns
      split
      · rename_i h; rw [one_mul,abs_of_nonneg h]
      · rename_i h; rw [neg_one_mul,abs_of_neg (not_le.mp h)]
    have hh := column_distance hU hW (fun _ => 1) (columnSigns U W) j
    have hn := Finset.sum_nonneg (s := Finset.univ) (fun i _ =>
      sq_nonneg ‖(U * rd 𝕜 (fun _ : Fin d => 1)) i j - (W * rd 𝕜 (columnSigns U W)) i j‖)
    rw [hh,columnSigns_sq] at hn
    have hu : |correlation U W j| ≤ 1 := by linarith only [hn,hc]
    rw [column_distance hU hW, columnSigns_sq, column_unscaled hU hW, mul_assoc (2 * σ j),hc]
    linarith only [sign_cost (hs j) (abs_nonneg _) hu (he j),le_abs_self (correlation U W j)]
  have hl := Finset.sum_le_sum (s := Finset.univ) (fun j _ => h j)
  rw [Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,
    mul_comm (d : ℝ) ε] at hl
  unfold sqDist
  rw [Finset.sum_comm,Finset.sum_comm (f := fun i j => ‖U i j-W i j‖^2)]
  exact hl
end
end Paulsen.Dec23
