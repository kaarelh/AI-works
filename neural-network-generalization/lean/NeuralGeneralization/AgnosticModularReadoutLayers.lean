import NeuralGeneralization.AgnosticRadixReadout
import NeuralGeneralization.AgnosticCountingComparisonBudget

/-! Ten counting layers evaluate a signed modular affine word and
extract its retained radix digits as bounded-readout bits. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers CountingGate Function
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2700000
set_option backward.isDefEq.respectTransparency false

def modularReadoutLayers {I : Type*} [Fintype I] (s t base : ℕ) (b : ℤ) (a : I → ℤ) :
    CountingLayers (Fintype.card I) (Fintype.card (RadixReadoutWire t base)) 10 :=
  let attach := enumeratedCountingLayer (attachTrueCountGate (I := I))
  let a' := modularAffineWeights (base^(s+t+1)) a (b+∑ i, min 0 (a i))
  let b' := modularAffineSigns a
  let core := countingBlockAdderLayers (J := s+t+1) (cap := Fintype.card (I ⊕ Unit)*base) base
    (sumBlockColumns base a') b'
  let finish := CountingLayers.prepend (enumeratedCountingLayer (radixReadoutGate s t base)) (.done _)
  .prepend attach (finish.append core)

theorem modularReadoutLayers_eval {I : Type*} [Fintype I] {s t base : ℕ}
    (hBase : Fintype.card I+2 < base) (b : ℤ) (a : I → ℤ) (x : I → Bool) (j : RadixReadoutWire t base) :
    (modularReadoutLayers s t base b a).run (x ∘ (Fintype.equivFin I).symm)
      (Fintype.equivFin (RadixReadoutWire t base) j) =
      radixReadoutBit base (countedResidue (base^(s+t+1)) (b+∑ i, if x i then a i else 0)/base^s) j := by
  have hb : 0 < base := by omega
  have hm : 0 < base^(s+t+1) := by positivity
  let y := Sum.elim x (fun _ : Unit => true)
  let a' := modularAffineWeights (base^(s+t+1)) a (b+∑ i, min 0 (a i))
  let b' := modularAffineSigns a
  have he : countLayer (attachTrueCountGate (I := I)) x = y :=
    funext (attachTrueCountGate_eval x)
  simp only [modularReadoutLayers,CountingLayers.run,run_append,
    enumeratedCountingLayer_run_fun,he,countingBlockAdderLayers_run]
  simp only [Function.comp_apply,Equiv.symm_apply_apply,countLayer]
  apply radixReadoutGate_eval hb
  intro p
  have hFit : ∀ i, a' i < base^(s+t+1) := by
    rintro (i | i) <;> exact countedResidue_lt hm _
  have hB : Fintype.card (I ⊕ Unit)+1 < base := by simpa using hBase
  have h := countedWeightedSum_radix a' b' y hB hFit p
  rw [modularAffineWeightedSum hm a b x] at h
  exact h

def modularReadoutBudget (n s t base : ℕ) : ℕ :=
  countedComparisonBudget n (s+t) base+t*(base-1)+1

theorem modularReadoutLayers_budget {I : Type*} [Fintype I] {s t base : ℕ} (hb : 0 < base)
    (b : ℤ) (a : I → ℤ) :
    let M := modularReadoutBudget (Fintype.card I) s t base
    let P := modularReadoutLayers s t base b a
    P.maxWidth ≤ M ∧ P.maxFanIn ≤ M := by
  intro M P
  let n := Fintype.card I
  let attach := enumeratedCountingLayer (attachTrueCountGate (I := I))
  let a' := modularAffineWeights (base^(s+t+1)) a (b+∑ i, min 0 (a i))
  let b' := modularAffineSigns a
  let core := countingBlockAdderLayers (J := s+t+1) (cap := Fintype.card (I ⊕ Unit)*base) base
    (sumBlockColumns base a') b'
  let finish := CountingLayers.prepend (enumeratedCountingLayer (radixReadoutGate s t base)) (.done _)
  have hCW : core.maxWidth ≤ M := by
    unfold core
    rw [countingBlockAdderLayers_width]
    dsimp [M,modularReadoutBudget,countedComparisonBudget]
    simp only [Fintype.card_sum,Fintype.card_unit,max_le_iff]
    omega
  have hCIn : core.maxFanIn ≤ M := by
    apply (countingBlockAdderLayers_fanIn base _ _ ?_).trans
    · apply max_le _ hCW
      dsimp [M,modularReadoutBudget,countedComparisonBudget]
      simp only [Fintype.card_sum,Fintype.card_unit]
      omega
    exact fun j i => (radixDigit_lt hb (a' i) j.val).le
  have hLimits : n ≤ M ∧ (s+t+1)*base ≤ M ∧ t*(base-1)+1 ≤ M ∧ 1 ≤ M := by
    dsimp [n,M,modularReadoutBudget,countedComparisonBudget]
    omega
  have hFW : finish.maxWidth ≤ M := by
    simp only [finish,CountingLayers.maxWidth,Fintype.card_prod,Fintype.card_fin,Fintype.card_sum,
      Fintype.card_unit,max_le_iff]
    exact ⟨hLimits.2.1,hLimits.2.2.1⟩
  have hAttach (i : Fin (Fintype.card (I ⊕ Unit))) : (attach i).fanIn ≤ 1 := by
    unfold attach
    rw [enumeratedCountingLayer_fanIn]
    cases (Fintype.equivFin (I ⊕ Unit)).symm i <;> simp [attachTrueCountGate,copyLiteral,
      anyLiterals,allLiterals,literalsGate_fanIn]
  constructor
  · change max n (finish.append core).maxWidth ≤ M
    exact max_le hLimits.1 ((maxWidth_append finish core).trans (max_le hCW hFW))
  · change max (Finset.univ.sup fun i => (attach i).fanIn) (finish.append core).maxFanIn ≤ M
    rw [maxFanIn_append]
    apply max_le (Finset.sup_le (fun i _ => (hAttach i).trans hLimits.2.2.2))
    apply max_le hCIn
    change max (Finset.univ.sup _) 0 ≤ M
    refine max_le (Finset.sup_le fun i _ => ?_) (Nat.zero_le _)
    rw [enumeratedCountingLayer_fanIn]
    exact (radixReadoutGate_fanIn s t base _).trans hLimits.2.1

end
end NeuralGeneralization.Agnostic
