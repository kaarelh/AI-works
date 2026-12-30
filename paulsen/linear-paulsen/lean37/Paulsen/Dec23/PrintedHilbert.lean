module

public import Paulsen.Dec23.HilbertLower
public import Paulsen.Dec23.Printed

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

open scoped ComplexOrder
namespace Printed

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace 𝕜 E] {ε : ℝ}
variable (B : OrthonormalBasis (Fin d) 𝕜 E)

include B in
theorem hilbert_equal_lower (hd : 0 < d) (hn : d < n) (he : 0 < ε) (he' : ε ≤ 1) :
    ∃ f : Fin n → E, FamilyParseval 𝕜 f ∧
      (∀ i, (1-ε)*(d/n : ℝ) ≤ ‖f i‖^2 ∧ ‖f i‖^2 ≤ (1+ε)*(d/n : ℝ)) ∧
      (1 < d.gcd n → min (ε*d) ((n : ℝ)-d) / 6 ≤ familyMin 𝕜 (flat n d) f) ∧
      (d.gcd n = 1 → 2 ≤ d → min (n*ε^2*d) (min (ε*d) ((n : ℝ)-d)) / 96 ≤ familyMin 𝕜 (flat n d) f) ∧
      (d = 1 → ε^2/6 ≤ familyMin 𝕜 (flat n d) f) := by
  obtain ⟨U,hU,hr,h,h',h₁⟩ := equal_lower_all 𝕜 hd hn he he'
  obtain ⟨f,hf,hfr,hb⟩ := family_lower_transfer B (flat n d) (F U) (ε := ε)
    ⟨U,hU,hr,le_rfl⟩
  exact ⟨f,hf,hfr,fun hg => (h hg).trans hb,fun hg hd' => (h' hg hd').trans hb,
    fun hd' => (h₁ hd').trans hb⟩


include B in
/-- Theorem 2.1 expressed for a family in the space with basis B. -/
theorem hilbert_projections_to_frames (f : Fin n → E) (hdn : d ≤ n)
    (t : Fin n → ℝ) (ht : ∀ i, t i ∈ Set.Icc (0:ℝ) 1) (hs : ∑ i, t i = (d : ℝ))
    {C : ℝ} (hC : 0 < C) (corr : ProjectionEstimate 𝕜 d t C) (he : 0 < ε)
    (hf : ∀ x : E, (1-ε) * ‖x‖^2 ≤ ∑ i, ‖inner 𝕜 (f i) x‖^2 ∧
      (∑ i, ‖inner 𝕜 (f i) x‖^2) ≤ (1+ε) * ‖x‖^2)
    (hn : ∀ i, (1-ε)*t i ≤ ‖f i‖^2 ∧ ‖f i‖^2 ≤ (1+ε)*t i) :
    familyMin 𝕜 t f ≤ (2*C+5)*ε*d := by
  rw [family_min_eq B]
  apply projections_to_frames hdn ht hs hC corr he (analysis_near B f hf)
  intro i
  rw [analysis_norm]
  exact hn i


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
      (∑ i, ‖f i - g i‖ ^ 2) ≤ 39 * ε * Module.finrank 𝕜 E := by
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
      (∑ i, ‖f i - g i‖ ^ 2) ≤ (16 / gap t (hd.trans_le hdn) + 7) * ε * Module.finrank 𝕜 E := by
  let B := stdOrthonormalBasis 𝕜 E
  have hrow : RowsClose t ε (analysisRows B f) := by
    intro i
    rw [analysis_norm]
    exact hn i
  obtain ⟨W,hW,hw,_,hdist⟩ := prescribed_frame_bound hd hdn ht hc hs he
    (analysis_near B f hf) hrow
  rw [sqDist_symm] at hdist
  exact lift_analysis_solution B f ⟨W,hW,hw,hdist⟩


end Printed

end
end Paulsen.Dec23
