import NeuralGeneralization.AgnosticCountingAdderLayers

/-! The signed affine comparison as ten literal counting layers.
The large coefficients enter through radix digits with bounded fan-in. -/

namespace NeuralGeneralization.Agnostic
open CountingGate CountingLayers Function
open scoped BigOperators Classical

noncomputable section
set_option maxHeartbeats 2500000
set_option backward.isDefEq.respectTransparency false

def attachTrueCountGate {I : Type*} [Fintype I] (i : I ⊕ Unit) : CountingGate I :=
  match i with
  | .inl j => copyLiteral j
  | .inr _ => allLiterals ∅ (fun _ => false)

theorem attachTrueCountGate_eval {I : Type*} [Fintype I] (x : I → Bool) (i : I ⊕ Unit) :
    (attachTrueCountGate i).eval x = Sum.elim x (fun _ => true) i := by
  cases i with
  | inl j => simpa only [attachTrueCountGate,Bool.xor_false,Sum.elim_inl] using copyLiteral_eval j false x
  | inr u =>
    change (allLiterals ∅ (fun _ => false)).eval x = true
    exact (allLiterals_eval _ _ _).mpr (by simp)

def extractThresholdGate {base J : ℕ} (hBase : 1 < base) (threshold : ℕ) (_ : Unit) :
    CountingGate (Fin (J+1) × Fin base) :=
  if threshold ≤ base^J then copyLiteral (Fin.last J,⟨1,hBase⟩) else anyLiterals ∅ (fun _ => false)

theorem extractThresholdGate_eval {base J : ℕ} (hBase : 1 < base) (threshold : ℕ)
    (x : Fin (J+1) × Fin base → Bool) (u : Unit) :
    (extractThresholdGate hBase threshold u).eval x =
      (x (Fin.last J,⟨1,hBase⟩) && decide (threshold ≤ base^J)) := by
  unfold extractThresholdGate
  split_ifs with h
  · simp only [h,decide_true,Bool.and_true,copyLiteral_eval,Bool.xor_false]
  · simp only [h,decide_false,Bool.and_false]
    have hFalse (z : Bool) : z ≠ true → z = false := by cases z <;> simp
    apply hFalse
    intro hf
    obtain ⟨w,hw,_⟩ := (anyLiterals_eval _ _ _).mp hf
    exact (Finset.notMem_empty w) hw

def countedNaturalComparisonLayers {I : Type*} [Fintype I] {base : ℕ}
    (hBase : 1 < base) (J threshold : ℕ) (weights : I → ℕ) (negated : I → Bool) :
    CountingLayers (Fintype.card I) (Fintype.card Unit) 10 :=
  let attach := enumeratedCountingLayer (attachTrueCountGate (I := I))
  let a := Sum.elim weights (fun _ : Unit => base^J-threshold)
  let b := Sum.elim negated (fun _ : Unit => false)
  let core := countingBlockAdderLayers (J := J+1) (cap := Fintype.card (I ⊕ Unit)*base) base
    (sumBlockColumns base a) b
  let select := enumeratedCountingLayer (extractThresholdGate (J := J) hBase threshold)
  .prepend attach (CountingLayers.append (.prepend select (.done _)) core)

theorem countedNaturalComparisonLayers_run {I : Type*} [Fintype I] {base : ℕ}
    (hBase : 1 < base) (J threshold : ℕ) (weights : I → ℕ) (negated x : I → Bool) :
    (countedNaturalComparisonLayers hBase J threshold weights negated).run (x ∘ (Fintype.equivFin I).symm)
      (Fintype.equivFin Unit ()) = countedNaturalComparison base J threshold weights negated x := by
  let y := Sum.elim x (fun _ : Unit => true)
  have he : countLayer (attachTrueCountGate (I := I)) x = y :=
    funext (attachTrueCountGate_eval x)
  simp only [countedNaturalComparisonLayers,CountingLayers.run,CountingLayers.run_append,
    enumeratedCountingLayer_run_fun,he,countingBlockAdderLayers_run]
  unfold countedNaturalComparison
  rw [dif_pos hBase]
  simp only [countLayer,Function.comp_apply,Equiv.symm_apply_apply,extractThresholdGate_eval,countedWeightedSum,y]

def countedSignedComparisonLayers {I : Type*} [Fintype I] {base : ℕ}
    (hBase : 1 < base) (J : ℕ) (bias : ℤ) (weights : I → ℤ) :
    CountingLayers (Fintype.card I) (Fintype.card Unit) 10 :=
  let offset := ∑ i, if weights i < 0 then (weights i).natAbs else 0
  countedNaturalComparisonLayers hBase J ((1-bias+(offset:ℤ)).toNat)
    (fun i => (weights i).natAbs) (fun i => decide (weights i < 0))

theorem countedSignedComparisonLayers_correct {I : Type*} [Fintype I] {J base : ℕ}
    (bias : ℤ) (weights : I → ℤ) (x : I → Bool) (hBase : Fintype.card I+2 < base)
    (hWeights : (∑ i, (weights i).natAbs) < base^J) :
    let Q := countedSignedComparisonLayers (show 1 < base by omega) J bias weights
    Q.run (x ∘ (Fintype.equivFin I).symm) (Fintype.equivFin Unit ()) = true ↔
      0 < bias+(∑ i, if x i then weights i else 0) := by
  intro Q
  unfold Q countedSignedComparisonLayers
  rw [countedNaturalComparisonLayers_run]
  exact countedSignedComparison_correct bias weights x hBase hWeights

end
end NeuralGeneralization.Agnostic
