module

public import Paulsen.Dec23.Stationarity

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P P₀ : Mat 𝕜 n} {a : ℝ}

theorem reflection_bound (hdn : d ≤ n) (hP : IsRankProjection d P)
    (h₀ : IsRankProjection d P₀) :
    4 * frobSq ((1-P)*P₀*P) ≤ (d : ℝ) := by
  let T := P₀ + P₀ - 1
  have ht : Tᴴ * T = 1 := by
    unfold T
    simp only [conjTranspose_sub, conjTranspose_add, h₀.1, conjTranspose_one, sub_mul, add_mul,
      mul_sub, mul_add, Matrix.one_mul, Matrix.mul_one, h₀.2.1]
    abel
  have hn : frobSq (T*P) = d := by
    rw [frobSq,conjTranspose_mul,hP.1,← Matrix.mul_assoc,Matrix.mul_assoc P Tᴴ T,ht,
      Matrix.mul_one,hP.2.1,hP.2.2,natCast_re]
  have hq := hP.complement hdn
  have h : frobSq ((1-P)*(T*P)) ≤ frobSq (T*P) := by
    have hc := frobSq_right_le (T*P)ᴴ hq (Nat.sub_le n d)
    rw [frobSq,frobSq,conjTranspose_mul,hq.1,conjTranspose_conjTranspose,
      trace_mul_comm (T*P)] at hc
    rw [frobSq,frobSq,conjTranspose_mul,hq.1,trace_mul_comm]
    exact hc
  have he : (1-P)*(T*P) = ((2 : ℝ) : 𝕜) • ((1-P)*P₀*P) := by
    have hz : (1-P)*P = 0 := by rw [sub_mul,Matrix.one_mul,hP.2.1,sub_self]
    unfold T
    rw [← Matrix.mul_assoc,mul_sub,mul_add,Matrix.mul_one,sub_mul,add_mul,hz,sub_zero,
      ofReal_ofNat, two_smul 𝕜]
  rw [he,frobSq_smul,hn] at h
  norm_num at h
  exact h

theorem gradient_bound (hdn : d ≤ n) (hP : IsRankProjection d P)
    (h₀ : IsRankProjection d P₀) (hp : ∀ i, 0 < p P i)
    (hm : ∀ R, IsRankProjection d R → tangent b a P₀ P ≤ tangent b a P₀ R) :
    gradient b P ≤ a^2 * min ((d : ℝ)/2) (sqDist P P₀) := by
  rw [gradient_norm_identity b hP,stationarity_matrix hdn hP h₀ hp hm,frobSq_smul,mul_left_comm]
  apply mul_le_mul_of_nonneg_left _ (sq_nonneg _)
  apply le_min
  · linarith only [reflection_bound hdn hP h₀]
  · have h := offdiagonal_cost hP h₀ hdn
    unfold cost at h
    linarith only [h]

end
end Paulsen.Dec23
