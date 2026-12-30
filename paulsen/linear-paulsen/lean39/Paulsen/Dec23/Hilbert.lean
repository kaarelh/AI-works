module

public import Paulsen.Dec23.Coordinates
public import Paulsen.Dec23.Reduction
public import Mathlib.Analysis.Matrix.Order

@[expose] public section

/-! The finite-dimensional Hilbert-space statements of Section 6. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
open scoped ComplexOrder

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace 𝕜 E] {ε : ℝ}

section
open scoped MatrixOrder
variable (B : OrthonormalBasis (Fin d) 𝕜 E)

def FamilyParseval (𝕜 : Type*) [RCLike 𝕜] {E : Type*} [NormedAddCommGroup E]
    [InnerProductSpace 𝕜 E] (f : Fin n → E) : Prop :=
  ∀ x : E, (∑ i, ‖inner 𝕜 (f i) x‖ ^ 2) = ‖x‖ ^ 2

def familyMin (𝕜 : Type*) [RCLike 𝕜] {E : Type*} [NormedAddCommGroup E]
    [InnerProductSpace 𝕜 E] (a : Fin n → ℝ) (f : Fin n → E) :=
  sInf ((fun g => ∑ i, ‖f i - g i‖ ^ 2) ''
    {g : Fin n → E | FamilyParseval 𝕜 g ∧ ∀ i, ‖g i‖ ^ 2 = a i})

theorem family_iff (g : Fin n → E) : FamilyParseval 𝕜 g ↔ IsParseval (analysisRows B g) := by
  refine ⟨?_,analysis_parseval B g⟩
  intro h
  have hn := analysis_near (ε := 0) B g (fun x => by simp [h x])
  simp only [IsNearlyParseval,sub_zero,add_zero,one_smul] at hn
  exact le_antisymm (Matrix.le_iff.mpr hn.2) (Matrix.le_iff.mpr hn.1)

theorem family_min_eq (a : Fin n → ℝ) (f : Fin n → E) :
    familyMin 𝕜 a f = frameMin a (analysisRows B f) := by
  unfold familyMin frameMin
  congr 1
  apply Set.ext
  intro x
  constructor
  · rintro ⟨g,⟨hg,hr⟩,rfl⟩
    exact ⟨_,⟨(family_iff B g).mp hg,fun i => (analysis_norm B g i).trans (hr i)⟩,
      analysis_distance B f g⟩
  · rintro ⟨W,⟨hw,hr⟩,rfl⟩
    refine ⟨synthRows B W,⟨(family_iff B _).mpr (by rw [analysis_synth]; exact hw),?_⟩,?_⟩
    · intro i
      rw [← analysis_norm B,analysis_synth,hr]
    · dsimp only
      rw [← analysis_distance B,analysis_synth]

include B in
theorem family_attainment (a : Fin n → ℝ) (f : Fin n → E) (hdn : d ≤ n)
    (ht : ∀ i, a i ∈ Set.Icc (0:ℝ) 1) (hs : ∑ i, a i = (d : ℝ)) :
    ∃ g : Fin n → E, FamilyParseval 𝕜 g ∧ (∀ i, ‖g i‖^2 = a i) ∧
      (∑ i, ‖f i - g i‖^2) = familyMin 𝕜 a f := by
  obtain ⟨W,hw,hr,he⟩ := frameMin_attained (analysisRows B f) (feasible_closed 𝕜 hdn ht hs).frames
  refine ⟨synthRows B W,(family_iff B _).mpr (by rw [analysis_synth]; exact hw),?_,?_⟩
  · intro i
    rw [← analysis_norm B,analysis_synth,hr]
  · rw [← analysis_distance B,analysis_synth,family_min_eq B,he]

include B in
/-- Theorem 2.1 expressed for a family in the space with basis B. -/
theorem hilbert_projections_to_frames (f : Fin n → E) (hdn : d ≤ n)
    (t : Fin n → ℝ) (ht : ∀ i, t i ∈ Set.Icc (0:ℝ) 1) (hs : ∑ i, t i = (d : ℝ))
    {C : ℝ} (hC : 0 < C) (corr : ProjectionEstimate 𝕜 d t C) (he : 0 < ε)
    (hf : ∀ x : E, (1-ε) * ‖x‖^2 ≤ ∑ i, ‖inner 𝕜 (f i) x‖^2 ∧
      (∑ i, ‖inner 𝕜 (f i) x‖^2) ≤ (1+ε) * ‖x‖^2)
    (hn : ∀ i, (1-ε)*t i ≤ ‖f i‖^2 ∧ ‖f i‖^2 ≤ (1+ε)*t i) :
    familyMin 𝕜 t f ≤ (2*C+3)*ε*d := by
  rw [family_min_eq B]
  apply projections_to_frames hdn ht hs hC corr he (analysis_near B f hf)
  intro i
  rw [analysis_norm]
  exact hn i

end

theorem lift_analysis_solution (B : OrthonormalBasis (Fin d) 𝕜 E)
    (f : Fin n → E) {t : Fin n → ℝ} {M : ℝ}
    (h : ∃ W : Frame 𝕜 n d, IsParseval W ∧ (∀ i, rowNormSq W i = t i) ∧
      sqDist (analysisRows B f) W ≤ M) :
    ∃ g : Fin n → E, (∀ x : E, (∑ i, ‖inner 𝕜 (g i) x‖ ^ 2) = ‖x‖ ^ 2) ∧
      (∀ i, ‖g i‖ ^ 2 = t i) ∧ familyMin 𝕜 t f ≤ (∑ i, ‖f i - g i‖ ^ 2) ∧
      (∑ i, ‖f i - g i‖ ^ 2) ≤ M := by
  obtain ⟨W,hW,hw,hdist⟩ := h
  let g := synthRows B W
  have he : analysisRows B g = W := analysis_synth B W
  refine ⟨g,analysis_parseval B g (by rw [he]; exact hW),?_,?_,?_⟩
  · intro i
    rw [← analysis_norm B g i, he, hw]
  · rw [family_min_eq B,← analysis_distance B f g,he]
    exact frameMin_le _ hW hw
  · rw [← analysis_distance B f g, he]
    exact hdist

variable [FiniteDimensional 𝕜 E]

theorem hilbert_frame_bound (f : Fin n → E)
    (hd : 0 < Module.finrank 𝕜 E) (hdn : Module.finrank 𝕜 E ≤ n)
    (he : 0 < ε)
    (hf : ∀ x : E, (1-ε) * ‖x‖ ^ 2 ≤ ∑ i, ‖inner 𝕜 (f i) x‖ ^ 2 ∧
      (∑ i, ‖inner 𝕜 (f i) x‖ ^ 2) ≤ (1+ε) * ‖x‖ ^ 2)
    (hn : ∀ i, (1-ε) * ((Module.finrank 𝕜 E : ℝ) / n) ≤ ‖f i‖ ^ 2 ∧
      ‖f i‖ ^ 2 ≤ (1+ε) * ((Module.finrank 𝕜 E : ℝ) / n)) :
    ∃ g : Fin n → E, (∀ x : E, (∑ i, ‖inner 𝕜 (g i) x‖ ^ 2) = ‖x‖ ^ 2) ∧
      (∀ i, ‖g i‖ ^ 2 = (Module.finrank 𝕜 E : ℝ) / n) ∧
      familyMin 𝕜 (flat n (Module.finrank 𝕜 E)) f ≤ (∑ i, ‖f i - g i‖ ^ 2) ∧
      (∑ i, ‖f i - g i‖ ^ 2) ≤ 37 * ε * Module.finrank 𝕜 E := by
  let B := stdOrthonormalBasis 𝕜 E
  have hX : IsNearlyEqualNormParseval ε (analysisRows B f) := by
    refine ⟨analysis_near B f hf,?_⟩
    intro i
    rw [analysis_norm]
    exact hn i
  obtain ⟨W,⟨hW,hw⟩,_,hdist⟩ := frame_bound hd hdn he hX
  rw [sqDist_symm] at hdist
  exact lift_analysis_solution B f (t := fun _ => (Module.finrank 𝕜 E : ℝ) / n)
    ⟨W,hW,hw,hdist⟩

theorem hilbert_prescribed_bound (f : Fin n → E) (t : Fin n → ℝ)
    (hd : 0 < Module.finrank 𝕜 E) (hdn : Module.finrank 𝕜 E ≤ n)
    (ht : ∀ i, 0 ≤ t i) (hs : ∑ i, t i = (Module.finrank 𝕜 E : ℝ))
    (hc : ∀ i, t i < 1) (he : 0 < ε)
    (hf : ∀ x : E, (1-ε) * ‖x‖ ^ 2 ≤ ∑ i, ‖inner 𝕜 (f i) x‖ ^ 2 ∧
      (∑ i, ‖inner 𝕜 (f i) x‖ ^ 2) ≤ (1+ε) * ‖x‖ ^ 2)
    (hn : ∀ i, (1-ε) * t i ≤ ‖f i‖ ^ 2 ∧ ‖f i‖ ^ 2 ≤ (1+ε) * t i) :
    ∃ g : Fin n → E, (∀ x : E, (∑ i, ‖inner 𝕜 (g i) x‖ ^ 2) = ‖x‖ ^ 2) ∧
      (∀ i, ‖g i‖ ^ 2 = t i) ∧
      familyMin 𝕜 t f ≤ (∑ i, ‖f i - g i‖ ^ 2) ∧
      (∑ i, ‖f i - g i‖ ^ 2) ≤ (16 / gap t (hd.trans_le hdn) + 5) * ε * Module.finrank 𝕜 E := by
  let B := stdOrthonormalBasis 𝕜 E
  have hrow : RowsClose t ε (analysisRows B f) := by
    intro i
    rw [analysis_norm]
    exact hn i
  obtain ⟨W,hW,hw,_,hdist⟩ := prescribed_frame_bound hd hdn ht hc hs he
    (analysis_near B f hf) hrow
  rw [sqDist_symm] at hdist
  exact lift_analysis_solution B f ⟨W,hW,hw,hdist⟩

end
end Paulsen.Dec23
