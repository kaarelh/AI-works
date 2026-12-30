module

public import Paulsen.Dec23.FrameBound
public import Paulsen.Dec23.Seed

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {X : Frame 𝕜 n d} {t : Fin n → ℝ} {ε C : ℝ}

/-- The hypothesis of Theorem 2.1, with the original two-sided bounds. -/
def ProjectionEstimate (𝕜 : Type*) [RCLike 𝕜] (d : ℕ) (t : Fin n → ℝ) (C : ℝ) :=
  ∀ δ : ℝ, 0 < δ → ∀ P : Mat 𝕜 n, IsRankProjection d P →
    (∀ i, (1-δ)*t i ≤ p P i ∧ p P i ≤ (1+δ)*t i) → projectionMin d t P ≤ C * δ * d

theorem projections_to_frames (hdn : d ≤ n) (ht : ∀ i, t i ∈ Set.Icc (0:ℝ) 1)
    (hs : ∑ i, t i = (d : ℝ)) (hC : 0 < C) (corr : ProjectionEstimate 𝕜 d t C)
    (he : 0 < ε) (hX : IsNearlyParseval ε X) (hne : RowsClose t ε X) :
    frameMin t X ≤ (2*C+3)*ε*d := by
  have hf := feasible_closed 𝕜 hdn ht hs
  obtain ⟨W,_,_,hm,hb⟩ := frame_from_min hf hdn he hX hne hC.le (by
    intro P hP δ hδ h
    apply corr δ hδ P hP
    intro i
    obtain ⟨h₁,h₂⟩ := abs_le.mp (h i)
    constructor <;> linarith only [h₁,h₂])
  exact hm.trans hb

theorem projection_distance {P R : Mat 𝕜 n}
    (hP : IsRankProjection d P) (hR : IsRankProjection d R) :
    frobSq P = (d : ℝ) ∧ sqDist P R = 2*d - 2*re (trace (Pᴴ * R)) ∧ sqDist P R ≤ 2*d := by
  refine ⟨by rw [frobSq,hP.1,hP.2.1,hP.2.2,natCast_re],?_,?_⟩
  · have h := cost_eq_rank_sub_inner hP hR
    rw [hP.1]
    unfold cost at h
    linarith
  · have h := cost_le_rank hP hR
    unfold cost at h
    linarith

theorem minima_closed (hdn : d ≤ n) (ht : ∀ i, t i ∈ Set.Icc (0:ℝ) 1)
    (hs : ∑ i, t i = (d : ℝ)) (X : Frame 𝕜 n d) (P : Mat 𝕜 n) :
    (∃ W : Frame 𝕜 n d, IsParseval W ∧ (∀ i, rowNormSq W i = t i) ∧
      sqDist X W = frameMin t X) ∧
    (∃ R : Mat 𝕜 n, IsRankProjection d R ∧ (∀ i, p R i = t i) ∧
      sqDist P R = projectionMin d t P) := by
  have hf := feasible_closed 𝕜 hdn ht hs
  exact ⟨frameMin_attained X hf.frames,projectionMin_attained P hf⟩

end
end Paulsen.Dec23
