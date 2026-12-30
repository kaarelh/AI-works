module

public import Paulsen.Dec23.Reduction
public import Paulsen.Dec23.Corollaries

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
open scoped ComplexOrder

/-- Parseval matrices have spanning rows. No spanning assumption on a witness is hidden. -/
theorem rank_of_parseval {X : Frame 𝕜 n d} (h : IsParseval X) : X.rank = d := by
  have hh := Matrix.rank_mul_le_right Xᴴ X
  rw [h, Matrix.rank_one, Fintype.card_fin] at hh
  exact le_antisymm (by simpa using Matrix.rank_le_card_width X) hh

theorem real_theorem_1_1 (hd : 0 < d) (hdn : d < n) {ε : ℝ} (he : 0 < ε)
    (X : Matrix (Fin n) (Fin d) ℝ) (_span : X.rank = d)
    (hlo : (Xᵀ * X - (1-ε) • (1 : Mat ℝ d)).PosSemidef)
    (hhi : ((1+ε) • (1 : Mat ℝ d) - Xᵀ * X).PosSemidef)
    (hr : ∀ i, (1-ε)*((d:ℝ)/n) ≤ ∑ j, (X i j)^2 ∧
        (∑ j, (X i j)^2) ≤ (1+ε)*((d:ℝ)/n)) :
    ∃ W : Matrix (Fin n) (Fin d) ℝ, Wᵀ * W = 1 ∧ (∀ i, ∑ j, (W i j)^2 = ((d:ℝ)/n)) ∧
      F X ≤ (∑ i, ∑ j, (W i j - X i j)^2) ∧
      (∑ i, ∑ j, (W i j - X i j)^2) ≤ 37*ε*d := by
  rw [← conjTranspose_eq_transpose_of_trivial] at hlo hhi
  have hn : IsNearlyEqualNorm ε X := by
    simpa only [IsNearlyEqualNorm,rowNormSq,Real.norm_eq_abs,sq_abs] using hr
  obtain ⟨W,⟨hW,hw⟩,hf,hb⟩ := frame_bound hd hdn.le he (X := X) ⟨⟨hlo,hhi⟩,hn⟩
  exact ⟨W,by rw [← conjTranspose_eq_transpose_of_trivial,hW],
    by simpa only [IsEqualNorm,rowNormSq,Real.norm_eq_abs,sq_abs] using hw,
    by simpa only [sqDist,Real.norm_eq_abs,sq_abs] using hf,
    by simpa only [sqDist,Real.norm_eq_abs,sq_abs] using hb⟩

theorem real_theorem_1_2 (hd : 0 < d) (hdn : d < n) {ε : ℝ} (he : 0 < ε)
    (a : Fin n → ℝ) (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1) (hs : ∑ i, a i = (d : ℝ))
    (X : Matrix (Fin n) (Fin d) ℝ) (_span : X.rank = d)
    (hlo : (Xᵀ * X - (1-ε) • (1 : Mat ℝ d)).PosSemidef)
    (hhi : ((1+ε) • (1 : Mat ℝ d) - Xᵀ * X).PosSemidef)
    (hr : ∀ i, (1-ε)*a i ≤ ∑ j, (X i j)^2 ∧
        (∑ j, (X i j)^2) ≤ (1+ε)*a i) :
    ∃ W : Matrix (Fin n) (Fin d) ℝ, Wᵀ * W = 1 ∧ (∀ i, ∑ j, (W i j)^2 = a i) ∧
      frameMin a X ≤ (∑ i, ∑ j, (W i j - X i j)^2) ∧
      (∑ i, ∑ j, (W i j - X i j)^2) ≤ (16/gap a (hd.trans hdn)+5)*ε*d := by
  rw [← conjTranspose_eq_transpose_of_trivial] at hlo hhi
  have hn : RowsClose a ε X := by
    simpa only [RowsClose,rowNormSq,Real.norm_eq_abs,sq_abs] using hr
  obtain ⟨W,hW,hw,hf,hb⟩ := prescribed_frame_bound hd hdn.le ha hu hs he ⟨hlo,hhi⟩ hn
  exact ⟨W,by rw [← conjTranspose_eq_transpose_of_trivial,hW],
    by simpa only [rowNormSq,Real.norm_eq_abs,sq_abs] using hw,
    by simpa only [sqDist,Real.norm_eq_abs,sq_abs] using hf,
    by simpa only [sqDist,Real.norm_eq_abs,sq_abs] using hb⟩

theorem real_theorem_1_3 (_hd : 0 < d) (_hdn : d < n)
    (a : Fin n → ℝ) (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) {ε : ℝ} (he : 0 < ε) (he' : ε ≤ 1)
    (n₁ : ℕ) (_h₁ : 1 ≤ n₁) (_h₂ : n₁ < n) :
    let S := (Finset.univ : Finset (Fin n)).filter fun i => i.val < n₁
    let r := (∑ i ∈ S, a i) - ⌊∑ i ∈ S, a i⌋₊
    let Δ := min (∑ i ∈ Sᶜ, ε*a i) (∑ i ∈ S, min (ε*a i) (1-a i))
    ∃ U : Matrix (Fin n) (Fin d) ℝ, Uᵀ * U = 1 ∧
      (∀ i, (1-ε)*a i ≤ ∑ j, (U i j)^2 ∧
        (∑ j, (U i j)^2) ≤ (1+ε)*a i) ∧
      (Real.sqrt (r+Δ)-Real.sqrt r)^2/2 ≤ frameMin a U ∧
      (r = 0 → Δ/2 ≤ frameMin a U) := by
  let S := (Finset.univ : Finset (Fin n)).filter fun i => i.val < n₁
  obtain ⟨U,hU,hr,hf,hb⟩ := prescribed_lower ℝ ha hu hs he he' S
  rw [transfer_eq_delta hs] at hf hb
  exact ⟨U,by rw [← conjTranspose_eq_transpose_of_trivial,hU],
    by simpa only [RowsClose,rowNormSq,Real.norm_eq_abs,sq_abs] using hr,hf,hb⟩

theorem real_theorem_1_3_equal (hd : 2 ≤ d) (hn : d < n) {ε : ℝ}
    (he : 0 < ε) (he' : ε ≤ 1) :
    ∃ U : Matrix (Fin n) (Fin d) ℝ, Uᵀ * U = 1 ∧
      (∀ i, (1-ε)*((d:ℝ)/n) ≤ ∑ j, (U i j)^2 ∧
        (∑ j, (U i j)^2) ≤ (1+ε)*((d:ℝ)/n)) ∧
      (1 < d.gcd n → min (ε*d) ((n:ℝ)-d)/6 ≤ F U) ∧
      (d.gcd n = 1 → min (n*ε^2*d) (min (ε*d) ((n:ℝ)-d))/96 ≤ F U) := by
  obtain ⟨U,hU,hr,hf,hb⟩ := equal_lower ℝ hd hn he he'
  exact ⟨U,by rw [← conjTranspose_eq_transpose_of_trivial,hU],
    by simpa only [IsNearlyEqualNorm,rowNormSq,Real.norm_eq_abs,sq_abs] using hr,hf,hb⟩

theorem real_theorem_2_1 (_hd : 0 < d) (hdn : d < n)
    (a : Fin n → ℝ) (ha : ∀ i, a i ∈ Set.Ico (0:ℝ) 1) (hs : ∑ i, a i = (d : ℝ))
    (C : ℝ) (hC : 0 < C)
    (corr : ∀ δ : ℝ, 0 < δ → ∀ P : Matrix (Fin n) (Fin n) ℝ,
      Pᵀ = P → P * P = P → P.rank = d →
      (∀ i, (1-δ)*a i ≤ P i i ∧ P i i ≤ (1+δ)*a i) → projectionMin d a P ≤ C*δ*d)
    {ε : ℝ} (he : 0 < ε) (X : Matrix (Fin n) (Fin d) ℝ) (_span : X.rank = d)
    (hlo : (Xᵀ * X - (1-ε) • (1 : Mat ℝ d)).PosSemidef)
    (hhi : ((1+ε) • (1 : Mat ℝ d) - Xᵀ * X).PosSemidef)
    (hr : ∀ i, |(∑ j, (X i j)^2) - a i| ≤ ε*a i) :
    frameMin a X ≤ (2*C+3)*ε*d := by
  rw [← conjTranspose_eq_transpose_of_trivial] at hlo hhi
  refine projections_to_frames hdn.le (fun i => ⟨(ha i).1,(ha i).2.le⟩) hs hC ?_ he ⟨hlo,hhi⟩ ?_
  · intro δ hδ P hp h
    obtain ⟨h₁,h₂,h₃⟩ := isRankProjection_iff.mp hp
    exact corr δ hδ P (by rw [← conjTranspose_eq_transpose_of_trivial,h₁]) h₂ h₃ h
  · intro i
    obtain ⟨hl,hu⟩ := abs_le.mp (hr i)
    simp only [rowNormSq,Real.norm_eq_abs,sq_abs]
    constructor <;> linarith only [hl,hu]

theorem real_theorem_3_1 (hd : 0 < d) (hdn : d < n) (a : Fin n → ℝ)
    (ht : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1) (hs : ∑ i, a i = (d : ℝ))
    (P : Matrix (Fin n) (Fin n) ℝ) (ha : Pᵀ = P) (hi : P * P = P) (hr : P.rank = d) :
    ∃ R : Matrix (Fin n) (Fin n) ℝ, Rᵀ = R ∧ R * R = R ∧ R.rank = d ∧
      (∀ i, R i i = a i) ∧
      projectionMin d a P ≤ (∑ i, ∑ j, (R i j - P i j)^2) ∧
      (∑ i, ∑ j, (R i j - P i j)^2) ≤
        16 / gap a (hd.trans hdn) * Real.sqrt ((d : ℝ) * ∑ i, (Real.sqrt (P i i) - Real.sqrt (a i))^2) := by
  rw [← conjTranspose_eq_transpose_of_trivial] at ha
  have hP : IsRankProjection d P := isRankProjection_iff.mpr ⟨ha,hi,hr⟩
  obtain ⟨R,hR,he,hg,hl⟩ := projection_bound a (hd.trans hdn) ht hu hs hP
  refine ⟨R,by rw [← conjTranspose_eq_transpose_of_trivial,hR.1],hR.2.1,(isRankProjection_iff.mp hR).2.2,?_,?_,?_⟩
  · exact he
  · simpa only [sqDist,Real.norm_eq_abs,sq_abs] using! hg.le
  · simpa only [sqDist,Real.norm_eq_abs,sq_abs] using! hl

theorem complex_theorem_1_1 (hd : 0 < d) (hdn : d < n) {ε : ℝ} (he : 0 < ε)
    (X : Matrix (Fin n) (Fin d) ℂ) (_span : X.rank = d)
    (hlo : (Xᴴ * X - (1-ε) • (1 : Mat ℂ d)).PosSemidef)
    (hhi : ((1+ε) • (1 : Mat ℂ d) - Xᴴ * X).PosSemidef)
    (hr : ∀ i, (1-ε)*((d:ℝ)/n) ≤ ∑ j, ‖X i j‖^2 ∧
        (∑ j, ‖X i j‖^2) ≤ (1+ε)*((d:ℝ)/n)) :
    ∃ W : Matrix (Fin n) (Fin d) ℂ, Wᴴ * W = 1 ∧ (∀ i, ∑ j, ‖W i j‖^2 = ((d:ℝ)/n)) ∧
      F X ≤ (∑ i, ∑ j, ‖W i j - X i j‖^2) ∧
      (∑ i, ∑ j, ‖W i j - X i j‖^2) ≤ 37*ε*d := by
  have hn : IsNearlyEqualNorm ε X := by
    simpa only [IsNearlyEqualNorm,rowNormSq] using hr
  obtain ⟨W,⟨hW,hw⟩,hf,hb⟩ := frame_bound hd hdn.le he (X := X) ⟨⟨hlo,hhi⟩,hn⟩
  exact ⟨W,hW,
    by simpa only [IsEqualNorm,rowNormSq] using hw,
    by simpa only [sqDist] using hf,
    by simpa only [sqDist] using hb⟩

theorem complex_theorem_1_2 (hd : 0 < d) (hdn : d < n) {ε : ℝ} (he : 0 < ε)
    (a : Fin n → ℝ) (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1) (hs : ∑ i, a i = (d : ℝ))
    (X : Matrix (Fin n) (Fin d) ℂ) (_span : X.rank = d)
    (hlo : (Xᴴ * X - (1-ε) • (1 : Mat ℂ d)).PosSemidef)
    (hhi : ((1+ε) • (1 : Mat ℂ d) - Xᴴ * X).PosSemidef)
    (hr : ∀ i, (1-ε)*a i ≤ ∑ j, ‖X i j‖^2 ∧
        (∑ j, ‖X i j‖^2) ≤ (1+ε)*a i) :
    ∃ W : Matrix (Fin n) (Fin d) ℂ, Wᴴ * W = 1 ∧ (∀ i, ∑ j, ‖W i j‖^2 = a i) ∧
      frameMin a X ≤ (∑ i, ∑ j, ‖W i j - X i j‖^2) ∧
      (∑ i, ∑ j, ‖W i j - X i j‖^2) ≤ (16/gap a (hd.trans hdn)+5)*ε*d := by
  have hn : RowsClose a ε X := by
    simpa only [RowsClose,rowNormSq] using hr
  obtain ⟨W,hW,hw,hf,hb⟩ := prescribed_frame_bound hd hdn.le ha hu hs he ⟨hlo,hhi⟩ hn
  exact ⟨W,hW,
    by simpa only [rowNormSq] using hw,
    by simpa only [sqDist] using hf,
    by simpa only [sqDist] using hb⟩

theorem complex_theorem_1_3 (_hd : 0 < d) (_hdn : d < n)
    (a : Fin n → ℝ) (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) {ε : ℝ} (he : 0 < ε) (he' : ε ≤ 1)
    (n₁ : ℕ) (_h₁ : 1 ≤ n₁) (_h₂ : n₁ < n) :
    let S := (Finset.univ : Finset (Fin n)).filter fun i => i.val < n₁
    let r := (∑ i ∈ S, a i) - ⌊∑ i ∈ S, a i⌋₊
    let Δ := min (∑ i ∈ Sᶜ, ε*a i) (∑ i ∈ S, min (ε*a i) (1-a i))
    ∃ U : Matrix (Fin n) (Fin d) ℂ, Uᴴ * U = 1 ∧
      (∀ i, (1-ε)*a i ≤ ∑ j, ‖U i j‖^2 ∧
        (∑ j, ‖U i j‖^2) ≤ (1+ε)*a i) ∧
      (Real.sqrt (r+Δ)-Real.sqrt r)^2/2 ≤ frameMin a U ∧
      (r = 0 → Δ/2 ≤ frameMin a U) := by
  let S := (Finset.univ : Finset (Fin n)).filter fun i => i.val < n₁
  obtain ⟨U,hU,hr,hf,hb⟩ := prescribed_lower ℂ ha hu hs he he' S
  rw [transfer_eq_delta hs] at hf hb
  exact ⟨U,hU,
    by simpa only [RowsClose,rowNormSq] using hr,hf,hb⟩

theorem complex_theorem_1_3_equal (hd : 2 ≤ d) (hn : d < n) {ε : ℝ}
    (he : 0 < ε) (he' : ε ≤ 1) :
    ∃ U : Matrix (Fin n) (Fin d) ℂ, Uᴴ * U = 1 ∧
      (∀ i, (1-ε)*((d:ℝ)/n) ≤ ∑ j, ‖U i j‖^2 ∧
        (∑ j, ‖U i j‖^2) ≤ (1+ε)*((d:ℝ)/n)) ∧
      (1 < d.gcd n → min (ε*d) ((n:ℝ)-d)/6 ≤ F U) ∧
      (d.gcd n = 1 → min (n*ε^2*d) (min (ε*d) ((n:ℝ)-d))/96 ≤ F U) := by
  obtain ⟨U,hU,hr,hf,hb⟩ := equal_lower ℂ hd hn he he'
  exact ⟨U,hU,
    by simpa only [IsNearlyEqualNorm,rowNormSq] using hr,hf,hb⟩

theorem complex_theorem_2_1 (_hd : 0 < d) (hdn : d < n)
    (a : Fin n → ℝ) (ha : ∀ i, a i ∈ Set.Ico (0:ℝ) 1) (hs : ∑ i, a i = (d : ℝ))
    (C : ℝ) (hC : 0 < C)
    (corr : ∀ δ : ℝ, 0 < δ → ∀ P : Matrix (Fin n) (Fin n) ℂ,
      Pᴴ = P → P * P = P → P.rank = d →
      (∀ i, (1-δ)*a i ≤ (P i i).re ∧ (P i i).re ≤ (1+δ)*a i) → projectionMin d a P ≤ C*δ*d)
    {ε : ℝ} (he : 0 < ε) (X : Matrix (Fin n) (Fin d) ℂ) (_span : X.rank = d)
    (hlo : (Xᴴ * X - (1-ε) • (1 : Mat ℂ d)).PosSemidef)
    (hhi : ((1+ε) • (1 : Mat ℂ d) - Xᴴ * X).PosSemidef)
    (hr : ∀ i, |(∑ j, ‖X i j‖^2) - a i| ≤ ε*a i) :
    frameMin a X ≤ (2*C+3)*ε*d := by
  refine projections_to_frames hdn.le (fun i => ⟨(ha i).1,(ha i).2.le⟩) hs hC ?_ he ⟨hlo,hhi⟩ ?_
  · intro δ hδ P hp h
    obtain ⟨h₁,h₂,h₃⟩ := isRankProjection_iff.mp hp
    exact corr δ hδ P h₁ h₂ h₃ h
  · intro i
    obtain ⟨hl,hu⟩ := abs_le.mp (hr i)
    simp only [rowNormSq]
    constructor <;> linarith only [hl,hu]

theorem complex_theorem_3_1 (hd : 0 < d) (hdn : d < n) (a : Fin n → ℝ)
    (ht : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1) (hs : ∑ i, a i = (d : ℝ))
    (P : Matrix (Fin n) (Fin n) ℂ) (ha : Pᴴ = P) (hi : P * P = P) (hr : P.rank = d) :
    ∃ R : Matrix (Fin n) (Fin n) ℂ, Rᴴ = R ∧ R * R = R ∧ R.rank = d ∧
      (∀ i, R i i = (a i : ℂ)) ∧
      projectionMin d a P ≤ (∑ i, ∑ j, ‖R i j - P i j‖^2) ∧
      (∑ i, ∑ j, ‖R i j - P i j‖^2) ≤
        16 / gap a (hd.trans hdn) * Real.sqrt ((d : ℝ) * ∑ i, (Real.sqrt ((P i i).re) - Real.sqrt (a i))^2) := by
  have hP : IsRankProjection d P := isRankProjection_iff.mpr ⟨ha,hi,hr⟩
  obtain ⟨R,hR,he,hg,hl⟩ := projection_bound a (hd.trans hdn) ht hu hs hP
  refine ⟨R,hR.1,hR.2.1,(isRankProjection_iff.mp hR).2.2,?_,?_,?_⟩
  · intro i; rw [← hR.diag_eq,he]; rfl
  · simpa only [sqDist] using! hg.le
  · simpa only [sqDist] using! hl

end
end Paulsen.Dec23
