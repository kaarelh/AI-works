module

public import Paulsen.Dec23.RotationCalculus

@[expose] public section

/-! # The exact second-variation formula for H in §3.2 -/

open scoped BigOperators Topology

open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
variable {b : Target n d}

def Plane.errorVelocity {P : Mat 𝕜 n} (D : Plane P) (b : Target n d) (t : ℝ) : ℝ :=
  ∑ i, weight b (D.path t) i * D.diagonalVelocity t i

/-- The sum of the paper's linear and overlap terms. -/
def Plane.secondVariation {P : Mat 𝕜 n} (D : Plane P) (b : Target n d) : ℝ :=
  2 * ∑ i, weight b P i * (‖D.y i‖ ^ 2 - ‖D.x i‖ ^ 2) +
  2 * ∑ i, (1 - weight b P i) / (p P i) * re (conj (D.x i) * D.y i) ^ 2

theorem Plane.hasDerivAt_error {P : Mat 𝕜 n} (D : Plane P) (b : Target n d)
    (t : ℝ) (hp : ∀ i, 0 < p (D.path t) i) :
    HasDerivAt (fun s => error b (D.path s)) (D.errorVelocity b t) t := by
  have hi (i : Fin n) : HasDerivAt
      (fun s => (Real.sqrt (p (D.path s) i) - Real.sqrt (b i)) ^ 2)
      (weight b (D.path t) i * D.diagonalVelocity t i) t := by
    have h := (hasDerivAt_diagonal_error (b i) (hp i)).comp t
      (D.hasDerivAt_diagonal t i)
    simpa only [weight, Function.comp_def] using! h
  simpa only [error, Plane.errorVelocity] using!
    HasDerivAt.fun_sum (u := Finset.univ) (fun i _ => hi i)

theorem Plane.hasDerivAt_errorVelocity_zero {P : Mat 𝕜 n}
    (D : Plane P) (b : Target n d) (hp : ∀ i, 0 < (p P i)) :
    HasDerivAt (D.errorVelocity b) (D.secondVariation b) 0 := by
  have hi (i : Fin n) : HasDerivAt
      (fun t => weight b (D.path t) i * D.diagonalVelocity t i)
      (2 * weight b P i * (‖D.y i‖ ^ 2 - ‖D.x i‖ ^ 2) +
        2 * ((1 - weight b P i) / (p P i)) * re (conj (D.x i) * D.y i) ^ 2) 0 := by
    have hpos : 0 < p (D.path 0) i := by simpa using hp i
    have hw : HasDerivAt (fun t => weight b (D.path t) i)
        (((Real.sqrt (b i) / Real.sqrt ((p P i))) / (2 * (p P i))) *
          (2 * re (conj (D.x i) * D.y i))) 0 := by
      have h := (hasDerivAt_diagonal_weight (b i) hpos).comp 0
        (D.hasDerivAt_diagonal_zero i)
      simpa only [weight, Plane.path_zero, Function.comp_def] using! h
    have h := hw.mul (D.hasDerivAt_diagonalVelocity i)
    convert! h using 1
    simp [Plane.diagonalVelocity, speed]
    unfold weight
    field_simp [ne_of_gt (hp i), ne_of_gt (Real.sqrt_pos.2 (hp i))]
    ring
  have h := HasDerivAt.fun_sum (u := Finset.univ) (fun i _ => hi i)
  convert! h using 1
  simp only [Plane.secondVariation, Finset.mul_sum, ← Finset.sum_add_distrib]
  apply Finset.sum_congr rfl
  intro i _
  ring

/-- The second derivative of `H(P(t))` is the exact expression in the manuscript.
Strict diagonal positivity is a stated hypothesis here; the separate minimizer
argument must establish it before applying this theorem. -/
theorem Plane.hasDerivAt_second_error_zero {P : Mat 𝕜 n}
    (D : Plane P) (b : Target n d) (hp : ∀ i, 0 < (p P i)) :
    HasDerivAt (deriv (fun t => error b (D.path t))) (D.secondVariation b) 0 := by
  have hpos : ∀ᶠ t in 𝓝 (0 : ℝ), ∀ i, 0 < p (D.path t) i := by
    apply Filter.eventually_all.mpr
    intro i
    have hpi : 0 < p (D.path 0) i := by simpa using hp i
    exact (D.hasDerivAt_diagonal 0 i).continuousAt.eventually (Ioi_mem_nhds hpi)
  have heq : deriv (fun t => error b (D.path t)) =ᶠ[𝓝 (0 : ℝ)] D.errorVelocity b := by
    filter_upwards [hpos] with t ht
    exact (D.hasDerivAt_error b t ht).deriv
  exact (D.hasDerivAt_errorVelocity_zero b hp).congr_of_eventuallyEq heq

end
end Paulsen.Dec23
