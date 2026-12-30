module

public import Mathlib.Analysis.SpecialFunctions.Sqrt
public import Mathlib.Tactic.Linarith
public import Mathlib.Tactic.NormNum
public import Mathlib.Tactic.Positivity
public import Mathlib.Tactic.Ring

@[expose] public section

/-!
# Scalar ingredients of the sampling and overlap estimates

Scalar inequalities for the finite sums in Section 4.2.
-/

open scoped BigOperators

namespace Paulsen.Dec23

/-- Weighted positive/negative moments are controlled by variance about any center.
This is the Cauchy--Schwarz step in the overlap proof. -/
theorem weighted_sign_variance {ι : Type*} [Fintype ι]
    (q w : ι → ℝ) (c : ℝ) (hq : ∀ i, 0 ≤ q i) :
    4 * (∑ i, q i * max (w i) 0) * (∑ i, q i * max (-w i) 0) ≤
      (∑ i, q i) * ∑ i, q i * (w i - c) ^ 2 := by
  classical
  have hcs : (∑ i, q i * |w i|) ^ 2 ≤
      (∑ i, q i) * ∑ i, q i * w i ^ 2 := by
    apply Finset.sum_sq_le_sum_mul_sum_of_sq_le_mul Finset.univ
      (fun i _ => hq i) (fun i _ => mul_nonneg (hq i) (sq_nonneg _))
    intro i _
    simp only [mul_pow, sq_abs]
    ring_nf
    exact le_rfl
  have hab (i : ι) : |w i| = max (w i) 0 + max (-w i) 0 := by
    by_cases hw : 0 ≤ w i
    · rw [abs_of_nonneg hw, max_eq_left hw, max_eq_right (by linarith : -w i ≤ 0)]
      ring
    · rw [abs_of_nonpos (by linarith : w i ≤ 0), max_eq_right (by linarith : w i ≤ 0),
        max_eq_left (by linarith : 0 ≤ -w i)]
      ring
  have hdiff (i : ι) : w i = max (w i) 0 - max (-w i) 0 := by
    by_cases hw : 0 ≤ w i
    · rw [max_eq_left hw, max_eq_right (by linarith : -w i ≤ 0)]
      ring
    · rw [max_eq_right (by linarith : w i ≤ 0), max_eq_left (by linarith : 0 ≤ -w i)]
      ring
  have habsum : (∑ i, q i * |w i|) =
      (∑ i, q i * max (w i) 0) + ∑ i, q i * max (-w i) 0 := by
    simp_rw [hab, mul_add, Finset.sum_add_distrib]
  have hdiffsum : (∑ i, q i * w i) =
      (∑ i, q i * max (w i) 0) - ∑ i, q i * max (-w i) 0 := by
    conv_lhs => arg 2; ext i; rw [hdiff i]
    simp only [mul_sub, Finset.sum_sub_distrib]
  have hexpand : (∑ i, q i * (w i - c) ^ 2) =
      (∑ i, q i * w i ^ 2) - 2 * c * (∑ i, q i * w i) + c ^ 2 * ∑ i, q i := by
    simp only [Finset.mul_sum, ← Finset.sum_sub_distrib, ← Finset.sum_add_distrib]
    apply Finset.sum_congr rfl
    intro i _
    ring
  rw [habsum] at hcs
  rw [hexpand, hdiffsum]
  nlinarith [sq_nonneg ((∑ i, q i * max (w i) 0) -
    (∑ i, q i * max (-w i) 0) - c * ∑ i, q i)]

end Paulsen.Dec23
