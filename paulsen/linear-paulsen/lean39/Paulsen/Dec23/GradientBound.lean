module

public import Paulsen.Dec23.Stationarity

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P P₀ : Mat 𝕜 n} {a : ℝ}

/-- Claim 3.3, including the trace identity before specializing the shift. -/
theorem shifted_bound (hdn : d ≤ n) (hP : IsRankProjection d P)
    (h₀ : IsRankProjection d P₀) (s : ℝ) :
    frobSq ((1-P)*P₀*P) ≤ frobSq ((P₀ - (s : 𝕜) • (1 : Mat 𝕜 n))*P) ∧
    frobSq ((P₀ - (s : 𝕜) • (1 : Mat 𝕜 n))*P) =
      s^2*d + (1-2*s)*re (trace (P₀*P)) := by
  let A := P₀ - (s : 𝕜) • (1 : Mat 𝕜 n)
  have hq := hP.complement hdn
  have hz : (1-P)*P = 0 := by rw [sub_mul,Matrix.one_mul,hP.2.1,sub_self]
  have he : (1-P)*(A*P) = (1-P)*P₀*P := by
    unfold A
    rw [sub_mul P₀,Matrix.smul_mul,Matrix.one_mul,
      mul_sub, Matrix.mul_smul,hz,smul_zero,sub_zero,Matrix.mul_assoc]
  constructor
  · rw [← he]
    have hc := frobSq_right_le (A*P)ᴴ hq (Nat.sub_le n d)
    rw [frobSq,frobSq,conjTranspose_mul,hq.1,conjTranspose_conjTranspose,
      trace_mul_comm (A*P)] at hc
    rw [frobSq,frobSq,conjTranspose_mul,hq.1,trace_mul_comm]
    exact hc
  · rw [frobSq_mul_projection _ hP,conjTranspose_sub,conjTranspose_smul,conjTranspose_one,
      star_def,conj_ofReal,h₀.1,trace_mul_cycle]
    simp only [sub_mul,mul_sub,Matrix.smul_mul,Matrix.mul_smul,Matrix.one_mul,Matrix.mul_one,
      h₀.2.1,trace_sub,trace_smul,hP.2.2,smul_eq_mul,map_sub,re_ofReal_mul,natCast_re]
    ring

theorem gradient_bound (hdn : d ≤ n) (hP : IsRankProjection d P)
    (h₀ : IsRankProjection d P₀) (hp : ∀ i, 0 < p P i)
    (hm : ∀ R, IsRankProjection d R → tangent b a P₀ P ≤ tangent b a P₀ R) :
    gradient b P ≤ a^2 * min ((d : ℝ)/2) (sqDist P P₀) := by
  rw [gradient_norm_identity b hP,stationarity_matrix hdn hP h₀ hp hm,frobSq_smul,mul_left_comm]
  apply mul_le_mul_of_nonneg_left _ (sq_nonneg _)
  apply le_min
  · obtain ⟨h,h'⟩ := shifted_bound hdn hP h₀ (1/2)
    linarith only [h,h']
  · obtain ⟨h,h'⟩ := shifted_bound hdn hP h₀ 1
    have hc := cost_eq_rank_sub_inner hP h₀
    rw [cost,trace_mul_comm] at hc
    linarith only [h,h',hc]

end
end Paulsen.Dec23
