module

public import Paulsen.Dec23.Completion

@[expose] public section

/-! Lift a projection correction to a frame. A unitary change diagonalizes
the Gram matrix of the projected columns. Completing their normalized
nonzero columns in the target range gives the required alignment. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
open scoped ComplexOrder

variable {P : Mat 𝕜 n} {U Y W : Frame 𝕜 n d} {v : Fin d → ℝ}

theorem aligned_distance (hY : IsParseval Y) (hW : IsParseval W)
    (hP : IsRankProjection d P) (hw : frameProjection W = P)
    (hg : (P * Y)ᴴ * (P * Y) = rd 𝕜 v)
    (hf : P * Y = W * rd 𝕜 (fun j => Real.sqrt (v j))) :
    sqDist Y W ≤ sqDist (frameProjection Y) P := by
  let a := fun j => Real.sqrt (v j)
  have he : Wᴴ * P = Wᴴ := by
    rw [← hw, frameProjection, ← Matrix.mul_assoc, hW, Matrix.one_mul]
  have hc : Wᴴ * Y = rd 𝕜 a := by
    calc
      _ = Wᴴ * (P * Y) := by rw [← Matrix.mul_assoc, he]
      _ = _ := by rw [hf, ← Matrix.mul_assoc, hW, Matrix.one_mul]
  have hc' : Yᴴ * W = rd 𝕜 a := by
    rw [← rd_star a, ← hc, conjTranspose_mul, conjTranspose_conjTranspose]
  have hd : (Y-W)ᴴ * (Y-W) = ((1 : Mat 𝕜 d) - rd 𝕜 a) - (rd 𝕜 a - 1) := by
    rw [conjTranspose_sub, Matrix.sub_mul, Matrix.mul_sub, Matrix.mul_sub,
      hY, hW, hc, hc']
  have hs (j : Fin d) : v j ≤ a j := by
    have hh : 0 ≤ re (((Y-W)ᴴ * (Y-W)) j j) := by
      rw [column_energy]
      exact Finset.sum_nonneg fun _ _ => sq_nonneg _
    rw [hd, Matrix.sub_apply, Matrix.sub_apply, Matrix.sub_apply, Matrix.one_apply_eq,
      rd, diagonal_apply_eq, map_sub, map_sub, map_sub, one_re, ofReal_re] at hh
    have hv : 0 ≤ v j := by
      rw [← right_column_energy hg j]
      exact Finset.sum_nonneg fun _ _ => sq_nonneg _
    have ha : a j ^ 2 = v j := Real.sq_sqrt hv
    have hn : 0 ≤ a j := Real.sqrt_nonneg _
    nlinarith
  have ht : trace (frameProjection Y * P) = trace (rd 𝕜 v) := by
    rw [frameProjection, Matrix.mul_assoc, trace_mul_comm Y, ← hg,
      conjTranspose_mul, hP.1, ← Matrix.mul_assoc, Matrix.mul_assoc Yᴴ P P, hP.2.1]
  have hj := cost_eq_rank_sub_inner (parseval_projection hY) hP
  rw [cost, ht, rd_trace] at hj
  rw [← frobSq_sub, frobSq, hd, trace_sub, trace_sub, trace_sub, trace_one,
    Fintype.card_fin, map_sub, map_sub, map_sub, natCast_re, rd_trace]
  linarith only [hj, Finset.sum_le_sum (s := Finset.univ) (fun j _ => hs j)]

theorem parseval_alignment (hU : IsParseval U) (hP : IsRankProjection d P) :
    ∃ W : Frame 𝕜 n d, IsParseval W ∧ frameProjection W = P ∧
      sqDist U W ≤ sqDist (frameProjection U) P := by
  obtain ⟨V,v,ht,hv,hg⟩ := singular_basis (P * U)
  rw [Matrix.mul_assoc] at hg
  have hfix : P * (P * (U * V)) = P * (U * V) := by rw [← Matrix.mul_assoc, hP.2.1]
  obtain ⟨W,hW,hw,hf⟩ := complete_columns hP hfix hg
  have hdist := aligned_distance (hU.mul_unitary V ht) hW hP hw hg hf
  rw [frameProjection_mul_unitary U V hv] at hdist
  have hv' : Vᴴ * Vᴴᴴ = 1 := by rw [conjTranspose_conjTranspose, ht]
  have ht' : Vᴴᴴ * Vᴴ = 1 := by rw [conjTranspose_conjTranspose, hv]
  refine ⟨W * Vᴴ, hW.mul_unitary _ ht', ?_, ?_⟩
  · rw [frameProjection_mul_unitary W _ hv', hw]
  · rw [← sqDist_mul_unitary U (W * Vᴴ) V hv, Matrix.mul_assoc W Vᴴ V, ht, Matrix.mul_one]
    exact hdist

end
end Paulsen.Dec23
