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

theorem pair_linear :
    b.η * error b P * (linearMean b P + spread b P) ≤
      spread b P * ∑ i, ∑ j, pairCost b P i j := by
  rw [S.linear_identity]
  simp only [Finset.mul_sum]
  apply Finset.sum_le_sum
  intro i _
  apply Finset.sum_le_sum
  intro j _
  have hx : error b P / excessMass b P ≤ spread b P :=
    (div_le_iff₀ S.excess_pos).mpr (by linarith [S.spread_bounds.1])
  have hy : error b P / deficitMass b P ≤ 2 * spread b P :=
    (div_le_iff₀ S.deficit_pos).mpr (by linarith [S.spread_bounds.2])
  have ha := mul_le_mul_of_nonneg_right hx (mul_nonneg b.pos.le (le_max_right (weight b P i) 0))
  have hb := mul_le_mul_of_nonneg_right hy (mul_nonneg b.pos.le (S.coeff_nonneg j))
  have hc := mul_le_mul_of_nonneg_left (S.scaled_coeff j) S.spread_pos.le
  let z := max (weight b P i) 0 / excessMass b P + coeff b P j / deficitMass b P
  have hz : 0 ≤ z := add_nonneg (div_nonneg (le_max_right _ _) S.excess_pos.le)
    (div_nonneg (S.coeff_nonneg _) S.deficit_pos.le)
  have he : b.η * error b P * z ≤ spread b P *
      (b.η * max (weight b P i) 0 + 2*p P j*max (-weight b P j) 0) := by
    unfold z
    simp only [div_eq_mul_inv] at ha hb ⊢
    linarith only [ha,hb,hc]
  have h := mul_le_mul (le_max_left (weight b P i - weight b P j) 0) he
    (mul_nonneg (mul_nonneg b.pos.le S.err.le) hz) (le_max_right _ _)
  unfold pairCost
  unfold z at h
  linarith only [mul_le_mul_of_nonneg_left h (sq_nonneg ‖P i j‖)]

theorem linear_bound :
    b.η * linearMean b P ≤
      (-b.η + Real.sqrt (gradient b P / (2 * error b P))) * spread b P := by
  have hs : ∑ i, ∑ j, pairCost b P i j ≤
      Real.sqrt (gradient b P / (2 * error b P)) * error b P := by
    have hh := S.err
    have he : gradient b P / 2 * error b P =
        gradient b P / (2 * error b P) * error b P ^ 2 := by field_simp
    have h := Real.le_sqrt_of_sq_le S.pair_cauchy
    rwa [he, Real.sqrt_mul' _ (sq_nonneg _), Real.sqrt_sq hh.le] at h
  apply le_of_mul_le_mul_left _ S.err
  linarith only [S.pair_linear, mul_le_mul_of_nonneg_left hs S.spread_pos.le]
end SamplingData

end
end Paulsen.Dec23
