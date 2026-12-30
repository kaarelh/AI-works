module

public import Paulsen.Dec23.Compactness
public import Paulsen.Dec23.Rotation
public import Mathlib.Analysis.Calculus.DerivativeTest
public import Mathlib.Analysis.Calculus.LocalExtr.Basic

@[expose] public section

/-! # First and second derivative tests at the variational minimizer -/

open scoped Topology

open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
variable {b : Target n d}

/-- A continuous function at a local minimum has nonnegative second derivative,
with Lean's totalized derivative convention. Applications compute the actual
second derivative separately under the positive-diagonal hypotheses. -/
theorem localMin_second_derivative_nonneg {f : ℝ → ℝ} {x : ℝ}
    (hm : IsLocalMin f x) (hc : ContinuousAt f x) : 0 ≤ deriv (deriv f) x := by
  by_contra! hneg
  have hmax := isLocalMax_of_deriv_deriv_neg hneg hm.deriv_eq_zero hc
  have hlo : ∀ᶠ y in 𝓝 x, f x ≤ f y := hm
  have hhi : ∀ᶠ y in 𝓝 x, f y ≤ f x := hmax
  have heq : f =ᶠ[𝓝 x] (fun _ => f x) := by
    filter_upwards [hlo, hhi] with y hl hh
    exact le_antisymm hh hl
  have hzero : deriv (deriv f) x = 0 := by
    simpa using heq.deriv.deriv_eq
  linarith

theorem Plane.continuous_path {P : Mat 𝕜 n} (D : Plane P) : Continuous D.path := by
  apply continuous_pi
  intro i
  apply continuous_pi
  intro j
  unfold Plane.path Plane.rotated
  simp only [Matrix.add_apply, Matrix.sub_apply, Matrix.vecMulVec_apply,
    Pi.star_apply, Pi.add_apply, Pi.smul_apply, smul_eq_mul]
  fun_prop

end
end Paulsen.Dec23
