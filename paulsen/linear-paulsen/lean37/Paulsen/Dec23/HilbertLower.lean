module

public import Paulsen.Dec23.Hilbert
public import Paulsen.Dec23.EqualLower

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

open scoped ComplexOrder

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace 𝕜 E] {ε : ℝ}
variable (B : OrthonormalBasis (Fin d) 𝕜 E)

include B in
theorem family_lower_transfer (a : Fin n → ℝ) (K : ℝ)
    (h : ∃ U : Frame 𝕜 n d, IsParseval U ∧ RowsClose a ε U ∧ K ≤ frameMin a U) :
    ∃ f : Fin n → E, FamilyParseval 𝕜 f ∧
      (∀ i, (1-ε)*a i ≤ ‖f i‖^2 ∧ ‖f i‖^2 ≤ (1+ε)*a i) ∧ K ≤ familyMin 𝕜 a f := by
  obtain ⟨U,hu,hr,hf⟩ := h
  refine ⟨synthRows B U,(family_iff B _).mpr (by rw [analysis_synth]; exact hu),?_,?_⟩
  · intro i
    rw [← analysis_norm B,analysis_synth]
    exact hr i
  · rw [family_min_eq B,analysis_synth]; exact hf

include B in
theorem hilbert_prescribed_lower {a : Fin n → ℝ} {S : Finset (Fin n)}
    (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (he : 0 < ε) (he' : ε ≤ 1)
    (hz : 0 < ∑ i ∈ S, a i) (hd : ∑ i ∈ S, a i < (d : ℝ)) :
    ∃ f : Fin n → E, FamilyParseval 𝕜 f ∧
      (∀ i, (1-ε)*a i ≤ ‖f i‖^2 ∧ ‖f i‖^2 ≤ (1+ε)*a i) ∧
      obstruction (fraction (∑ i ∈ S, a i)) (transfer d a S ε) ≤ familyMin 𝕜 a f ∧
      (transfer d a S ε)^2 / (8*(fraction (∑ i ∈ S, a i)+transfer d a S ε)) ≤
        obstruction (fraction (∑ i ∈ S, a i)) (transfer d a S ε) := by
  obtain ⟨U,hU,hr,h,hb⟩ := prescribed_lower 𝕜 ha hu hs he he' hz hd
  obtain ⟨f,hf,hfr,hl⟩ := family_lower_transfer B a _ (ε := ε) ⟨U,hU,hr,h⟩
  exact ⟨f,hf,hfr,hl,hb⟩

include B in
theorem hilbert_equal_lower (hd : 2 ≤ d) (hn : d < n) (he : 0 < ε) (he' : ε ≤ 1) :
    ∃ f : Fin n → E, FamilyParseval 𝕜 f ∧
      (∀ i, (1-ε)*(d/n : ℝ) ≤ ‖f i‖^2 ∧ ‖f i‖^2 ≤ (1+ε)*(d/n : ℝ)) ∧
      (1 < d.gcd n → min (ε*d) ((n : ℝ)-d) / 6 ≤ familyMin 𝕜 (flat n d) f) ∧
      (d.gcd n = 1 → min (n*ε^2*d) (min (ε*d) ((n : ℝ)-d)) / 96 ≤ familyMin 𝕜 (flat n d) f) := by
  obtain ⟨U,hU,hr,h,h'⟩ := equal_lower 𝕜 hd hn he he'
  obtain ⟨f,hf,hfr,hb⟩ := family_lower_transfer B (flat n d) (F U) (ε := ε)
    ⟨U,hU,hr,le_rfl⟩
  exact ⟨f,hf,hfr,fun hg => (h hg).trans hb,fun hg => (h' hg).trans hb⟩

end
end Paulsen.Dec23
