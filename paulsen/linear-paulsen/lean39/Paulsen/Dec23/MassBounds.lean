module

public import Paulsen.Dec23.SamplingMoments

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P : Mat 𝕜 n}

def xAvg (b : Target n d) (P : Mat 𝕜 n) : ℝ :=
  (∑ i, xMass b P i * weight b P i) / excessMass b P
def yAvg (b : Target n d) (P : Mat 𝕜 n) : ℝ :=
  (∑ i, yMass b P i * weight b P i) / deficitMass b P
def spread (b : Target n d) (P : Mat 𝕜 n) : ℝ := xAvg b P - yAvg b P

theorem signs (w : ℝ) : max w 0 - max (-w) 0 = w ∧
    max w 0 ^ 2 + max (-w) 0 ^ 2 = w ^ 2 := by
  rcases le_total 0 w with h|h
  · simp [max_eq_left h, max_eq_right (neg_nonpos.mpr h)]
  · simp [max_eq_right h, max_eq_left (neg_nonneg.mpr h)]

theorem same_sign {r s q v : ℝ} (hq : 0 ≤ q) (hv : q ≤ v) :
    q * r * s ≤ v * (max r 0 * max s 0 + max (-r) 0 * max (-s) 0) := by
  have ha : r * s ≤ max r 0 * max s 0 + max (-r) 0 * max (-s) 0 := by
    conv_lhs => rw [← (signs r).1, ← (signs s).1]
    nlinarith [mul_nonneg (le_max_right r 0) (le_max_right (-s) 0),
      mul_nonneg (le_max_right (-r) 0) (le_max_right s 0)]
  rw [mul_assoc]
  exact (mul_le_mul_of_nonneg_left ha hq).trans (mul_le_mul_of_nonneg_right hv
    (add_nonneg (mul_nonneg (le_max_right _ _) (le_max_right _ _))
      (mul_nonneg (le_max_right _ _) (le_max_right _ _))))

namespace SamplingData
variable (S : SamplingData b P)
include S

theorem mass_squares :
    error b P - gradient b P / 2 ≤ excessMass b P ^ 2 + deficitMass b P ^ 2 := by
  rw [gradient_expansion b S.proj S.pos]
  suffices (∑ i, ∑ j, ‖P i j‖ ^ 2 * weight b P i * weight b P j) ≤
      excessMass b P ^ 2 + deficitMass b P ^ 2 by linarith
  unfold excessMass deficitMass
  rw [sq, sq, Finset.sum_mul, Finset.sum_mul, ← Finset.sum_add_distrib]
  apply Finset.sum_le_sum
  intro i _
  rw [Finset.mul_sum, Finset.mul_sum, ← Finset.sum_add_distrib]
  apply Finset.sum_le_sum
  intro j _
  exact (same_sign (sq_nonneg _) (S.proj.entry_sq_le_product i j)).trans_eq (by ring)

theorem mass_sum : excessMass b P + deficitMass b P ≤ Real.sqrt ((d : ℝ) * error b P) := by
  apply Real.le_sqrt_of_sq_le
  rw [← abs_weight_sum, ← weighted_error_identity b S.pos, ← S.proj.sum_diagonal]
  apply Finset.sum_sq_le_sum_mul_sum_of_sq_le_mul Finset.univ
    (fun i _ => (S.pos i).le) (fun i _ => mul_nonneg (S.pos i).le (sq_nonneg _))
  intro i _
  rw [mul_pow, sq_abs]
  exact le_of_eq (by ring)

theorem weighted_means :
    excessMass b P * xAvg b P - deficitMass b P * yAvg b P = error b P := by
  rw [xAvg, yAvg, mul_div_cancel₀ _ S.excess_pos.ne', mul_div_cancel₀ _ S.deficit_pos.ne',
    ← Finset.sum_sub_distrib, ← weighted_error_identity b S.pos]
  apply Finset.sum_congr rfl
  intro i _
  rw [xMass, yMass, ← sub_mul, ← mul_sub, (signs _).1, mul_assoc, sq]

theorem spread_bounds :
    error b P ≤ excessMass b P * spread b P ∧
    error b P ≤ 2 * deficitMass b P * spread b P := by
  have hx : xAvg b P ≤ 1 := by
    apply (div_le_iff₀ S.excess_pos).mpr
    rw [one_mul]
    exact Finset.sum_le_sum fun i _ =>
      mul_le_of_le_one_right (S.x_nonneg i) (weight_le_one b P i)
  have hy : yAvg b P ≤ 0 := by
    refine div_nonpos_of_nonpos_of_nonneg (Finset.sum_nonpos ?_) S.deficit_pos.le
    intro i _
    rcases le_total (weight b P i) 0 with h|h
    · exact mul_nonpos_of_nonneg_of_nonpos (S.y_nonneg i) h
    · simp [yMass, max_eq_right (neg_nonpos.mpr h)]
  have he := mass_difference b S.proj S.pos
  unfold spread
  constructor
  · linarith only [S.weighted_means, congrArg (· * yAvg b P) he,
      mul_nonpos_of_nonneg_of_nonpos S.err.le hy]
  · linarith only [S.weighted_means, congrArg (· * xAvg b P) he,
      mul_le_of_le_one_right S.err.le hx]

theorem spread_pos : 0 < spread b P :=
  pos_of_mul_pos_right (S.err.trans_le S.spread_bounds.1) S.excess_pos.le

theorem sampling_bounds :
    error b P * max (1 / excessMass b P) (1 / (2 * deficitMass b P)) ≤ spread b P ∧
    Real.sqrt (error b P / d) ≤ error b P * max (1 / excessMass b P) (1 / (2 * deficitMass b P)) := by
  rw [mul_max_of_nonneg _ _ S.err.le, ← mul_div_assoc, ← mul_div_assoc, mul_one]
  constructor
  · exact max_le ((div_le_iff₀ S.excess_pos).mpr (by linarith [S.spread_bounds.1]))
      ((div_le_iff₀ (mul_pos (by norm_num) S.deficit_pos)).mpr (by linarith [S.spread_bounds.2]))
  · refine le_max_of_le_left ((le_div_iff₀ S.excess_pos).mpr ?_)
    have hd : 0 < (d : ℝ) := by exact_mod_cast S.hd
    refine (mul_le_mul_of_nonneg_left (le_trans (le_add_of_nonneg_right S.deficit_pos.le)
      S.mass_sum) (Real.sqrt_nonneg _)).trans_eq ?_
    rw [← Real.sqrt_mul (div_nonneg S.err.le hd.le), ← mul_assoc, div_mul_cancel₀ _ hd.ne',
      ← sq, Real.sqrt_sq S.err.le]

/-- The second sampling estimate, with both masses still visible. -/
theorem normalizing_squares :
    error b P - gradient b P / 2 ≤ deficitMass b P * Real.sqrt ((d:ℝ)*error b P)
      + excessMass b P * error b P / 2 := by
  linarith only [S.mass_squares,mul_le_mul_of_nonneg_left S.mass_sum S.deficit_pos.le,
    congrArg (· * excessMass b P) (mass_difference b S.proj S.pos)]

end SamplingData

end
end Paulsen.Dec23
