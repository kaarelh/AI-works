module

public import Paulsen.Dec23.Tangent

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {h h₀ r : ℝ}

/-- The tangent used in the proof is strict away from the contact point. -/
theorem strict_tangent (hh : 0 < h) (hb : 0 < h₀) (hr : 0 ≤ r) (hne : r ≠ h) :
    4 * root4 h h₀ ^ 3 * h₀ * (root4 r h₀ - root4 h h₀) < r - h := by
  have hx : 0 < root4 h h₀ := by unfold root4; positivity
  have hy : 0 ≤ root4 r h₀ := Real.sqrt_nonneg _
  have hn : root4 r h₀ ≠ root4 h h₀ := by
    intro he
    have ha := root4_four hr hb
    rw [he,root4_four hh.le hb] at ha
    exact hne ha.symm
  have hv := mul_pos hb (mul_pos (sq_pos_of_ne_zero (sub_ne_zero.mpr hn))
    (show 0 < root4 r h₀ ^ 2 + 2 * root4 r h₀ * root4 h h₀ + 3 * root4 h h₀ ^ 2 by
      positivity))
  linarith only [hv,root4_four hr hb,root4_four hh.le hb]

theorem tangent_slope (hh : 0 < h) (hb : 0 < h₀) :
    HasDerivAt (fun s => root4 s h₀) (1/(4*root4 h h₀ ^ 3*h₀)) h := by
  have hd := (hasDerivAt_fourthRoot (div_pos hh hb)).comp h
    ((hasDerivAt_id' h).div_const h₀)
  have he : 1/(4*root4 h h₀ ^ 3*h₀) =
      1/(4*Real.sqrt (Real.sqrt (h/h₀))*Real.sqrt (h/h₀))*(1/h₀) := by
    rw [root4,pow_succ,Real.sq_sqrt (Real.sqrt_nonneg _)]
    ring
  rw [he]
  exact hd

theorem error_zero_iff (a : Fin n → ℝ) (P : Mat 𝕜 n) (ha : ∀ i, 0 ≤ a i)
    (hp : ∀ i, 0 ≤ p P i) : error a P = 0 ↔ ∀ i, p P i = a i := by
  constructor
  · intro h i
    have he : (Real.sqrt (p P i) - Real.sqrt (a i))^2 = 0 :=
      (Finset.sum_eq_zero_iff_of_nonneg (fun _ _ => sq_nonneg _)).mp h i (Finset.mem_univ _)
    have hh : Real.sqrt (p P i) = Real.sqrt (a i) := by nlinarith
    rw [← Real.sq_sqrt (hp i),hh,Real.sq_sqrt (ha i)]
  · intro h; simp [error,h]

theorem alpha_paper (e : ℝ) (_hd : 0 < d) (hh : 0 < h) :
    alpha e d h h₀ = e/2 * root4 h h₀ * Real.sqrt (h/d) := by
  rw [alpha,ratio,Real.sqrt_div hh.le,div_div_eq_mul_div,mul_div_assoc]

theorem objective_paper (b : Target n d) (P₀ P : Mat 𝕜 n) :
    objective b (b.η/8) P₀ P =
      root4 (error b P) (error b P₀) + b.η*sqDist P P₀ / (16*Real.sqrt ((d:ℝ)*error b P₀)) := by
  unfold objective root4 cost
  ring

end
end Paulsen.Dec23
