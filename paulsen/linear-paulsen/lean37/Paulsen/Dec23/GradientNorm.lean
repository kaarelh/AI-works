module

public import Paulsen.Dec23.Targets

@[expose] public section

/-! Full squared Frobenius distance and the off-diagonal gradient. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {m : ℕ} {P P₀ : Mat 𝕜 n}

def frobSq (A : Matrix (Fin n) (Fin m) 𝕜) : ℝ := re (trace (Aᴴ * A))

theorem frobSq_sum (A : Matrix (Fin n) (Fin m) 𝕜) :
    frobSq A = ∑ i, ∑ j, ‖A i j‖ ^ 2 := by
  rw [frobSq, trace_mul_comm]
  simp only [trace, diag_apply, Matrix.mul_apply, conjTranspose_apply, RCLike.star_def,
    map_sum, re_mul_conj_self]

theorem frobSq_nonneg (A : Matrix (Fin n) (Fin m) 𝕜) : 0 ≤ frobSq A := by
  rw [frobSq_sum]
  exact Finset.sum_nonneg fun _ _ => Finset.sum_nonneg fun _ _ => sq_nonneg _

theorem frobSq_smul (r : ℝ) (A : Matrix (Fin n) (Fin m) 𝕜) :
    frobSq ((r : 𝕜) • A) = r ^ 2 * frobSq A := by
  simp only [frobSq_sum, Matrix.smul_apply, smul_eq_mul, norm_mul, norm_ofReal,
    mul_pow, sq_abs, Finset.mul_sum]

theorem frobSq_sub (X Y : Matrix (Fin n) (Fin m) 𝕜) :
    frobSq (X - Y) = sqDist X Y := by simp only [frobSq_sum, sqDist, Matrix.sub_apply]

theorem cost_eq_rank_sub_inner (hP : IsRankProjection d P) (h₀ : IsRankProjection d P₀) :
    cost P P₀ = (d : ℝ) - re (trace (P * P₀)) := by
  rw [cost, ← frobSq_sub, frobSq, conjTranspose_sub, hP.1, h₀.1,
    sub_mul, mul_sub, mul_sub, hP.2.1, h₀.2.1, trace_sub, trace_sub, trace_sub,
    hP.2.2, h₀.2.2, trace_mul_comm P₀ P]
  simp only [map_sub, RCLike.natCast_re]
  ring

def weights (b : Target n d) (P : Mat 𝕜 n) : Mat 𝕜 n :=
  diagonal (fun i => (weight b P i : 𝕜))

theorem frobSq_mul_projection (A : Mat 𝕜 n) (hP : IsRankProjection d P) :
    frobSq (A * P) = re (trace (A * P * Aᴴ)) := by
  rw [frobSq, trace_mul_comm, conjTranspose_mul, hP.1, ← Matrix.mul_assoc,
    Matrix.mul_assoc A P P, hP.2.1]

theorem frobSq_right_le (A : Mat 𝕜 n) (hP : IsRankProjection d P) (hdn : d ≤ n) :
    frobSq (A * P) ≤ frobSq A := by
  have he : frobSq (A * (1 - P)) = frobSq A - frobSq (A * P) := by
    rw [frobSq_mul_projection A (hP.complement hdn), frobSq_mul_projection A hP,
      mul_sub, mul_one, sub_mul, trace_sub, frobSq, trace_mul_comm Aᴴ A, map_sub]
  exact sub_nonneg.mp (he ▸ frobSq_nonneg (A * (1 - P)))

theorem frobSq_complement_cost (hP : IsRankProjection d P) (h₀ : IsRankProjection d P₀)
    (hdn : d ≤ n) : frobSq ((1 - P) * P₀) = cost P P₀ := by
  have hQ := hP.complement hdn
  rw [frobSq_mul_projection _ h₀, hQ.1, trace_mul_cycle, hQ.2.1, sub_mul, one_mul,
    trace_sub, h₀.2.2, cost_eq_rank_sub_inner hP h₀, map_sub, natCast_re]

theorem offdiagonal_cost (hP : IsRankProjection d P) (h₀ : IsRankProjection d P₀)
    (hdn : d ≤ n) : frobSq ((1 - P) * P₀ * P) ≤ cost P P₀ :=
  (frobSq_right_le _ hP hdn).trans_eq (frobSq_complement_cost hP h₀ hdn)

theorem frobSq_skew (A : Mat 𝕜 n) (hz : A * A = 0) :
    frobSq (A - Aᴴ) = 2 * frobSq A := by
  have ht : Aᴴ * Aᴴ = 0 := by rw [← conjTranspose_mul, hz, conjTranspose_zero]
  simp only [frobSq, conjTranspose_sub, conjTranspose_conjTranspose, sub_mul, mul_sub,
    hz, ht, trace_sub, trace_zero, map_sub, map_zero]
  rw [trace_mul_comm A Aᴴ]
  ring

theorem gradient_norm_identity (b : Target n d) (hP : IsRankProjection d P) :
    gradient b P = 2 * frobSq ((1 - P) * weights b P * P) := by
  let W := weights b P
  let A := (1 - P) * W * P
  have hw : Wᴴ = W := by
    apply Matrix.ext
    intro i j
    simp only [W, weights, RCLike.star_def, conjTranspose_apply, diagonal_apply]
    by_cases he : i = j
    · subst j; simp
    · simp [he, Ne.symm he]
  have hz : P * (1 - P) = 0 := by rw [mul_sub, mul_one, hP.2.1, sub_self]
  have ha : A * A = 0 := by
    unfold A
    rw [Matrix.mul_assoc ((1 - P) * W) P, ← Matrix.mul_assoc P,
      ← Matrix.mul_assoc P, hz, zero_mul, zero_mul, mul_zero]
  have hid : A - Aᴴ = W * P - P * W := by
    unfold A
    rw [conjTranspose_mul, conjTranspose_mul, conjTranspose_sub, conjTranspose_one, hw, hP.1,
      sub_mul, one_mul, sub_mul, mul_sub, mul_one, mul_sub, ← Matrix.mul_assoc]
    abel
  change gradient b P = 2 * frobSq A
  rw [← frobSq_skew A ha, hid, frobSq_sum]
  apply Finset.sum_congr rfl
  intro i _
  apply Finset.sum_congr rfl
  intro j _
  rw [Matrix.sub_apply, show W = diagonal (fun i => (weight b P i : 𝕜)) from rfl,
    diagonal_mul, mul_diagonal, mul_comm (P i j), ← sub_mul, ← ofReal_sub, norm_mul,
    norm_ofReal, mul_pow, sq_abs, mul_comm]

end
end Paulsen.Dec23
