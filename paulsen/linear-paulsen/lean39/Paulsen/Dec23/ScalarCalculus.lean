module

public import Mathlib.Analysis.SpecialFunctions.Sqrt
public import Mathlib.Analysis.Calculus.Deriv.Pow
public import Mathlib.Analysis.Calculus.Deriv.Add
public import Mathlib.Analysis.Calculus.Deriv.Comp
public import Mathlib.Analysis.Calculus.Deriv.Inv
public import Mathlib.Tactic.FieldSimp
public import Mathlib.Tactic.Linarith
public import Mathlib.Tactic.NormNum
public import Mathlib.Tactic.Ring

@[expose] public section

/-! # The scalar derivatives underlying the variational objective -/

namespace Paulsen.Dec23

noncomputable section

/-- The derivative of one summand of `H`, at a positive diagonal entry. -/
theorem hasDerivAt_diagonal_error (a : ℝ) {p : ℝ} (hp : 0 < p) :
    HasDerivAt (fun s : ℝ => (Real.sqrt s - Real.sqrt a) ^ 2)
      (1 - Real.sqrt a / Real.sqrt p) p := by
  have hs : Real.sqrt p ≠ 0 := ne_of_gt (Real.sqrt_pos.2 hp)
  have h := ((Real.hasDerivAt_sqrt (ne_of_gt hp)).sub_const (Real.sqrt a)).fun_pow 2
  simp only [Nat.cast_ofNat, Nat.reduceSub, pow_one] at h
  have he : (2 : ℝ) * (Real.sqrt p - Real.sqrt a) * (1 / (2 * Real.sqrt p)) =
      1 - Real.sqrt a / Real.sqrt p := by field_simp [hs]
  rwa [he] at h

/-- The derivative of the weight `1 - sqrt a / sqrt p`. -/
theorem hasDerivAt_diagonal_weight (a : ℝ) {p : ℝ} (hp : 0 < p) :
    HasDerivAt (fun s : ℝ => 1 - Real.sqrt a / Real.sqrt s)
      ((Real.sqrt a / Real.sqrt p) / (2 * p)) p := by
  have hs : Real.sqrt p ≠ 0 := ne_of_gt (Real.sqrt_pos.2 hp)
  have h := (((hasDerivAt_const p (Real.sqrt a)).div
    (Real.hasDerivAt_sqrt (ne_of_gt hp)) hs).const_sub 1)
  have he : -((0 * Real.sqrt p - Real.sqrt a * (1 / (2 * Real.sqrt p))) /
      Real.sqrt p ^ 2) = (Real.sqrt a / Real.sqrt p) / (2 * p) := by
    field_simp [hs, ne_of_gt hp]
    nlinarith [congrArg (fun z : ℝ => z * Real.sqrt a) (Real.sq_sqrt hp.le)]
  rwa [he] at h

/-- The derivative of the fourth root used in the objective, with explicit denominators. -/
theorem hasDerivAt_fourthRoot {h : ℝ} (hh : 0 < h) :
    HasDerivAt (fun s : ℝ => Real.sqrt (Real.sqrt s))
      (1 / (4 * Real.sqrt (Real.sqrt h) * Real.sqrt h)) h := by
  have hs : Real.sqrt h ≠ 0 := ne_of_gt (Real.sqrt_pos.2 hh)
  have hder := (Real.hasDerivAt_sqrt hs).comp h (Real.hasDerivAt_sqrt (ne_of_gt hh))
  have hss : Real.sqrt (Real.sqrt h) ≠ 0 :=
    ne_of_gt (Real.sqrt_pos.2 (Real.sqrt_pos.2 hh))
  have he : 1 / (2 * Real.sqrt (Real.sqrt h)) * (1 / (2 * Real.sqrt h)) =
      1 / (4 * Real.sqrt (Real.sqrt h) * Real.sqrt h) := by
    field_simp [hs, hss]
    ring
  simpa only [he, Function.comp_def] using hder

end
end Paulsen.Dec23
