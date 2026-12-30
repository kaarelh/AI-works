module

public import Paulsen.Dec23.PrintedReduction
public import Paulsen.Dec23.OneColumn

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

open scoped ComplexOrder
namespace Printed

/-! Statements changed on December 29. The prescribed part of 1.3 and Theorem 3.1
keep their signatures in StatementCheck, as do the sharper earlier bounds. -/

theorem real_theorem_1_1 (hd : 0 < d) (hdn : d < n) {ε : ℝ} (he : 0 < ε)
    (X : Matrix (Fin n) (Fin d) ℝ) (_span : X.rank = d)
    (hlo : (Xᵀ * X - (1-ε) • (1 : Mat ℝ d)).PosSemidef)
    (hhi : ((1+ε) • (1 : Mat ℝ d) - Xᵀ * X).PosSemidef)
    (hr : ∀ i, (1-ε)*((d:ℝ)/n) ≤ ∑ j, (X i j)^2 ∧
        (∑ j, (X i j)^2) ≤ (1+ε)*((d:ℝ)/n)) :
    ∃ W : Matrix (Fin n) (Fin d) ℝ, Wᵀ * W = 1 ∧ (∀ i, ∑ j, (W i j)^2 = ((d:ℝ)/n)) ∧
      F X ≤ (∑ i, ∑ j, (W i j - X i j)^2) ∧
      (∑ i, ∑ j, (W i j - X i j)^2) ≤ 39*ε*d := by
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
      (∑ i, ∑ j, (W i j - X i j)^2) ≤ (16/gap a (hd.trans hdn)+7)*ε*d := by
  rw [← conjTranspose_eq_transpose_of_trivial] at hlo hhi
  have hn : RowsClose a ε X := by
    simpa only [RowsClose,rowNormSq,Real.norm_eq_abs,sq_abs] using hr
  obtain ⟨W,hW,hw,hf,hb⟩ := prescribed_frame_bound hd hdn.le ha hu hs he ⟨hlo,hhi⟩ hn
  exact ⟨W,by rw [← conjTranspose_eq_transpose_of_trivial,hW],
    by simpa only [rowNormSq,Real.norm_eq_abs,sq_abs] using hw,
    by simpa only [sqDist,Real.norm_eq_abs,sq_abs] using hf,
    by simpa only [sqDist,Real.norm_eq_abs,sq_abs] using hb⟩

theorem real_theorem_1_3_equal (hd : 0 < d) (hn : d < n) {ε : ℝ}
    (he : 0 < ε) (he' : ε ≤ 1) :
    ∃ U : Matrix (Fin n) (Fin d) ℝ, Uᵀ * U = 1 ∧
      (∀ i, (1-ε)*((d:ℝ)/n) ≤ ∑ j, (U i j)^2 ∧
        (∑ j, (U i j)^2) ≤ (1+ε)*((d:ℝ)/n)) ∧
      (1 < d.gcd n → min (ε*d) ((n:ℝ)-d)/6 ≤ F U) ∧
      (d.gcd n = 1 → 2 ≤ d → min (n*ε^2*d) (min (ε*d) ((n:ℝ)-d))/96 ≤ F U) ∧
      (d = 1 → ε^2/6 ≤ F U) := by
  obtain ⟨U,hU,hr,hf,hb,h₁⟩ := equal_lower_all ℝ hd hn he he'
  exact ⟨U,by rw [← conjTranspose_eq_transpose_of_trivial,hU],
    by simpa only [IsNearlyEqualNorm,rowNormSq,Real.norm_eq_abs,sq_abs] using hr,hf,hb,h₁⟩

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
    frameMin a X ≤ (2*C+5)*ε*d := by
  rw [← conjTranspose_eq_transpose_of_trivial] at hlo hhi
  refine projections_to_frames hdn.le (fun i => ⟨(ha i).1,(ha i).2.le⟩) hs hC ?_ he ⟨hlo,hhi⟩ ?_
  · intro δ hδ P hp h
    obtain ⟨h₁,h₂,h₃⟩ := isRankProjection_iff.mp hp
    exact corr δ hδ P (by rw [← conjTranspose_eq_transpose_of_trivial,h₁]) h₂ h₃ h
  · intro i
    obtain ⟨hl,hu⟩ := abs_le.mp (hr i)
    simp only [rowNormSq,Real.norm_eq_abs,sq_abs]
    constructor <;> linarith only [hl,hu]

theorem complex_theorem_1_1 (hd : 0 < d) (hdn : d < n) {ε : ℝ} (he : 0 < ε)
    (X : Matrix (Fin n) (Fin d) ℂ) (_span : X.rank = d)
    (hlo : (Xᴴ * X - (1-ε) • (1 : Mat ℂ d)).PosSemidef)
    (hhi : ((1+ε) • (1 : Mat ℂ d) - Xᴴ * X).PosSemidef)
    (hr : ∀ i, (1-ε)*((d:ℝ)/n) ≤ ∑ j, ‖X i j‖^2 ∧
        (∑ j, ‖X i j‖^2) ≤ (1+ε)*((d:ℝ)/n)) :
    ∃ W : Matrix (Fin n) (Fin d) ℂ, Wᴴ * W = 1 ∧ (∀ i, ∑ j, ‖W i j‖^2 = ((d:ℝ)/n)) ∧
      F X ≤ (∑ i, ∑ j, ‖W i j - X i j‖^2) ∧
      (∑ i, ∑ j, ‖W i j - X i j‖^2) ≤ 39*ε*d := by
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
      (∑ i, ∑ j, ‖W i j - X i j‖^2) ≤ (16/gap a (hd.trans hdn)+7)*ε*d := by
  have hn : RowsClose a ε X := by
    simpa only [RowsClose,rowNormSq] using hr
  obtain ⟨W,hW,hw,hf,hb⟩ := prescribed_frame_bound hd hdn.le ha hu hs he ⟨hlo,hhi⟩ hn
  exact ⟨W,hW,
    by simpa only [rowNormSq] using hw,
    by simpa only [sqDist] using hf,
    by simpa only [sqDist] using hb⟩

theorem complex_theorem_1_3_equal (hd : 0 < d) (hn : d < n) {ε : ℝ}
    (he : 0 < ε) (he' : ε ≤ 1) :
    ∃ U : Matrix (Fin n) (Fin d) ℂ, Uᴴ * U = 1 ∧
      (∀ i, (1-ε)*((d:ℝ)/n) ≤ ∑ j, ‖U i j‖^2 ∧
        (∑ j, ‖U i j‖^2) ≤ (1+ε)*((d:ℝ)/n)) ∧
      (1 < d.gcd n → min (ε*d) ((n:ℝ)-d)/6 ≤ F U) ∧
      (d.gcd n = 1 → 2 ≤ d → min (n*ε^2*d) (min (ε*d) ((n:ℝ)-d))/96 ≤ F U) ∧
      (d = 1 → ε^2/6 ≤ F U) := by
  obtain ⟨U,hU,hr,hf,hb,h₁⟩ := equal_lower_all ℂ hd hn he he'
  exact ⟨U,hU,
    by simpa only [IsNearlyEqualNorm,rowNormSq] using hr,hf,hb,h₁⟩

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
    frameMin a X ≤ (2*C+5)*ε*d := by
  refine projections_to_frames hdn.le (fun i => ⟨(ha i).1,(ha i).2.le⟩) hs hC ?_ he ⟨hlo,hhi⟩ ?_
  · intro δ hδ P hp h
    obtain ⟨h₁,h₂,h₃⟩ := isRankProjection_iff.mp hp
    exact corr δ hδ P h₁ h₂ h₃ h
  · intro i
    obtain ⟨hl,hu⟩ := abs_le.mp (hr i)
    simp only [rowNormSq]
    constructor <;> linarith only [hl,hu]

end Printed

end
end Paulsen.Dec23
