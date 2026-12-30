module

public import Paulsen.Dec23.Normalization
public import Paulsen.Dec23.RankReduction

@[expose] public section

/-! From G to F, with the full squared distance and no restriction ε < 1. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {ε δ : ℝ} {t : Fin n → ℝ} {X : Frame 𝕜 n d}

theorem frame_from_min {C : ℝ} (hf : Feasible 𝕜 d t) (hdn : d ≤ n)
    (he : 0 < ε) (hX : IsNearlyParseval ε X) (hne : RowsClose t ε X)
    (hc : 0 ≤ C)
    (corr : ∀ P : Mat 𝕜 n, IsRankProjection d P → ∀ η : ℝ, 0 < η →
      (∀ i, |p P i-t i| ≤ η*t i) → projectionMin d t P ≤ C*η*d) :
    ∃ W : Frame 𝕜 n d, IsParseval W ∧ (∀ i, rowNormSq W i = t i) ∧
      frameMin t X ≤ sqDist W X ∧ sqDist W X ≤ (2*C+3)*ε*d := by
  obtain ⟨U,hU,hu,hcost⟩ := normalize hf hdn he.le hX hne
  have hP := parseval_projection hU
  obtain ⟨hlo,hhi⟩ := hf.min_bounds hP
  have hs : (1-ε)*projectionMin d t (frameProjection U) ≤ 2*C*ε*d := by
    by_cases h : ε < 1
    · have hp := sub_pos.mpr h
      have hr (i : Fin n) : |p (frameProjection U) i-t i| ≤ 2*ε/(1-ε)*t i := by
        rw [frameProjection_diagonal, div_mul_eq_mul_div]
        apply (le_div_iff₀ hp).mpr
        rw [mul_comm]
        exact hu i
      apply (mul_le_mul_of_nonneg_left (corr _ hP _ (by positivity) hr) hp.le).trans
      exact le_of_eq (by field_simp)
    · exact (mul_nonpos_of_nonpos_of_nonneg (sub_nonpos.mpr (le_of_not_gt h)) hlo).trans
        (by positivity)
  obtain ⟨W,hW,hw,hm⟩ := frameMin_attained X hf.frames
  refine ⟨W,hW,hw,?_,?_⟩
  · rw [sqDist_symm,hm]
  · rw [sqDist_symm,hm]
    linarith only [hcost,(frame_projection_minima hf hU).1,hs,
      mul_le_mul_of_nonneg_left hhi he.le]

/-- Theorem 1.1 and its complex analogue. -/
theorem frame_bound (hd : 0 < d) (hdn : d ≤ n) (he : 0 < ε)
    (hX : IsNearlyEqualNormParseval ε X) :
    ∃ W : Frame 𝕜 n d, IsEqualNormParseval W ∧ F X ≤ sqDist W X ∧
      sqDist W X ≤ 37*ε*d := by
  have corr (P : Mat 𝕜 n) (hP : IsRankProjection d P) (η : ℝ) (hη : 0 < η)
      (hn : ∀ i, |p P i-flat n d i| ≤ η*flat n d i) :
      projectionMin d (flat n d) P ≤ 17*η*d := by
    rw [← G_eq hP]
    exact projection_correction hd hdn hP hη hn
  obtain ⟨W,hW,hw,hf,hb⟩ := frame_from_min (flat_feasible 𝕜 hd hdn) hdn he hX.1 hX.2
    (by norm_num : (0:ℝ) ≤ 17) corr
  exact ⟨W,⟨hW,hw⟩,hf,by norm_num at hb; exact hb⟩


theorem target_frame_bound (b : Target n d)
    (he : 0 < ε) (hX : IsNearlyParseval ε X) (hne : RowsClose b ε X) :
    ∃ W : Frame 𝕜 n d, IsParseval W ∧ (∀ i, rowNormSq W i = b i) ∧
      frameMin b X ≤ sqDist W X ∧ sqDist W X ≤ (16/b.η+5)*ε*d := by
  have hf : Feasible 𝕜 d b := by
    obtain ⟨R,hR,hr,_⟩ := target_projection_bound b _
      (parseval_projection (seed_parseval (𝕜 := 𝕜) b.d_le))
    exact ⟨R,hR,hr⟩
  have h := b.pos
  rw [show 16/b.η+5 = 2*(8/b.η+1)+3 by ring]
  exact frame_from_min hf b.d_le he hX hne (by positivity)
    (fun _ hP _ hδ hne => relative_min b hP hδ.le hne)

theorem prescribed_frame_bound (hd : 0 < d) (hdn : d ≤ n)
    (ht : ∀ i, 0 ≤ t i) (hu : ∀ i, t i < 1) (hs : ∑ i, t i = (d : ℝ))
    (he : 0 < ε) (hX : IsNearlyParseval ε X) (hne : RowsClose t ε X) :
    ∃ W : Frame 𝕜 n d, IsParseval W ∧ (∀ i, rowNormSq W i = t i) ∧
      frameMin t X ≤ sqDist W X ∧ sqDist W X ≤ (16/gap t (hd.trans_le hdn)+5)*ε*d :=
  target_frame_bound (exactTarget t (hd.trans_le hdn) ht hu hs) he hX hne
end
end Paulsen.Dec23
