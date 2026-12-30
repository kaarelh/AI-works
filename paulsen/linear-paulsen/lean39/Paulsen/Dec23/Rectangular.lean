module

public import Paulsen.Dec23.Alignment

@[expose] public section

/-! Rectangular Parseval completion and the projection factorization in Claim 2.4. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {Y : Frame 𝕜 n d} {v : Fin d → ℝ}

def firstCols (V : Mat 𝕜 n) (hdn : d ≤ n) : Frame 𝕜 n d :=
  Matrix.of fun i j => V i (Fin.castLE hdn j)

theorem firstCols_parseval {V : Mat 𝕜 n} (hV : Vᴴ * V = 1) (hdn : d ≤ n) :
    IsParseval (firstCols V hdn) := by
  apply Matrix.ext
  intro i j
  change (Vᴴ * V) (Fin.castLE hdn i) (Fin.castLE hdn j) = _
  rw [hV, Matrix.one_apply, Matrix.one_apply]
  simp

def seed (𝕜 : Type*) [RCLike 𝕜] (hdn : d ≤ n) : Frame 𝕜 n d := firstCols 1 hdn

theorem seed_parseval (hdn : d ≤ n) : IsParseval (seed 𝕜 hdn) :=
  firstCols_parseval (by rw [conjTranspose_one, Matrix.one_mul]) hdn

theorem factor_projection {P : Mat 𝕜 n} (hP : IsRankProjection d P) :
    ∃ W : Frame 𝕜 n d, IsParseval W ∧ frameProjection W = P := by
  have hdn : d ≤ n := by
    rw [← (isRankProjection_iff.mp hP).2.2]
    simpa using Matrix.rank_le_card_width P
  obtain ⟨W,hW,hw,_⟩ := parseval_alignment (seed_parseval hdn) hP
  exact ⟨W,hW,hw⟩

/-- Pad with zero columns, complete in the full space, and restrict back to d columns.
This also treats zero singular values when ε ≥ 1. -/
theorem rectangular_completion (hdn : d ≤ n) (hg : Yᴴ * Y = rd 𝕜 v) :
    ∃ U : Frame 𝕜 n d, IsParseval U ∧ Y = U * rd 𝕜 (fun j => Real.sqrt (v j)) := by
  let A : Mat 𝕜 n := Matrix.of fun i j => if h : j.val < d then Y i ⟨j.val,h⟩ else 0
  let a : Fin n → ℝ := fun j => if h : j.val < d then v ⟨j.val,h⟩ else 0
  have ha : Aᴴ * A = rd 𝕜 a := by
    apply Matrix.ext
    intro i j
    by_cases hi : i.val < d
    · by_cases hj : j.val < d
      · have h := congrArg (fun M : Mat 𝕜 d => M ⟨i.val,hi⟩ ⟨j.val,hj⟩) hg
        simpa only [Matrix.mul_apply, conjTranspose_apply, rd, diagonal_apply, A, Matrix.of_apply,
          a,dif_pos hi,dif_pos hj,Fin.ext_iff] using h
      · have hn : i ≠ j := by intro h; subst j; contradiction
        simp [A,a,Matrix.mul_apply,hj,rd,hn]
    · by_cases hij : i = j
      · subst j
        simp [A,a,Matrix.mul_apply,hi,rd]
      · simp [A,a,Matrix.mul_apply,hi,rd,hij]
  have hI : IsRankProjection n (1 : Mat 𝕜 n) :=
    ⟨conjTranspose_one,Matrix.one_mul _,by rw [trace_one,Fintype.card_fin]⟩
  obtain ⟨V,hV,_,he⟩ := complete_columns hI (Matrix.one_mul A) ha
  refine ⟨firstCols V hdn,firstCols_parseval hV hdn,?_⟩
  apply Matrix.ext
  intro i j
  have h := congrArg (fun M : Mat 𝕜 n => M i (Fin.castLE hdn j)) he
  simpa [A,a,rd,firstCols,Matrix.mul_diagonal,j.isLt] using h
end
end Paulsen.Dec23
