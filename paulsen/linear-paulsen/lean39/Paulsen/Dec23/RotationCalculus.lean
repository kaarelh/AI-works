module

public import Paulsen.Dec23.Rotation
public import Paulsen.Dec23.ScalarCalculus
public import Mathlib.Analysis.Calculus.Deriv.Mul

@[expose] public section

/-! Differentiate the real rotation coefficients after taking real parts. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

def speed (u v t : ℝ) : ℝ :=
  2 * Real.sin t * Real.cos t * u + 2 * (Real.cos t ^ 2 - Real.sin t ^ 2) * v

theorem hasDerivAt_rotation (a u v t : ℝ) :
    HasDerivAt (fun s => a + Real.sin s ^ 2 * u + 2 * Real.sin s * Real.cos s * v)
      (speed u v t) t := by
  have hs := Real.hasDerivAt_sin t
  have hc := Real.hasDerivAt_cos t
  convert! (((hs.fun_pow 2).mul_const u).const_add a).add
    (((hs.const_mul 2).mul hc).mul_const v) using 1
  unfold speed
  ring

theorem hasDerivAt_speed_zero (u v : ℝ) : HasDerivAt (speed u v) (2 * u) 0 := by
  have hs := Real.hasDerivAt_sin 0
  have hc := Real.hasDerivAt_cos 0
  convert! (((hs.const_mul 2).mul hc).mul_const u).add
    ((((hc.fun_pow 2).sub (hs.fun_pow 2)).const_mul 2).mul_const v) using 1
  simp

def Plane.diagonalVelocity {P : Mat 𝕜 n} (D : Plane P) (t : ℝ) (i : Fin n) : ℝ :=
  speed (‖D.y i‖ ^ 2 - ‖D.x i‖ ^ 2) (re (conj (D.x i) * D.y i)) t

theorem Plane.hasDerivAt_diagonal {P : Mat 𝕜 n} (D : Plane P) (t : ℝ) (i : Fin n) :
    HasDerivAt (fun s => p (D.path s) i) (D.diagonalVelocity t i) t := by
  simp_rw [Plane.path_diagonal]
  exact hasDerivAt_rotation _ _ _ _

theorem Plane.hasDerivAt_diagonalVelocity {P : Mat 𝕜 n} (D : Plane P) (i : Fin n) :
    HasDerivAt (fun s => D.diagonalVelocity s i) (2 * (‖D.y i‖ ^ 2 - ‖D.x i‖ ^ 2)) 0 :=
  hasDerivAt_speed_zero _ _

theorem Plane.hasDerivAt_diagonal_zero {P : Mat 𝕜 n} (D : Plane P) (i : Fin n) :
    HasDerivAt (fun s => p (D.path s) i) (2 * re (conj (D.x i) * D.y i)) 0 := by
  simpa [Plane.diagonalVelocity, speed] using D.hasDerivAt_diagonal 0 i

/-- The first variation of `H` appearing in the gradient-bound proof. -/
theorem Plane.hasDerivAt_error_zero {P : Mat 𝕜 n}
    (D : Plane P) (b : Target n d) (hp : ∀ i, 0 < (p P i)) :
    HasDerivAt (fun t => error b (D.path t))
      (2 * ∑ i, weight b P i * re (conj (D.x i) * D.y i)) 0 := by
  have hi (i : Fin n) : HasDerivAt
      (fun t => (Real.sqrt (p (D.path t) i) - Real.sqrt (b i)) ^ 2)
      (weight b P i * (2 * re (conj (D.x i) * D.y i))) 0 := by
    have hpos : 0 < p (D.path 0) i := by simpa using hp i
    have h := (hasDerivAt_diagonal_error (b i) hpos).comp 0
      (D.hasDerivAt_diagonal_zero i)
    simpa only [Plane.path_zero, weight, Function.comp_def] using! h
  have h := HasDerivAt.fun_sum (u := Finset.univ) (fun i _ => hi i)
  have he : (∑ i, weight b P i * (2 * re (conj (D.x i) * D.y i))) =
      2 * ∑ i, weight b P i * re (conj (D.x i) * D.y i) := by
    rw [Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro i _
    ring
  simpa only [error, he] using! h

end
end Paulsen.Dec23
