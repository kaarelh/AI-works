import Mathlib.Data.Finset.Card
import Mathlib.Analysis.SpecialFunctions.Pow.Real

/-! The correspondence between uniformly covering ternary real
functions and disambiguating partial binary concepts. -/

namespace NeuralGeneralization.Agnostic

noncomputable section

/-- Embed a partial bit in the three-point grid, placing the
unspecified value between the two specified labels. -/
def partialBitReal : Option Bool → ℝ
  | some false => 0
  | none => 1
  | some true => 2

def partialConceptShatters {I : Type*} (H : Set (I → Option Bool)) (S : Finset I) : Prop :=
  ∀ b : {i // i ∈ S} → Bool,
    ∃ f ∈ H, ∀ i : {i // i ∈ S}, f i = some (b i)

/-- Fat-shattering with margin one, hence scale two in the
half-margin convention of the covering proposition. -/
def ternaryMarginShatters {I : Type*} (H : Set (I → Option Bool)) (S : Finset I) : Prop :=
  ∃ t : {i // i ∈ S} → ℝ, ∀ b : {i // i ∈ S} → Bool,
    ∃ f ∈ H, ∀ i : {i // i ∈ S}, if b i then t i+1 ≤ partialBitReal (f i)
      else partialBitReal (f i) ≤ t i-1

theorem ternary_margin_shattering_iff {I : Type*} (H : Set (I → Option Bool)) (S : Finset I) :
    ternaryMarginShatters H S ↔ partialConceptShatters H S := by
  constructor
  · rintro ⟨t,ht⟩
    obtain ⟨lo,_,hl⟩ := ht (fun _ => false)
    obtain ⟨hi,_,hh⟩ := ht (fun _ => true)
    have hT (i : {i // i ∈ S}) : t i = 1 := by
      have hL : 0 ≤ partialBitReal (lo i) := by
        rcases lo i with _ | b
        · norm_num [partialBitReal]
        · cases b <;> norm_num [partialBitReal]
      have hH : partialBitReal (hi i) ≤ 2 := by
        rcases hi i with _ | b
        · norm_num [partialBitReal]
        · cases b <;> norm_num [partialBitReal]
      have hl' : partialBitReal (lo i) ≤ t i-1 := hl i
      have hh' : t i+1 ≤ partialBitReal (hi i) := hh i
      linarith only [hl',hh',hL,hH]
    intro b
    obtain ⟨f,hf,hF⟩ := ht b
    refine ⟨f,hf,?_⟩
    intro i
    have hc := hF i
    rw [hT i] at hc
    rcases he : f i with _ | j
    · cases hb : b i <;> norm_num [he,hb,partialBitReal] at hc
    · cases j <;> cases hb : b i <;> first | rfl | norm_num [he,hb,partialBitReal] at hc
  · intro h
    refine ⟨fun _ => 1,?_⟩
    intro b
    obtain ⟨f,hf,hF⟩ := h b
    refine ⟨f,hf,?_⟩
    intro i
    rw [hF i]
    cases (b i) <;> norm_num [partialBitReal]

/-- An external radius-one-half uniform cover gives a
disambiguation of at most the same size. -/
theorem ternary_cover_disambiguates {I : Type*} (H : Set (I → Option Bool)) (V : Finset (I → ℝ))
    (hV : ∀ f ∈ H, ∃ v ∈ V, ∀ i, |partialBitReal (f i)-v i| ≤ 1/2) :
    ∃ C : Finset (I → Bool), C.card ≤ V.card ∧
      ∀ f ∈ H, ∃ g ∈ C, ∀ i b, f i = some b → g i = b := by
  classical
  let decode (v : I → ℝ) : I → Bool := fun i => decide (1 < v i)
  refine ⟨V.image decode,Finset.card_image_le,?_⟩
  intro f hf
  obtain ⟨v,hv,h⟩ := hV f hf
  refine ⟨decode v,Finset.mem_image.mpr ⟨v,hv,rfl⟩,?_⟩
  intro i b hb
  have h' := h i
  rw [hb] at h'
  have hBounds := abs_le.mp h'
  cases b
  · have hl : ¬1 < v i := by
      change -(1/2:ℝ) ≤ 0-v i ∧ 0-v i ≤ 1/2 at hBounds
      linarith only [hBounds.1]
    simp [decode,hl]
  · have hh : 1 < v i := by
      change -(1/2:ℝ) ≤ 2-v i ∧ 2-v i ≤ 1/2 at hBounds
      linarith only [hBounds.2]
    simp [decode,hh]

end
end NeuralGeneralization.Agnostic
