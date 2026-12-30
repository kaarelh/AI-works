module

public import Paulsen.Dec23.MassBounds

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P : Mat 𝕜 n}

/-- The one-sided square from the auxiliary draw in §4.2, before dividing by pᵢ. -/
def upRow (b : Target n d) (P : Mat 𝕜 n) (i : Fin n) :=
  ∑ j, ‖P i j‖ ^ 2 * max (weight b P j - weight b P i) 0 ^ 2

namespace SamplingData
variable (S : SamplingData b P)
include S

theorem symmetry_half :
    ∑ i, upRow b P i = gradient b P / 2 := by
  apply (eq_div_iff (by norm_num : (2:ℝ) ≠ 0)).mpr
  unfold upRow gradient
  rw [mul_two]
  conv_lhs => rhs; rw [Finset.sum_comm]
  rw [← Finset.sum_add_distrib]
  apply Finset.sum_congr rfl
  intro i _
  rw [← Finset.sum_add_distrib]
  apply Finset.sum_congr rfl
  intro j _
  rw [S.proj.norm_symm j i, ← mul_add, add_comm, ← neg_sub (weight b P i), (signs _).2]

theorem down_half :
    (∑ i, ∑ j, ‖P i j‖ ^ 2 * max (weight b P i - weight b P j) 0 ^ 2) =
      gradient b P / 2 := by
  rw [← S.symmetry_half, Finset.sum_comm]
  apply Finset.sum_congr rfl
  intro i _
  apply Finset.sum_congr rfl
  intro j _
  rw [S.proj.norm_symm j i]

theorem deficit_gap {i : Fin n} (hw : weight b P i < 0) : p P i ≤ 1 - b.η :=
  ((weight_neg_iff b (S.pos i)).mp hw).le.trans (b.cap i)

theorem scaled_coeff (i : Fin n) :
    b.η * coeff b P i ≤ p P i * max (-weight b P i) 0 := by
  by_cases hw : weight b P i < 0
  · exact (mul_le_mul_of_nonneg_right (by linarith [S.deficit_gap hw] : b.η ≤ 1 - p P i)
      (S.coeff_nonneg i)).trans_eq (S.coeff_cancel i)
  · simp [coeff, yMass, max_eq_right (neg_nonpos.mpr (not_lt.mp hw))]

theorem scaled_cap (i : Fin n) :
    b.η * coeff b P i ≤ (1 - b.η) * max (-weight b P i) 0 := by
  by_cases hw : weight b P i < 0
  · exact (S.scaled_coeff i).trans (mul_le_mul_of_nonneg_right (S.deficit_gap hw)
      (le_max_right _ _))
  · simp [coeff, yMass, max_eq_right (neg_nonpos.mpr (not_lt.mp hw))]

end SamplingData

end
end Paulsen.Dec23
