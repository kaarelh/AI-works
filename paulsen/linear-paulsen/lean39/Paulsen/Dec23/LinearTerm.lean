module

public import Paulsen.Dec23.PairEnergy
public import Mathlib.Algebra.BigOperators.Field

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P : Mat 𝕜 n}

def linearMean (b : Target n d) (P : Mat 𝕜 n) :=
  (∑ i, weight b P i * yMoment b P i) / deficitMass b P -
  (∑ i, weight b P i * xMoment b P i) / excessMass b P

namespace SamplingData
variable (S : SamplingData b P)
include S

theorem excess_shift :
    (∑ i, xMass b P i * weight b P i) - (∑ i, weight b P i * xMoment b P i) =
    ∑ i, ∑ j, ‖P i j‖ ^ 2 * (weight b P i - weight b P j) * max (weight b P i) 0 := by
  unfold xMoment
  simp only [Finset.mul_sum]
  conv_lhs => rhs; rw [Finset.sum_comm]
  rw [← Finset.sum_sub_distrib]
  apply Finset.sum_congr rfl
  intro i _
  rw [xMass, ← S.proj.row_squares i, Finset.sum_mul, Finset.sum_mul, ← Finset.sum_sub_distrib]
  apply Finset.sum_congr rfl
  intro j _
  rw [S.proj.norm_symm j i]
  ring

theorem deficit_shift :
    (∑ i, weight b P i * yMoment b P i) - (∑ j, yMass b P j * weight b P j) =
    ∑ i, ∑ j, ‖P i j‖ ^ 2 * (weight b P i - weight b P j) * coeff b P j := by
  unfold yMoment
  simp only [Finset.mul_sum]
  conv_lhs => lhs; rw [Finset.sum_comm]
  rw [← Finset.sum_sub_distrib, Finset.sum_comm (f := fun i j =>
    ‖P i j‖ ^ 2 * (weight b P i - weight b P j) * coeff b P j)]
  apply Finset.sum_congr rfl
  intro j _
  rw [← S.coeff_cancel j, ← p_complement, ← (S.proj.complement S.dn).column_squares j,
    Finset.sum_mul, Finset.sum_mul, ← Finset.sum_sub_distrib]
  apply Finset.sum_congr rfl
  intro i _
  by_cases h : i = j
  · subst j; ring
  · rw [Matrix.sub_apply, Matrix.one_apply_ne h, zero_sub, norm_neg]; ring

theorem linear_identity :
    linearMean b P + spread b P =
    ∑ i, ∑ j, ‖P i j‖ ^ 2 * (weight b P i - weight b P j) *
      (max (weight b P i) 0 / excessMass b P + coeff b P j / deficitMass b P) := by
  unfold linearMean spread xAvg yAvg
  simp only [mul_add, ← mul_div_assoc, Finset.sum_add_distrib, ← Finset.sum_div]
  rw [← S.excess_shift, ← S.deficit_shift]
  ring

/-- Scale the positive pairs by min(T⁺, 2T⁻) before using Cauchy–Schwarz. -/
theorem pair_linear :
    b.η * min (excessMass b P) (2*deficitMass b P) * (linearMean b P + spread b P) ≤
      ∑ i, ∑ j, pairCost b P i j := by
  rw [S.linear_identity]
  simp only [Finset.mul_sum]
  apply Finset.sum_le_sum
  intro i _
  apply Finset.sum_le_sum
  intro j _
  let m := min (excessMass b P) (2*deficitMass b P)
  have hm : 0 < m := lt_min S.excess_pos (mul_pos (by norm_num) S.deficit_pos)
  have hx : m / excessMass b P ≤ 1 := (div_le_iff₀ S.excess_pos).mpr
    (by rw [one_mul]; exact min_le_left _ _)
  have hy : m / deficitMass b P ≤ 2 := (div_le_iff₀ S.deficit_pos).mpr (min_le_right _ _)
  have ha := mul_le_mul_of_nonneg_right hx (mul_nonneg b.pos.le (le_max_right (weight b P i) 0))
  have hb := mul_le_mul_of_nonneg_right hy (mul_nonneg b.pos.le (S.coeff_nonneg j))
  let z := max (weight b P i) 0 / excessMass b P + coeff b P j / deficitMass b P
  have hz : 0 ≤ z := add_nonneg (div_nonneg (le_max_right _ _) S.excess_pos.le)
    (div_nonneg (S.coeff_nonneg _) S.deficit_pos.le)
  have he : b.η * m * z ≤ b.η * max (weight b P i) 0 + 2*p P j*max (-weight b P j) 0 := by
    unfold z
    simp only [div_eq_mul_inv] at ha hb ⊢
    linarith only [ha,hb,S.scaled_coeff j]
  have h := mul_le_mul (le_max_left (weight b P i - weight b P j) 0) he
    (mul_nonneg (mul_nonneg b.pos.le hm.le) hz) (le_max_right _ _)
  unfold pairCost
  unfold z m at h
  linarith only [mul_le_mul_of_nonneg_left h (sq_nonneg ‖P i j‖)]

/-- Claim 3.4(a), before any use of the sampling lower bound for the spread. -/
theorem linear_average :
    b.η * linearMean b P ≤ -b.η * spread b P + Real.sqrt (gradient b P * error b P / 2) *
      max (1 / excessMass b P) (1 / (2 * deficitMass b P)) := by
  have hB := mul_pos (by norm_num : (0:ℝ) < 2) S.deficit_pos
  have hm := lt_min S.excess_pos hB
  have h := S.pair_linear.trans (Real.le_sqrt_of_sq_le S.pair_cauchy)
  rw [div_mul_eq_mul_div] at h
  have hmax : max (1 / excessMass b P) (1 / (2 * deficitMass b P)) =
      1 / min (excessMass b P) (2 * deficitMass b P) := by
    rcases le_total (excessMass b P) (2*deficitMass b P) with h'|h'
    · rw [min_eq_left h',max_eq_left (one_div_le_one_div_of_le S.excess_pos h')]
    · rw [min_eq_right h',max_eq_right (one_div_le_one_div_of_le hB h')]
  rw [hmax,← mul_div_assoc,mul_one,← sub_le_iff_le_add',le_div_iff₀ hm]
  linarith only [h]

theorem linear_bound :
    b.η * linearMean b P ≤
      (-b.η + Real.sqrt (gradient b P / (2 * error b P))) * spread b P := by
  have hh := S.err
  have he : gradient b P * error b P / 2 =
      gradient b P / (2 * error b P) * error b P ^ 2 := by field_simp
  have h := S.linear_average
  rw [he,Real.sqrt_mul' _ (sq_nonneg _),Real.sqrt_sq hh.le] at h
  linarith only [h,mul_le_mul_of_nonneg_left S.sampling_bounds.1
    (Real.sqrt_nonneg (gradient b P / (2 * error b P)))]
end SamplingData

end
end Paulsen.Dec23
