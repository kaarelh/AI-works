module

public import Paulsen.Dec23.Targets
public import Mathlib.Tactic.LinearCombination
public import Mathlib.Analysis.SpecialFunctions.Trigonometric.Deriv

@[expose] public section

/-! Plane rotations using adjoints. Only the rotation parameter is real. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

/-- The two unit, orthogonal vectors in a permissible plane rotation. -/
structure Plane {n : ℕ} (P : Mat 𝕜 n) where
  x : Vec 𝕜 n
  y : Vec 𝕜 n
  px : P *ᵥ x = x
  py : P *ᵥ y = 0
  xx : star x ⬝ᵥ x = 1
  yy : star y ⬝ᵥ y = 1
  xy : star x ⬝ᵥ y = 0

def Plane.rotated {n : ℕ} {P : Mat 𝕜 n} (D : Plane P) (t : ℝ) : Vec 𝕜 n :=
  (Real.cos t : 𝕜) • D.x + (Real.sin t : 𝕜) • D.y

/-- Equation `eq:planrotation`, with no change of parameter. -/
def Plane.path {n : ℕ} {P : Mat 𝕜 n} (D : Plane P) (t : ℝ) : Mat 𝕜 n :=
  P - vecMulVec D.x (star D.x) + vecMulVec (D.rotated t) (star (D.rotated t))

theorem outer_mulVec {n : ℕ} (u v w : Vec 𝕜 n) :
    vecMulVec u v *ᵥ w = (v ⬝ᵥ w) • u := by
  funext i
  simp [Matrix.mulVec, dotProduct, vecMulVec, Finset.mul_sum,
    mul_comm, mul_left_comm]

theorem Plane.rotated_norm {n : ℕ} {P : Mat 𝕜 n} (D : Plane P) (t : ℝ) :
    star (D.rotated t) ⬝ᵥ D.rotated t = 1 := by
  have hyx : star D.y ⬝ᵥ D.x = 0 := by rw [star_dotProduct, D.xy, star_zero]
  simp only [Plane.rotated, star_add, star_smul, RCLike.star_def (K := 𝕜), RCLike.conj_ofReal, add_dotProduct, dotProduct_add, smul_dotProduct,
    dotProduct_smul, D.xx, D.yy, D.xy, hyx, smul_eq_mul]
  have h := congrArg (fun z : ℝ => (z : 𝕜)) (Real.sin_sq_add_cos_sq t)
  simp only [ofReal_add, ofReal_pow, ofReal_one] at h
  linear_combination h

theorem Plane.x_dot_rotated {n : ℕ} {P : Mat 𝕜 n} (D : Plane P) (t : ℝ) :
    star D.x ⬝ᵥ D.rotated t = Real.cos t := by
  simp only [Plane.rotated, dotProduct_add, dotProduct_smul, D.xx, D.xy, smul_eq_mul, mul_one, mul_zero, add_zero]

theorem Plane.mulVec_rotated {n : ℕ} {P : Mat 𝕜 n} (D : Plane P) (t : ℝ) :
    P *ᵥ D.rotated t = (Real.cos t : 𝕜) • D.x := by
  simp [Plane.rotated, Matrix.mulVec_add, Matrix.mulVec_smul, D.px, D.py]

@[simp] theorem Plane.path_zero {n : ℕ} {P : Mat 𝕜 n} (D : Plane P) : D.path 0 = P := by
  simp [Plane.path, Plane.rotated]

/-- Every point on the rotation path is a rank-`d` orthogonal projection. -/
theorem Plane.isRankProjection_path {n d : ℕ} {P : Mat 𝕜 n}
    (D : Plane P) (hP : IsRankProjection d P) (t : ℝ) :
    IsRankProjection d (D.path t) := by
  let E := vecMulVec D.x (star D.x)
  let F := vecMulVec (D.rotated t) (star (D.rotated t))
  let A := P - E
  have hEt : Eᴴ = E := by rw [conjTranspose_vecMulVec, star_star]
  have hFt : Fᴴ = F := by rw [conjTranspose_vecMulVec, star_star]
  have hPE : P * E = E := by
    dsimp [E]
    rw [mul_vecMulVec, D.px]
  have hEP : E * P = E := by
    have h := congrArg Matrix.conjTranspose hPE
    simpa only [conjTranspose_mul, hEt, hP.1] using h
  have hEE : E * E = E := by
    dsimp [E]
    rw [vecMulVec_mul_vecMulVec, D.xx, one_smul]
  have hAA : A * A = A := by
    dsimp [A]
    rw [sub_mul, mul_sub, mul_sub, hP.2.1, hPE, hEP, hEE]
    abel
  have hAt : Aᴴ = A := by
    dsimp [A]
    rw [conjTranspose_sub, hP.1, hEt]
  have hAz : A *ᵥ D.rotated t = 0 := by
    dsimp [A, E]
    rw [Matrix.sub_mulVec, outer_mulVec, D.x_dot_rotated, D.mulVec_rotated, sub_self]
  have hAF : A * F = 0 := by
    dsimp [F]
    rw [mul_vecMulVec, hAz, zero_vecMulVec]
  have hFA : F * A = 0 := by
    have h := congrArg Matrix.conjTranspose hAF
    simpa only [conjTranspose_mul, hAt, hFt, conjTranspose_zero] using h
  have hFF : F * F = F := by
    dsimp [F]
    rw [vecMulVec_mul_vecMulVec, D.rotated_norm, one_smul]
  change IsRankProjection d (A + F)
  refine ⟨?_, ?_, ?_⟩
  · rw [conjTranspose_add, hAt, hFt]
  · rw [add_mul, mul_add, mul_add, hAA, hAF, hFA, hFF]
    simp
  · dsimp [A, E, F]
    rw [trace_add, trace_sub, trace_vecMulVec, trace_vecMulVec, dotProduct_comm D.x, dotProduct_comm (D.rotated t),
      D.xx, D.rotated_norm,
      hP.2.2]
    ring


theorem Plane.path_diagonal {P : Mat 𝕜 n} (D : Plane P) (t : ℝ) (i : Fin n) :
    p (D.path t) i = p P i + Real.sin t ^ 2 * (‖D.y i‖ ^ 2 - ‖D.x i‖ ^ 2) +
      2 * Real.sin t * Real.cos t * re (conj (D.x i) * D.y i) := by
  simp only [p, Plane.path, Plane.rotated, Matrix.add_apply, Matrix.sub_apply,
    vecMulVec_apply, Pi.add_apply, Pi.smul_apply, smul_eq_mul, Pi.star_apply,
    RCLike.star_def, map_add, map_sub, RCLike.mul_re, RCLike.mul_im,
    RCLike.conj_re, RCLike.conj_im, RCLike.ofReal_re, RCLike.ofReal_im, RCLike.norm_sq_eq_def]
  linear_combination (re (D.x i) ^ 2 + im (D.x i) ^ 2) * Real.sin_sq_add_cos_sq t

end
end Paulsen.Dec23
