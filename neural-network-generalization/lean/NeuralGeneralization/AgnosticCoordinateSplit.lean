import Mathlib.MeasureTheory.Constructions.Pi
import Mathlib.MeasureTheory.Measure.Prod

/-! Split a product bank at an injectively selected set of coordinates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Function Set
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false

theorem probability_split_injective {I J X : Type*} [Fintype I] [Fintype J] [MeasurableSpace X]
    (μ : Measure X) [IsProbabilityMeasure μ]
    (f : J → I) (hf : Injective f) [DecidablePred (fun i => i ∈ range f)] :
    ∃ e : (I → X) ≃ᵐ ({i // i ∉ range f} → X) × (J → X),
      MeasurePreserving e (Measure.pi (fun _ : I => μ))
        ((Measure.pi (fun _ : {i // i ∉ range f} => μ)).prod (Measure.pi (fun _ : J => μ))) ∧
      (∀ x (i : {i // i ∉ range f}), (e x).1 i = x i) ∧
      (∀ x j, (e x).2 j = x (f j)) := by
  let p := fun i => i ∈ range f
  let f' := Equiv.ofInjective f hf
  let g := MeasurableEquiv.piEquivPiSubtypeProd (fun _ : I => X) p
  let h := MeasurableEquiv.piCongrLeft (fun _ : Subtype p => X) f'
  let e := (g.trans (h.symm.prodCongr (MeasurableEquiv.refl _))).trans MeasurableEquiv.prodComm
  have hg := measurePreserving_piEquivPiSubtypeProd (fun _ : I => μ) p
  have hh : MeasurePreserving h (Measure.pi (fun _ : J => μ)) (Measure.pi (fun _ : Subtype p => μ)) :=
    measurePreserving_piCongrLeft (fun _ : Subtype p => μ) f'
  have hl := (hh.symm h).prod (MeasurePreserving.id (Measure.pi (fun _ : {i // ¬p i} => μ)))
  have hswap := Measure.measurePreserving_swap (μ := Measure.pi (fun _ : J => μ))
    (ν := Measure.pi (fun _ : {i // ¬p i} => μ))
  exact ⟨e,hswap.comp (hl.comp hg),fun _ _ => rfl,fun _ _ => rfl⟩

theorem measurePreserving_prod_interleave {A B C D : Type*}
    [MeasurableSpace A] [MeasurableSpace B] [MeasurableSpace C] [MeasurableSpace D]
    (μ : Measure A) (ν : Measure B) (γ : Measure C) (η : Measure D)
    [IsFiniteMeasure μ] [IsFiniteMeasure ν] [IsFiniteMeasure γ] [IsFiniteMeasure η] :
    MeasurePreserving (fun p : (A × B) × (C × D) => ((p.1.1,p.2.1),(p.1.2,p.2.2)))
      ((μ.prod ν).prod (γ.prod η)) ((μ.prod γ).prod (ν.prod η)) := by
  have h₁ := measurePreserving_prodAssoc μ ν (γ.prod η)
  have h₂ := (MeasurePreserving.id μ).prod ((measurePreserving_prodAssoc ν γ η).symm MeasurableEquiv.prodAssoc)
  have h₃ := (MeasurePreserving.id μ).prod
    ((Measure.measurePreserving_swap (μ := ν) (ν := γ)).prod (MeasurePreserving.id η))
  have h₄ := (MeasurePreserving.id μ).prod (measurePreserving_prodAssoc γ ν η)
  have h₅ := (measurePreserving_prodAssoc μ γ (ν.prod η)).symm MeasurableEquiv.prodAssoc
  exact h₅.comp (h₄.comp (h₃.comp (h₂.comp h₁)))

theorem independent_coordinate_cylinders_real {I J : Type*} [Fintype I] [Fintype J]
    (μ ν : Measure ℝ) [IsProbabilityMeasure μ] [IsProbabilityMeasure ν]
    (e : J ↪ I) [DecidablePred (fun i => i ∈ range e)]
    (A B : Set (J → ℝ)) (hA : MeasurableSet A) (hB : MeasurableSet B)
    (R : Set (({i // i ∉ range e} → ℝ) × ({i // i ∉ range e} → ℝ))) (hR : MeasurableSet R) :
    let E := {z : (I → ℝ) × (I → ℝ) |
      ((fun i => z.1 i.val), (fun i => z.2 i.val)) ∈ R ∧ (z.1 ∘ e) ∈ A ∧ (z.2 ∘ e) ∈ B}
    ((Measure.pi fun _ : I => μ).prod (Measure.pi fun _ : I => ν)).real E =
      ((Measure.pi fun _ : {i // i ∉ range e} => μ).prod
        (Measure.pi fun _ : {i // i ∉ range e} => ν)).real R *
      (Measure.pi fun _ : J => μ).real A * (Measure.pi fun _ : J => ν).real B := by
  intro E
  obtain ⟨f,hf,hf₁,hf₂⟩ := probability_split_injective μ e e.injective
  obtain ⟨g,hg,hg₁,hg₂⟩ := probability_split_injective ν e e.injective
  let δ := fun z : (I → ℝ) × (I → ℝ) => (((f z.1).1,(g z.2).1),((f z.1).2,(g z.2).2))
  have hδ := (measurePreserving_prod_interleave _ _ _ _).comp (hf.prod hg)
  change MeasurePreserving δ _ _ at hδ
  have hEq : E = δ ⁻¹' (R ×ˢ (A ×ˢ B)) := by
    ext z
    change _ ↔ (((f z.1).1,(g z.2).1) ∈ R ∧ (f z.1).2 ∈ A ∧ (g z.2).2 ∈ B)
    rw [show (f z.1).1 = (fun i => z.1 i.val) from funext (hf₁ z.1),
      show (g z.2).1 = (fun i => z.2 i.val) from funext (hg₁ z.2),
      show (f z.1).2 = z.1 ∘ e from funext (hf₂ z.1),
      show (g z.2).2 = z.2 ∘ e from funext (hg₂ z.2)]
    rfl
  rw [hEq]
  unfold Measure.real
  rw [← Measure.map_apply hδ.measurable (hR.prod (hA.prod hB)),hδ.map_eq,Measure.prod_prod,Measure.prod_prod,
    ENNReal.toReal_mul,ENNReal.toReal_mul,mul_assoc]

end
end NeuralGeneralization.Agnostic
