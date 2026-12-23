module

public import Paulsen.Dec23.Reduction

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {U W : Frame 𝕜 n d} {a : Fin n → ℝ}

theorem frameMin_unitary (hf : Feasible 𝕜 d a) (X : Frame 𝕜 n d) (V : Mat 𝕜 d)
    (ht : Vᴴ * V = 1) (hv : V * Vᴴ = 1) : frameMin a (X * V) = frameMin a X := by
  apply le_antisymm
  · obtain ⟨Y,hy,hr,he⟩ := frameMin_attained X hf.frames
    exact (frameMin_le (X*V) (hy.mul_unitary _ ht)
      (fun i => (rowNormSq_mul_unitary Y V hv i).trans (hr i))).trans_eq
      ((sqDist_mul_unitary X Y V hv).trans he)
  · obtain ⟨Y,hy,hr,he⟩ := frameMin_attained (X*V) hf.frames
    have ht' : Vᴴᴴ * Vᴴ = 1 := by rw [conjTranspose_conjTranspose,hv]
    have hv' : Vᴴ * Vᴴᴴ = 1 := by rw [conjTranspose_conjTranspose,ht]
    apply (frameMin_le X (hy.mul_unitary _ ht')
      (fun i => (rowNormSq_mul_unitary Y Vᴴ hv' i).trans (hr i))).trans_eq
    rw [← sqDist_mul_unitary _ _ V hv,Matrix.mul_assoc,ht,Matrix.mul_one,he]

/-- At a closest frame the column sign argument gives the paper's 0 ≤ cₖ ≤ 1. -/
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

/-- Writing the right singular basis and completed columns as the SVD of U*W. -/
theorem overlap_svd (hU : IsParseval U) (hW : IsParseval W) :
    ∃ (A B : Mat 𝕜 d) (s : Fin d → ℝ), Aᴴ*A = 1 ∧ A*Aᴴ = 1 ∧ Bᴴ*B = 1 ∧ B*Bᴴ = 1 ∧
      (∀ j, 0 ≤ s j ∧ s j ≤ 1) ∧ Uᴴ*W = A * rd 𝕜 s * Bᴴ ∧
      Uᴴ*(W*B*Aᴴ) = A * rd 𝕜 s * Aᴴ ∧
      sqDist U (W*B*Aᴴ) = 2*∑ j, (1-s j) ∧
      sqDist (frameProjection U) (frameProjection W) = 2*∑ j, (1-s j^2) := by
  let P := frameProjection W
  have hP := parseval_projection hW
  obtain ⟨A,v,ht,ha,hg⟩ := singular_basis (P * U)
  rw [Matrix.mul_assoc] at hg
  let Y := U * A
  have hY := hU.mul_unitary _ ht
  have hfix : P * (P * Y) = P * Y := by rw [← Matrix.mul_assoc,hP.2.1]
  obtain ⟨Z,hZ,hz,hf⟩ := complete_columns hP hfix hg
  let B := Wᴴ * Z
  let s := fun j => Real.sqrt (v j)
  have hw : W * B = Z := by
    change W * (Wᴴ * Z) = Z
    rw [← Matrix.mul_assoc,← show Z*Zᴴ = W*Wᴴ from hz,Matrix.mul_assoc,hZ,Matrix.mul_one]
  have hbt : Bᴴ * B = 1 := by
    have hx : (W*B)ᴴ*(W*B) = 1 := by rw [hw,hZ]
    rw [conjTranspose_mul W B,← Matrix.mul_assoc,Matrix.mul_assoc Bᴴ Wᴴ W,hW,Matrix.mul_one] at hx
    exact hx
  have hb : B * Bᴴ = 1 := by
    unfold B
    rw [conjTranspose_mul,conjTranspose_conjTranspose,← Matrix.mul_assoc,Matrix.mul_assoc Wᴴ Z Zᴴ,
      show Z*Zᴴ = W*Wᴴ from hz,← Matrix.mul_assoc,hW,Matrix.one_mul,hW]
  have hy : Yᴴ * Z = rd 𝕜 s := by
    have he : Zᴴ * P = Zᴴ := by
      rw [show P = Z*Zᴴ from hz.symm,← Matrix.mul_assoc,hZ,Matrix.one_mul]
    have h : Zᴴ * Y = rd 𝕜 s := by
      rw [← he,Matrix.mul_assoc,show P*Y = Z * rd 𝕜 s from hf,← Matrix.mul_assoc,hZ,Matrix.one_mul]
    rw [← rd_star s,← h,conjTranspose_mul Zᴴ Y,conjTranspose_conjTranspose]
  have hdiag : Uᴴ*Z = A*rd 𝕜 s := by
    rw [← hy,show Y = U*A from rfl,conjTranspose_mul,← Matrix.mul_assoc,← Matrix.mul_assoc,
      ha,Matrix.one_mul]
  have hc (j) : (∑ i, ‖Y i j - Z i j‖^2) = 2*(1-s j) := by
    rw [column_unscaled hY hZ,correlation,hy,rd,diagonal_apply_eq,ofReal_re]; ring
  have hv (j) : s j ^ 2 = v j :=
    Real.sq_sqrt (by rw [← right_column_energy hg j]; exact Finset.sum_nonneg fun _ _ => sq_nonneg _)
  refine ⟨A,B,s,ht,ha,hbt,hb,?_,?_,?_,?_,?_⟩
  · intro j
    have h := Finset.sum_nonneg (s := Finset.univ) (fun i _ => sq_nonneg ‖Y i j-Z i j‖)
    rw [hc] at h
    exact ⟨Real.sqrt_nonneg _,by linarith⟩
  · rw [← hdiag,Matrix.mul_assoc,← hw,Matrix.mul_assoc W B Bᴴ,hb,Matrix.mul_one]
  · rw [hw,← Matrix.mul_assoc,hdiag]
  · rw [hw,← sqDist_mul_unitary U (Z*Aᴴ) A ha,Matrix.mul_assoc Z Aᴴ A,ht,Matrix.mul_one,
      sqDist,Finset.sum_comm]
    exact (Finset.sum_congr rfl fun j _ => hc j).trans (Finset.mul_sum _ _ _).symm
  · have hid : trace (frameProjection Y * P) = trace (rd 𝕜 v) := by
      change trace (Y * Yᴴ * P) = _
      change (P*Y)ᴴ*(P*Y) = rd 𝕜 v at hg
      rw [Matrix.mul_assoc, trace_mul_comm Y, ← hg,conjTranspose_mul P Y,hP.1,← Matrix.mul_assoc (Yᴴ * P) P Y,
        Matrix.mul_assoc Yᴴ P P,hP.2.1]
    have hj := cost_eq_rank_sub_inner (parseval_projection hY) hP
    change cost (frameProjection Y) P = _ at hj
    rw [cost,hid,rd_trace,show Y = U*A from rfl,frameProjection_mul_unitary U A ha] at hj
    simp_rw [Finset.sum_sub_distrib,hv]
    rw [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,mul_one]
    change sqDist (frameProjection U) P = _
    linarith only [hj]

end
end Paulsen.Dec23
