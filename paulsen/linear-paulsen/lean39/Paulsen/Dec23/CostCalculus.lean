module

public import Paulsen.Dec23.RotationCalculus
public import Paulsen.Dec23.GradientNorm

@[expose] public section

/-! The real part of the Hermitian form controls both derivatives of the cost. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {P P₀ : Mat 𝕜 n}

theorem re_ofReal_times (r : ℝ) (z : 𝕜) : re ((r : 𝕜) * z) = r * re z := by
  simp [RCLike.mul_re]

def form (A : Mat 𝕜 n) (x y : Vec 𝕜 n) : ℝ := re (star x ⬝ᵥ (A *ᵥ y))

theorem form_symm (hP : IsRankProjection d P) (x y : Vec 𝕜 n) :
    form P x y = form P y x := by
  unfold form
  have he := star_mulVec P x
  rw [hP.1] at he
  rw [dotProduct_mulVec, ← he, star_dotProduct, RCLike.star_def, conj_re]

theorem real_dot_nonneg (v : Vec 𝕜 n) : 0 ≤ re (star v ⬝ᵥ v) := by
  rw [dotProduct_comm, dotProduct, map_sum]
  apply Finset.sum_nonneg
  intro i _
  rw [Pi.star_apply, RCLike.star_def, re_mul_conj_self]
  exact sq_nonneg _

theorem form_self_bounds (hP : IsRankProjection d P) (x : Vec 𝕜 n) :
    0 ≤ form P x x ∧ form P x x ≤ re (star x ⬝ᵥ x) := by
  have he : star (P *ᵥ x) ⬝ᵥ (P *ᵥ x) = star x ⬝ᵥ (P *ᵥ x) := by
    rw [star_mulVec, hP.1, ← dotProduct_mulVec, mulVec_mulVec, hP.2.1]
  have hs := real_dot_nonneg (x - P *ᵥ x)
  rw [star_sub, sub_dotProduct, dotProduct_sub, dotProduct_sub, he,
    star_dotProduct (P *ᵥ x) x, RCLike.star_def, map_sub, map_sub, map_sub, conj_re] at hs
  unfold form
  refine ⟨?_, by linarith⟩
  rw [← he]
  exact real_dot_nonneg _

theorem form_outer (A : Mat 𝕜 n) (v : Vec 𝕜 n) :
    re (trace (vecMulVec v (star v) * A)) = form A v v := by
  rw [trace_mul_comm, mul_vecMulVec, trace_vecMulVec, dotProduct_comm]
  rfl

namespace Plane
variable (D : Plane P)

theorem form_rotated (h₀ : IsRankProjection d P₀) (t : ℝ) :
    form P₀ (D.rotated t) (D.rotated t) =
      Real.cos t ^ 2 * form P₀ D.x D.x + Real.sin t ^ 2 * form P₀ D.y D.y +
        2 * Real.sin t * Real.cos t * form P₀ D.y D.x := by
  have hs := form_symm h₀ D.x D.y
  simp only [form, rotated, star_add, star_smul, RCLike.star_def (K := 𝕜), conj_ofReal,
    Matrix.mulVec_add, Matrix.mulVec_smul, add_dotProduct, smul_dotProduct,
    dotProduct_add, dotProduct_smul, smul_eq_mul, map_add, re_ofReal_times] at hs ⊢
  rw [hs]
  ring

theorem cost_path (hP : IsRankProjection d P) (h₀ : IsRankProjection d P₀) (t : ℝ) :
    cost (D.path t) P₀ =
      cost P P₀ + Real.sin t ^ 2 * (form P₀ D.x D.x - form P₀ D.y D.y) +
        2 * Real.sin t * Real.cos t * (-form P₀ D.y D.x) := by
  rw [cost_eq_rank_sub_inner (D.isRankProjection_path hP t) h₀, cost_eq_rank_sub_inner hP h₀,
    path, add_mul, sub_mul, trace_add, trace_sub, map_add, map_sub, form_outer, form_outer,
    D.form_rotated h₀]
  linear_combination -form P₀ D.x D.x * Real.sin_sq_add_cos_sq t

def costVelocity (P₀ : Mat 𝕜 n) : ℝ → ℝ :=
  speed (form P₀ D.x D.x - form P₀ D.y D.y) (-form P₀ D.y D.x)

def costAcceleration (P₀ : Mat 𝕜 n) : ℝ :=
  2 * (form P₀ D.x D.x - form P₀ D.y D.y)

theorem hasDerivAt_cost (hP : IsRankProjection d P) (h₀ : IsRankProjection d P₀) (t : ℝ) :
    HasDerivAt (fun s => cost (D.path s) P₀) (D.costVelocity P₀ t) t := by
  simp_rw [D.cost_path hP h₀]
  exact hasDerivAt_rotation _ _ _ _

theorem hasDerivAt_cost_zero (hP : IsRankProjection d P) (h₀ : IsRankProjection d P₀) :
    HasDerivAt (fun s => cost (D.path s) P₀) (-2 * form P₀ D.y D.x) 0 := by
  simpa [costVelocity, speed] using D.hasDerivAt_cost hP h₀ 0

theorem hasDerivAt_costVelocity_zero (P₀ : Mat 𝕜 n) :
    HasDerivAt (D.costVelocity P₀) (D.costAcceleration P₀) 0 := hasDerivAt_speed_zero _ _

theorem costAcceleration_le (h₀ : IsRankProjection d P₀) :
    D.costAcceleration P₀ ≤ 2 := by
  have hx := (form_self_bounds h₀ D.x).2
  rw [D.xx, RCLike.one_re] at hx
  unfold costAcceleration
  linarith [(form_self_bounds h₀ D.y).1]

end Plane

end
end Paulsen.Dec23
