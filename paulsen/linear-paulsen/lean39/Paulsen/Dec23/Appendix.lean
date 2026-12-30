module

public import Paulsen.Dec23.Reduction
public import Paulsen.Dec23.Polar

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {U W : Frame 𝕜 n d} {a : Fin n → ℝ}

/-- The column sign argument gives 0 ≤ cₖ ≤ 1 at a closest frame. -/
theorem closest_correlation (hU : IsParseval U) (hW : IsParseval W)
    (hr : ∀ i, rowNormSq W i = a i) (he : sqDist U W = frameMin a U) (j : Fin d) :
    0 ≤ correlation U W j ∧ correlation U W j ≤ 1 := by
  let s := columnSigns U W
  have ht := columnSigns_unitary U W
  have hv : rd 𝕜 s * (rd 𝕜 s)ᴴ = 1 := by rw [rd_star] at ht ⊢; exact ht
  have h := frameMin_le U (hW.mul_unitary _ ht)
    (fun i => (rowNormSq_mul_unitary W _ hv i).trans (hr i))
  rw [← he,sqDist,sqDist,Finset.sum_comm,Finset.sum_comm
    (f := fun i k => ‖U i k - (W * rd 𝕜 s) i k‖ ^ 2)] at h
  have hc (k : Fin d) :
      ∑ i, ‖U i k - (W * rd 𝕜 s) i k‖^2 = 2 - 2*|correlation U W k| := by
    have h₁ := column_distance hU hW (fun _ => 1) (columnSigns U W) k
    rw [rd_one,Matrix.mul_one,columnSigns_sq] at h₁
    have h₂ : columnSigns U W k * correlation U W k = |correlation U W k| := by
      unfold columnSigns
      split
      · rename_i h; rw [one_mul,abs_of_nonneg h]
      · rename_i h; rw [neg_one_mul,abs_of_neg (not_le.mp h)]
    change (∑ i, ‖U i k - (W * rd 𝕜 (columnSigns U W)) i k‖^2) = _
    linarith only [h₁,h₂]
  change (∑ k, ∑ i, ‖U i k - W i k‖^2) ≤ ∑ k, ∑ i, ‖U i k - (W * rd 𝕜 s) i k‖^2 at h
  simp_rw [hc,column_unscaled hU hW] at h
  constructor
  · by_contra! hneg
    apply h.not_gt
    exact Finset.sum_lt_sum (fun k _ => by linarith only [le_abs_self (correlation U W k)])
      ⟨j,Finset.mem_univ _,by rw [abs_of_neg hneg]; linarith⟩
  · have hn := Finset.sum_nonneg (s := Finset.univ) (fun i _ => sq_nonneg ‖U i j-W i j‖)
    rw [column_unscaled hU hW] at hn
    linarith

theorem singular_pos (X : Frame 𝕜 n d) (hX : X.rank = d) {V : Mat 𝕜 d} (hv : V*Vᴴ = 1)
    {σ : Fin d → ℝ} (hσ : ∀ j, 0 ≤ σ j) (he : X*V = U * rd 𝕜 σ) (j : Fin d) :
    0 < σ j := by
  classical
  by_contra! hj
  have hz := le_antisymm hj (hσ j)
  have hle : d ≤ (rd 𝕜 σ).rank := by
    calc
      d = (X*V*Vᴴ).rank := by rw [Matrix.mul_assoc,hv,Matrix.mul_one,hX]
      _ ≤ (X*V).rank := Matrix.rank_mul_le_left _ _
      _ ≤ _ := by rw [he]; exact Matrix.rank_mul_le_right _ _
  rw [rd,Matrix.rank_diagonal] at hle
  have hlt := Fintype.card_subtype_lt (p := fun k => (σ k : 𝕜) ≠ 0) (x := j) (by simp [hz])
  rw [Fintype.card_fin] at hlt
  exact hlt.not_ge hle

/-- The overlap determines the projection distance for any two Parseval frames. -/
theorem projection_overlap (hU : IsParseval U) (hW : IsParseval W) :
    sqDist (frameProjection U) (frameProjection W) = 2*d - 2*frobSq (Uᴴ * W) := by
  have hP := parseval_projection hU
  have hR := parseval_projection hW
  rw [(projection_distance hP hR).2.1,hP.1,frameProjection,frameProjection,
    ← Matrix.mul_assoc (U*Uᴴ) W Wᴴ,trace_mul_cycle (U*Uᴴ) W Wᴴ,
    frobSq,conjTranspose_mul,conjTranspose_conjTranspose]
  simp only [Matrix.mul_assoc]

/-- The exact subtracted square in the second half of Claim 2.4. -/
theorem projection_distance_defect (hU : IsParseval U) (hW : IsParseval W) :
    sqDist (frameProjection U) (frameProjection W) =
      2*sqDist U W - 2*frobSq (1 - Uᴴ * W) := by
  have hi : frobSq (1 : Mat 𝕜 d) = d := by
    rw [frobSq,conjTranspose_one,Matrix.one_mul,trace_one,Fintype.card_fin,natCast_re]
  rw [projection_overlap hU hW,distance_expansion,parseval_frobSq hU,parseval_frobSq hW,
    frobSq_sub,distance_expansion,hi,conjTranspose_one,Matrix.one_mul]
  ring

/-- Two independent right changes of basis diagonalize the overlap. -/
theorem overlap_coordinates (U W : Frame 𝕜 n d) :
    ∃ (A B : Mat 𝕜 d) (s : Fin d → ℝ), Aᴴ*A = 1 ∧ A*Aᴴ = 1 ∧ Bᴴ*B = 1 ∧ B*Bᴴ = 1 ∧
      (∀ j, 0 ≤ s j) ∧ Uᴴ*W = A * rd 𝕜 s * Bᴴ ∧ (U*A)ᴴ * (W*B) = rd 𝕜 s := by
  obtain ⟨B,A,s,hbt,hb,hA,hs,h⟩ := thin_svd (Uᴴ * W) le_rfl
  have ht : Aᴴ * A = 1 := hA
  have ha : A * Aᴴ = 1 := _root_.mul_eq_one_comm.mp ht
  refine ⟨A,B,s,ht,ha,hbt,hb,hs,?_,?_⟩
  · rw [← h,Matrix.mul_assoc _ B Bᴴ,hb,Matrix.mul_one]
  · rw [conjTranspose_mul,Matrix.mul_assoc Aᴴ,← Matrix.mul_assoc Uᴴ,h,
      ← Matrix.mul_assoc Aᴴ,ht,Matrix.one_mul]

/-- Column norms in the diagonal basis. The discarded energy is the
squared length of the complementary projection of the same column. -/
theorem projected_column (hU : IsParseval U) (hW : IsParseval W)
    {s : Fin d → ℝ} (h : Uᴴ * W = rd 𝕜 s) (k : Fin d) :
    s k ^ 2 = (∑ i, ‖(Uᴴ * W) i k‖^2) ∧
    (∑ i, ‖(Uᴴ * W) i k‖^2) = (∑ i, ‖(frameProjection U * W) i k‖^2) ∧
    (∑ i, ‖(frameProjection U * W) i k‖^2) ≤ 1 := by
  let P := frameProjection U
  have hp := parseval_projection hU
  have he : (P * W)ᴴ * (P * W) = Wᴴ * P * W := by
    rw [conjTranspose_mul,hp.1,← Matrix.mul_assoc,Matrix.mul_assoc Wᴴ P P,hp.2.1]
  refine ⟨?_,?_,?_⟩
  · rw [h,Finset.sum_eq_single k]
    · simp [rd]
    · intro i _ hi
      simp [rd,hi]
    · simp
  · rw [← column_energy,← column_energy,he,conjTranspose_mul,conjTranspose_conjTranspose]
    unfold P frameProjection
    simp only [Matrix.mul_assoc]
  · have hq : ((1-P)*W)ᴴ * ((1-P)*W) = 1 - (P * W)ᴴ * (P * W) := by
      have hh : (1-P)*(1-P) = 1-P := by
        rw [sub_mul,Matrix.one_mul,mul_sub,Matrix.mul_one,hp.2.1,sub_self,sub_zero]
      rw [conjTranspose_mul,conjTranspose_sub,conjTranspose_one,hp.1,← Matrix.mul_assoc,
        Matrix.mul_assoc Wᴴ (1-P) (1-P),hh,Matrix.mul_sub,Matrix.mul_one,Matrix.sub_mul,hW,he]
    have hn := Finset.sum_nonneg (s := Finset.univ)
      (fun i _ => sq_nonneg ‖((1-P)*W : Frame 𝕜 n d) i k‖)
    rw [← column_energy,hq,Matrix.sub_apply,Matrix.one_apply_eq,map_sub,one_re,column_energy] at hn
    exact sub_nonneg.mp hn

theorem diagonal_distances (hU : IsParseval U) (hW : IsParseval W)
    {s : Fin d → ℝ} (hs : ∀ j, 0 ≤ s j) (h : Uᴴ * W = rd 𝕜 s) :
    (∀ k, 0 ≤ s k ∧ s k ≤ 1) ∧
    sqDist U W = 2 * ∑ j, (1-s j) ∧
    sqDist (frameProjection U) (frameProjection W) = 2 * ∑ j, (1-s j^2) := by
  refine ⟨?_,?_,?_⟩
  · intro k
    obtain ⟨h₁,h₂,h₃⟩ := projected_column hU hW h k
    have hk := (h₁.trans h₂).trans_le h₃
    exact ⟨hs k,by nlinarith only [hk]⟩
  · rw [distance_expansion,parseval_frobSq hU,parseval_frobSq hW,h,rd_trace,
      Finset.sum_sub_distrib,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
    ring
  · rw [projection_overlap hU hW,h,rd_frobSq,Finset.sum_sub_distrib,
      Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
    ring

/-- The same two distances expressed in the original coordinates of U. -/
theorem overlap_svd (hU : IsParseval U) (hW : IsParseval W) :
    ∃ (A B : Mat 𝕜 d) (s : Fin d → ℝ), Aᴴ*A = 1 ∧ A*Aᴴ = 1 ∧ Bᴴ*B = 1 ∧ B*Bᴴ = 1 ∧
      (∀ j, 0 ≤ s j ∧ s j ≤ 1) ∧ Uᴴ*W = A * rd 𝕜 s * Bᴴ ∧
      Uᴴ*(W*B*Aᴴ) = A * rd 𝕜 s * Aᴴ ∧
      sqDist U (W*B*Aᴴ) = 2*∑ j, (1-s j) ∧
      sqDist (frameProjection U) (frameProjection W) = 2*∑ j, (1-s j^2) := by
  obtain ⟨A,B,s,ht,ha,hbt,hb,hs,h,hdiag⟩ := overlap_coordinates U W
  obtain ⟨hu,hd,hD⟩ := diagonal_distances (hU.mul_unitary A ht) (hW.mul_unitary B hbt) hs hdiag
  rw [frameProjection_mul_unitary _ _ ha,frameProjection_mul_unitary _ _ hb] at hD
  refine ⟨A,B,s,ht,ha,hbt,hb,hu,h,?_,?_,hD⟩
  · rw [← Matrix.mul_assoc Uᴴ,← Matrix.mul_assoc Uᴴ,h,Matrix.mul_assoc _ Bᴴ B,hbt,
      Matrix.mul_one]
  · rw [← sqDist_mul_unitary U _ A ha,Matrix.mul_assoc _ Aᴴ A,ht,Matrix.mul_one]
    exact hd

end
end Paulsen.Dec23
