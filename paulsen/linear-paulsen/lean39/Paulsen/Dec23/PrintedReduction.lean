module

public import Paulsen.Dec23.Polar
public import Paulsen.Dec23.Appendix

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

namespace Printed
variable {ε C : ℝ} {t : Fin n → ℝ} {X U : Frame 𝕜 n d}

/-- Claim 2.4. Compare the attaining projection in independent singular
coordinates, then expand the exact difference of squares at the attaining frame. -/
theorem svd_minima (hf : Feasible 𝕜 d t) (hU : IsParseval U) :
    frameMin t U ≤ projectionMin d t (frameProjection U) ∧
    projectionMin d t (frameProjection U) ≤ 2 * frameMin t U := by
  constructor
  · obtain ⟨R,hR,hr,he⟩ := projectionMin_attained (frameProjection U) hf
    obtain ⟨W,hW,hw⟩ := factor_projection hR
    obtain ⟨A,B,s,ht,ha,hbt,hb,hs,_,hdiag⟩ := overlap_coordinates U W
    have hY := hU.mul_unitary A ht
    have hZ := hW.mul_unitary B hbt
    obtain ⟨hu,hd,hD⟩ := diagonal_distances hY hZ hs hdiag
    rw [frameProjection_mul_unitary _ _ ha,frameProjection_mul_unitary _ _ hb,hw,he] at hD
    have hx (i : Fin n) : rowNormSq (W*B) i = t i := by
      rw [rowNormSq_mul_unitary _ _ hb,← frameProjection_diagonal,hw,hr]
    rw [← frameMin_unitary hf U A ht ha]
    apply (frameMin_le _ hZ hx).trans
    rw [hd,hD]
    apply mul_le_mul_of_nonneg_left _ (by norm_num)
    exact Finset.sum_le_sum fun j _ => sub_le_sub_left
      (by nlinarith [(hu j).1,(hu j).2] : s j ^ 2 ≤ s j) _
  · obtain ⟨W,hW,hw,he⟩ := frameMin_attained U hf.frames
    refine (projectionMin_le _ (parseval_projection hW)
      (fun i => by rw [frameProjection_diagonal,hw])).trans ?_
    rw [projection_distance_defect hU hW,he]
    exact sub_le_self _ (mul_nonneg (by norm_num) (frobSq_nonneg _))

theorem frame_from_min {C : ℝ} (hf : Feasible 𝕜 d t) (hdn : d ≤ n)
    (he : 0 < ε) (hX : IsNearlyParseval ε X) (hne : RowsClose t ε X)
    (hc : 0 ≤ C)
    (corr : ∀ P : Mat 𝕜 n, IsRankProjection d P → ∀ η : ℝ, 0 < η →
      (∀ i, |p P i-t i| ≤ η*t i) → projectionMin d t P ≤ C*η*d) :
    ∃ W : Frame 𝕜 n d, IsParseval W ∧ (∀ i, rowNormSq W i = t i) ∧
      frameMin t X ≤ sqDist W X ∧ sqDist W X ≤ (2*C+5)*ε*d := by
  obtain ⟨U,hU,hu,hcost⟩ := normalize_three hf hdn he.le hX hne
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
    linarith only [hcost,(svd_minima hf hU).1,hs,
      mul_le_mul_of_nonneg_left hhi he.le]

theorem projections_to_frames (hdn : d ≤ n) (ht : ∀ i, t i ∈ Set.Icc (0:ℝ) 1)
    (hs : ∑ i, t i = (d : ℝ)) (hC : 0 < C) (corr : ProjectionEstimate 𝕜 d t C)
    (he : 0 < ε) (hX : IsNearlyParseval ε X) (hne : RowsClose t ε X) :
    frameMin t X ≤ (2*C+5)*ε*d := by
  have hf := feasible_closed 𝕜 hdn ht hs
  obtain ⟨W,_,_,hm,hb⟩ := frame_from_min hf hdn he hX hne hC.le (by
    intro P hP δ hδ h
    apply corr δ hδ P hP
    intro i
    obtain ⟨h₁,h₂⟩ := abs_le.mp (h i)
    constructor <;> linarith only [h₁,h₂])
  exact hm.trans hb

/-- Theorem 1.1 and its complex analogue. -/
theorem frame_bound (hd : 0 < d) (hdn : d ≤ n) (he : 0 < ε)
    (hX : IsNearlyEqualNormParseval ε X) :
    ∃ W : Frame 𝕜 n d, IsEqualNormParseval W ∧ F X ≤ sqDist W X ∧
      sqDist W X ≤ 39*ε*d := by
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
      frameMin b X ≤ sqDist W X ∧ sqDist W X ≤ (16/b.η+7)*ε*d := by
  have hf : Feasible 𝕜 d b := by
    obtain ⟨R,hR,hr,_⟩ := target_projection_bound b _
      (parseval_projection (seed_parseval (𝕜 := 𝕜) b.d_le))
    exact ⟨R,hR,hr⟩
  have h := b.pos
  rw [show 16/b.η+7 = 2*(8/b.η+1)+5 by ring]
  exact frame_from_min hf b.d_le he hX hne (by positivity)
    (fun _ hP _ hδ hne => relative_min b hP hδ.le hne)

theorem prescribed_frame_bound (hd : 0 < d) (hdn : d ≤ n)
    (ht : ∀ i, 0 ≤ t i) (hu : ∀ i, t i < 1) (hs : ∑ i, t i = (d : ℝ))
    (he : 0 < ε) (hX : IsNearlyParseval ε X) (hne : RowsClose t ε X) :
    ∃ W : Frame 𝕜 n d, IsParseval W ∧ (∀ i, rowNormSq W i = t i) ∧
      frameMin t X ≤ sqDist W X ∧ sqDist W X ≤ (16/gap t (hd.trans_le hdn)+7)*ε*d :=
  target_frame_bound (exactTarget t (hd.trans_le hdn) ht hu hs) he hX hne

/-- Claim 2.3, including existence of exact targets from the stated row data. -/
theorem claim_2_3 (_hd : 0 < d) (hdn : d < n)
    (ht : ∀ i, t i ∈ Set.Ico (0:ℝ) 1) (hs : ∑ i, t i = (d : ℝ))
    (he : 0 < ε) (_span : X.rank = d) (hX : IsNearlyParseval ε X) (hr : RowsClose t ε X) :
    ∃ U : Frame 𝕜 n d, IsParseval U ∧
      (∀ i, (1-ε)*|rowNormSq U i - t i| ≤ 2*ε*t i) ∧
      frameMin t X ≤ frameMin t U + 3*ε*d := by
  have hf := feasible_closed 𝕜 hdn.le (fun i => ⟨(ht i).1,(ht i).2.le⟩) hs
  exact normalize_three hf hdn.le he.le hX hr

/-- Claim 2.4, for every factorization of the given projection. -/
theorem claim_2_4 (_hd : 0 < d) (hdn : d < n)
    (ht : ∀ i, t i ∈ Set.Ico (0:ℝ) 1) (hs : ∑ i, t i = (d : ℝ))
    {P : Mat 𝕜 n} (hP : IsRankProjection d P) :
    (∃ U : Frame 𝕜 n d, IsParseval U ∧ frameProjection U = P) ∧
    ∀ U : Frame 𝕜 n d, IsParseval U → frameProjection U = P →
      (∀ i, p P i = rowNormSq U i) ∧ frameMin t U ≤ projectionMin d t P ∧
      projectionMin d t P ≤ 2 * frameMin t U := by
  refine ⟨factor_projection hP,?_⟩
  intro U hU h
  rw [← h]
  have hf := feasible_closed 𝕜 hdn.le (fun i => ⟨(ht i).1,(ht i).2.le⟩) hs
  exact ⟨frameProjection_diagonal U,svd_minima hf hU⟩

end Printed

end
end Paulsen.Dec23
