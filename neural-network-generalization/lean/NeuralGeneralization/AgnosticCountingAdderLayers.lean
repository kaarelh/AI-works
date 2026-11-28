import NeuralGeneralization.AgnosticCountingLayers

/-! The block-adder construction as eight rectangular counting layers
with checked wire counts. -/

namespace NeuralGeneralization.Agnostic
open CountingGate CountingLayers Function
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2700000
set_option backward.isDefEq.respectTransparency false

theorem enumeratedCountingLayer_run_fun {I J : Type*} [Fintype I] [Fintype J] (g : J → CountingGate I)
    (x : I → Bool) :
    countLayer (enumeratedCountingLayer g) (x ∘ (Fintype.equivFin I).symm) =
      countLayer g x ∘ (Fintype.equivFin J).symm := by
  funext j
  have h := enumeratedCountingLayer_run g x ((Fintype.equivFin J).symm j)
  simpa only [Equiv.apply_symm_apply,Function.comp_apply] using h

def countingBlockAdderLayers {I : Type*} [Fintype I] {J cap : ℕ}
    (base : ℕ) (digits : Fin J → I → ℕ) (negated : I → Bool) :
    CountingLayers (Fintype.card I) (Fintype.card (Fin J × Fin base)) 8 :=
  .prepend (enumeratedCountingLayer (columnThresholdGate (cap := cap) digits negated))
  (.prepend (enumeratedCountingLayer columnValueGate)
  (.prepend (enumeratedCountingLayer columnPairGate)
  (.prepend (enumeratedCountingLayer (columnFlagGate base))
  (.prepend (enumeratedCountingLayer carryCandidateGate)
  (.prepend (enumeratedCountingLayer columnCarryGate)
  (.prepend (enumeratedCountingLayer digitChoiceGate)
  (.prepend (enumeratedCountingLayer blockDigitGate)
    (.done _))))))))

theorem countingBlockAdderLayers_run {I : Type*} [Fintype I] {J cap base : ℕ}
    (digits : Fin J → I → ℕ) (negated x : I → Bool) :
    (countingBlockAdderLayers (cap := cap) base digits negated).run (x ∘ (Fintype.equivFin I).symm) =
      countingBlockAdder (cap := cap) (base := base) digits negated x ∘ (Fintype.equivFin (Fin J × Fin base)).symm := by
  simp only [countingBlockAdderLayers,countingBlockAdder,CountingLayers.run,enumeratedCountingLayer_run_fun]

theorem countingBlockAdderLayers_width {I : Type*} [Fintype I] {J cap : ℕ}
    (base : ℕ) (digits : Fin J → I → ℕ) (negated : I → Bool) :
    let P := J*((cap+1)*(cap+1))
    (countingBlockAdderLayers (cap := cap) base digits negated).maxWidth =
      max (Fintype.card I) (max (J*(cap+2)) (max (J*(cap+1)) (max P
        (max (P+J*2) (max (P+J*J) (max (P+J) (max (P*2) (J*base)))))))) := by
  intro P
  simp only [countingBlockAdderLayers,CountingLayers.maxWidth,Fintype.card_prod,Fintype.card_sum,
    Fintype.card_fin,Fintype.card_bool,P]

theorem gateFanIn_le_card_of_unit_multiplicity {I : Type*} [Fintype I] (g : CountingGate I)
    (h : ∀ i, g.multiplicity i ≤ 1) : g.fanIn ≤ Fintype.card I := by
  unfold CountingGate.fanIn
  calc
    _ ≤ ∑ _i : I, 1 := Finset.sum_le_sum fun i _ => h i
    _ = _ := by simp

private theorem literal_multiplicity_le_one {I : Type*} [Fintype I] [DecidableEq I]
    (s : Finset I) (g : I → Bool) (j : ℕ) (w : I) :
    (literalsGate s g j).multiplicity w ≤ 1 := by
  change (if w ∈ s then 1 else 0) ≤ 1
  split_ifs <;> decide

theorem countingBlockAdderLayers_fanIn {I : Type*} [Fintype I] {J cap : ℕ}
    (base : ℕ) (digits : Fin J → I → ℕ) (negated : I → Bool)
    (hDigit : ∀ j i, digits j i ≤ base) :
    let L := countingBlockAdderLayers (cap := cap) base digits negated
    L.maxFanIn ≤ max (Fintype.card I*base) L.maxWidth := by
  intro L
  let M := max (Fintype.card I*base) L.maxWidth
  have h₁ (j : Fin (Fintype.card (ColumnThresholdWire J cap))) :
      (enumeratedCountingLayer (columnThresholdGate digits negated) j).fanIn ≤ M := by
    rw [enumeratedCountingLayer_fanIn]
    exact (columnThresholdGate_fanIn_le digits negated _ hDigit).trans (le_max_left _ _)
  have h₂ : ∀ j w, (columnValueGate (J := J) (cap := cap) j).multiplicity w ≤ 1 := by
    intro j w
    simp [columnValueGate,CountingGate.allLiterals,literal_multiplicity_le_one]
  have h₃ : ∀ j w, (columnPairGate (J := J) (cap := cap) j).multiplicity w ≤ 1 := by
    intro j w
    unfold columnPairGate
    split_ifs <;> simp [CountingGate.copyLiteral,CountingGate.anyLiterals,CountingGate.allLiterals,literal_multiplicity_le_one]
  have h₄ : ∀ j w, (columnFlagGate (J := J) (cap := cap) base j).multiplicity w ≤ 1 := by
    intro j w
    rcases j with j | ⟨j,b⟩ <;> simp [columnFlagGate,CountingGate.copyLiteral,
      CountingGate.anyLiterals,literal_multiplicity_le_one]
  have h₅ : ∀ j w, (carryCandidateGate (J := J) (cap := cap) j).multiplicity w ≤ 1 := by
    intro j w
    rcases j with j | ⟨i,j⟩
    · simp [carryCandidateGate,CountingGate.copyLiteral,CountingGate.anyLiterals,literal_multiplicity_le_one]
    · simp only [carryCandidateGate]
      split_ifs <;> simp [CountingGate.anyLiterals,CountingGate.allLiterals,literal_multiplicity_le_one]
  have h₆ : ∀ j w, (columnCarryGate (J := J) (cap := cap) j).multiplicity w ≤ 1 := by
    intro j w
    rcases j with j | j <;> simp [columnCarryGate,CountingGate.copyLiteral,
      CountingGate.anyLiterals,literal_multiplicity_le_one]
  have h₇ : ∀ j w, (digitChoiceGate (J := J) (cap := cap) j).multiplicity w ≤ 1 := by
    intro j w
    unfold digitChoiceGate
    split_ifs <;> simp [CountingGate.copyLiteral,CountingGate.anyLiterals,CountingGate.allLiterals,
      literal_multiplicity_le_one]
  have h₈ : ∀ j w, (blockDigitGate (J := J) (cap := cap) (base := base) j).multiplicity w ≤ 1 := by
    intro j w
    simp [blockDigitGate,CountingGate.anyLiterals,literal_multiplicity_le_one]
  have hSup {X Y : Type} [Fintype X] [Fintype Y] (g : Y → CountingGate X)
      (hg : ∀ y x, (g y).multiplicity x ≤ 1) (hWidth : Fintype.card X ≤ L.maxWidth) :
      (Finset.univ.sup (fun j => (enumeratedCountingLayer g j).fanIn)) ≤ M := by
    apply Finset.sup_le
    intro j _
    rw [enumeratedCountingLayer_fanIn]
    exact (gateFanIn_le_card_of_unit_multiplicity _ (hg _)).trans (hWidth.trans (le_max_right _ _))
  change L.maxFanIn ≤ M
  simp only [L,countingBlockAdderLayers,CountingLayers.maxFanIn,max_le_iff]
  refine ⟨Finset.sup_le (fun j _ => h₁ j),hSup _ h₂ ?_,hSup _ h₃ ?_,hSup _ h₄ ?_,
    hSup _ h₅ ?_,hSup _ h₆ ?_,hSup _ h₇ ?_,hSup _ h₈ ?_,Nat.zero_le _⟩ <;>
  simp [L,countingBlockAdderLayers,CountingLayers.maxWidth]

end
end NeuralGeneralization.Agnostic
