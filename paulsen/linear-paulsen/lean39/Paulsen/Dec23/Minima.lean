module

public import Paulsen.Dec23.Compactness
public import Paulsen.Dec23.FrameBasic

@[expose] public section

/-! The minima F and G and their prescribed versions. Compactness supplies attainment. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {P R : Mat 𝕜 n} {U W : Frame 𝕜 n d} {t : Fin n → ℝ}

def flat (n d : ℕ) (_i : Fin n) := (d : ℝ) / n

def frameMin (t : Fin n → ℝ) (X : Frame 𝕜 n d) :=
  sInf ((fun W => sqDist X W) '' {W : Frame 𝕜 n d | IsParseval W ∧ ∀ i, rowNormSq W i = t i})

def projectionMin (d : ℕ) (t : Fin n → ℝ) (P : Mat 𝕜 n) :=
  sInf ((fun R => sqDist P R) '' {R : Mat 𝕜 n | IsRankProjection d R ∧ ∀ i, p R i = t i})

def F (X : Frame 𝕜 n d) := frameMin (flat n d) X
def G (P : Mat 𝕜 n) := projectionMin P.rank (flat n P.rank) P

theorem G_eq (hP : IsRankProjection d P) : G P = projectionMin d (flat n d) P := by
  rw [G, (isRankProjection_iff.mp hP).2.2]

theorem sqDist_nonneg (X Y : Frame 𝕜 n d) : 0 ≤ sqDist X Y :=
  Finset.sum_nonneg fun _ _ => Finset.sum_nonneg fun _ _ => sq_nonneg _

theorem sqDist_symm (X Y : Frame 𝕜 n d) : sqDist X Y = sqDist Y X := by
  apply Finset.sum_congr rfl
  intro i _
  apply Finset.sum_congr rfl
  intro j _
  rw [norm_sub_rev]

theorem frameMin_le (X : Frame 𝕜 n d) (hW : IsParseval W) (hw : ∀ i, rowNormSq W i = t i) :
    frameMin t X ≤ sqDist X W := by
  refine csInf_le ?_ ⟨W,⟨hW,hw⟩,rfl⟩
  exact ⟨0,by rintro _ ⟨Y,_,rfl⟩; exact sqDist_nonneg _ _⟩

theorem projectionMin_le (P : Mat 𝕜 n) (hR : IsRankProjection d R) (hr : ∀ i, p R i = t i) :
    projectionMin d t P ≤ sqDist P R := by
  refine csInf_le ?_ ⟨R,⟨hR,hr⟩,rfl⟩
  exact ⟨0,by rintro _ ⟨Y,_,rfl⟩; exact sqDist_nonneg _ _⟩

theorem frameMin_attained (X : Frame 𝕜 n d)
    (hne : ∃ W : Frame 𝕜 n d, IsParseval W ∧ ∀ i, rowNormSq W i = t i) :
    ∃ W : Frame 𝕜 n d, IsParseval W ∧ (∀ i, rowNormSq W i = t i) ∧
      sqDist X W = frameMin t X := by
  let C := {W : Frame 𝕜 n d | IsParseval W ∧ ∀ i, rowNormSq W i = t i}
  have h₁ : IsClosed {W : Frame 𝕜 n d | IsParseval W} :=
    isClosed_eq (f := fun W : Frame 𝕜 n d => Wᴴ * W) (by fun_prop) continuous_const
  have h₂ : IsClosed {W : Frame 𝕜 n d | ∀ i, rowNormSq W i = t i} := by
    simp only [Set.setOf_forall]
    apply isClosed_iInter
    intro i
    apply isClosed_eq
    · unfold rowNormSq; fun_prop
    · exact continuous_const
  have hC : IsCompact C := by
    have hc : IsCompact (Set.univ.pi (fun _ : Fin n =>
        Set.univ.pi (fun _ : Fin d => Metric.closedBall (0 : 𝕜) 1))) :=
      isCompact_univ_pi fun _ => isCompact_univ_pi fun _ => isCompact_closedBall _ _
    apply hc.of_isClosed_subset (h₁.inter h₂)
    intro W hW i _ j _
    rw [Metric.mem_closedBall, dist_zero_right]
    have h : ‖W i j‖ ^ 2 ≤ rowNormSq W i :=
      Finset.single_le_sum (f := fun k => ‖W i k‖ ^ 2)
        (fun k _ => sq_nonneg _) (Finset.mem_univ j)
    nlinarith [IsParseval.leverage_le_one hW.1 i]
  have hcont : Continuous (fun W => sqDist X W) := by unfold sqDist; fun_prop
  obtain ⟨W,hW,hw⟩ := hC.exists_isMinOn hne hcont.continuousOn
  exact ⟨W,hW.1,hW.2,le_antisymm (le_csInf ⟨_,W,hW,rfl⟩ (by
    rintro _ ⟨Y,hY,rfl⟩; exact hw hY)) (frameMin_le X hW.1 hW.2)⟩

theorem projectionMin_attained (P : Mat 𝕜 n)
    (hne : ∃ R : Mat 𝕜 n, IsRankProjection d R ∧ ∀ i, p R i = t i) :
    ∃ R : Mat 𝕜 n, IsRankProjection d R ∧ (∀ i, p R i = t i) ∧
      sqDist P R = projectionMin d t P := by
  have hc : IsClosed {R : Mat 𝕜 n | ∀ i, p R i = t i} := by
    simp only [Set.setOf_forall]
    apply isClosed_iInter
    intro i
    apply isClosed_eq
    · unfold p; fun_prop
    · exact continuous_const
  have hcont : Continuous (fun R => sqDist P R) := by unfold sqDist; fun_prop
  have hC := (isCompact_rankProjections n d).inter_right hc
  have hne' : ({R : Mat 𝕜 n | IsRankProjection d R} ∩ {R | ∀ i, p R i = t i}).Nonempty := hne
  obtain ⟨R,hR,hr⟩ := hC.exists_isMinOn hne' hcont.continuousOn
  exact ⟨R,hR.1,hR.2,le_antisymm (le_csInf ⟨_,R,hR,rfl⟩ (by
    rintro _ ⟨Y,hY,rfl⟩; exact hr hY)) (projectionMin_le P hR.1 hR.2)⟩
end
end Paulsen.Dec23
