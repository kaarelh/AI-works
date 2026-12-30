module

public import Paulsen.Dec23.SingularFrame

@[expose] public section

/-! Complete the nonzero singular columns to an orthonormal basis of the target range.
This includes the case of orthogonal source and target subspaces. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
open scoped ComplexOrder

variable {P : Mat 𝕜 n} {Y W : Frame 𝕜 n d} {v : Fin d → ℝ}

theorem projection_eq_of_fixed (hP : IsRankProjection d P)
    (hW : IsParseval W) (hfix : P * W = W) : frameProjection W = P := by
  have hw := parseval_projection hW
  have he : P * frameProjection W = frameProjection W := by
    rw [frameProjection, ← Matrix.mul_assoc, hfix]
  have hz : cost P (frameProjection W) = 0 := by
    rw [cost_eq_rank_sub_inner hP hw, he, hw.2.2, RCLike.natCast_re, sub_self]
  have hs : sqDist P (frameProjection W) = 0 := by unfold cost at hz; linarith
  apply Matrix.ext
  intro i j
  have h₁ := (Finset.sum_eq_zero_iff_of_nonneg
    (fun _ _ => Finset.sum_nonneg fun _ _ => sq_nonneg _)).mp hs i (Finset.mem_univ _)
  have h₂ := (Finset.sum_eq_zero_iff_of_nonneg (fun _ _ => sq_nonneg _)).mp h₁ j
    (Finset.mem_univ _)
  exact (sub_eq_zero.mp (norm_eq_zero.mp (sq_eq_zero_iff.mp h₂))).symm

theorem gram_column_inner (hg : Yᴴ * Y = rd 𝕜 v) (i j : Fin d) :
    ∑ k, Y k j * conj (Y k i) = if i = j then (v i : 𝕜) else 0 := by
  have hh := congrArg (fun A : Mat 𝕜 d => A i j) hg
  simpa only [Matrix.mul_apply, conjTranspose_apply, RCLike.star_def, rd, diagonal_apply,
    mul_comm] using hh

theorem complete_columns (hP : IsRankProjection d P) (hfix : P * Y = Y)
    (hg : Yᴴ * Y = rd 𝕜 v) :
    ∃ W : Frame 𝕜 n d, IsParseval W ∧ frameProjection W = P ∧
      Y = W * rd 𝕜 (fun j => Real.sqrt (v j)) := by
  classical
  let E := EuclideanSpace 𝕜 (Fin n)
  let T := Matrix.toEuclideanLin P
  let K : Submodule 𝕜 E := LinearMap.range T
  have hdim : Module.finrank 𝕜 K = Fintype.card (Fin d) := by
    unfold K T
    rw [Matrix.toEuclideanLin_eq_toLin_orthonormal, ← Matrix.rank_eq_finrank_range_toLin,
      Fintype.card_fin, (isRankProjection_iff.mp hP).2.2]
  let c (j : Fin d) : E := WithLp.toLp 2 (fun i => Y i j / (Real.sqrt (v j) : 𝕜))
  have hmem (j : Fin d) : c j ∈ K := by
    refine ⟨c j, ?_⟩
    apply PiLp.ext
    intro i
    change (∑ k, P i k * (Y k j / (Real.sqrt (v j) : 𝕜))) =
      Y i j / (Real.sqrt (v j) : 𝕜)
    simp_rw [← mul_div_assoc, ← Finset.sum_div, ← Matrix.mul_apply, hfix]
  let u (j : Fin d) : K := ⟨c j, hmem j⟩
  let s : Set (Fin d) := {j | v j ≠ 0}
  have hn (j : Fin d) : 0 ≤ v j := by
    rw [← right_column_energy hg j]
    exact Finset.sum_nonneg fun _ _ => sq_nonneg _
  have hor : Orthonormal 𝕜 (s.restrict u) := by
    rw [orthonormal_iff_ite]
    intro a b
    change inner 𝕜 (c a) (c b) = if a = b then 1 else 0
    have hh : inner 𝕜 (c a) (c b) =
        (∑ i, Y i b * conj (Y i a)) / ((Real.sqrt (v b) : 𝕜) * (Real.sqrt (v a) : 𝕜)) := by
      rw [Finset.sum_div]
      change (∑ i, (Y i b / (Real.sqrt (v b) : 𝕜)) *
        conj (Y i a / (Real.sqrt (v a) : 𝕜))) = _
      apply Finset.sum_congr rfl
      intro i _
      rw [map_div₀, conj_ofReal, div_mul_div_comm]
    rw [hh, gram_column_inner hg]
    by_cases hab : a = b
    · subst b
      have ha : v a ≠ 0 := a.property
      rw [if_pos rfl, if_pos rfl, ← pow_two, ← ofReal_pow, Real.sq_sqrt (hn a),
        div_self (ofReal_ne_zero.mpr ha)]
    · have hne : (a : Fin d) ≠ b := fun h => hab (Subtype.ext h)
      rw [if_neg hne, if_neg hab, zero_div]
  obtain ⟨B,hB⟩ := hor.exists_orthonormalBasis_extension_of_card_eq hdim
  let W : Frame 𝕜 n d := Matrix.of fun i j => (B j : E) i
  have hW : IsParseval W := by
    apply Matrix.ext
    intro i j
    have hh := B.inner_eq_ite i j
    change (∑ l, W l j * conj (W l i)) = if i = j then 1 else 0 at hh
    simpa only [Matrix.mul_apply, conjTranspose_apply, RCLike.star_def, Matrix.one_apply,
      mul_comm] using hh
  have hw : P * W = W := by
    apply Matrix.ext
    intro i j
    have he : T (B j : E) = (B j : E) := by
      obtain ⟨x,hx⟩ := (B j).property
      rw [← hx]
      change WithLp.toLp 2 (P *ᵥ (P *ᵥ x.ofLp)) = WithLp.toLp 2 (P *ᵥ x.ofLp)
      rw [Matrix.mulVec_mulVec, hP.2.1]
    exact congrArg (fun z : E => z i) he
  refine ⟨W,hW,projection_eq_of_fixed hP hW hw,?_⟩
  apply Matrix.ext
  intro i j
  rw [rd, Matrix.mul_diagonal]
  by_cases hj : v j = 0
  · have hh := right_column_energy hg j
    rw [hj] at hh
    have hz := (Finset.sum_eq_zero_iff_of_nonneg (fun _ _ => sq_nonneg _)).mp hh i
      (Finset.mem_univ i)
    simp [norm_eq_zero.mp (sq_eq_zero_iff.mp hz), hj]
  · have he : W i j = Y i j / (Real.sqrt (v j) : 𝕜) := by
      change (B j : E) i = _
      rw [hB j hj]
    rw [he, div_mul_cancel₀ _ (ofReal_ne_zero.mpr (Real.sqrt_pos.mpr
      (lt_of_le_of_ne (hn j) (Ne.symm hj))).ne')]

end
end Paulsen.Dec23
