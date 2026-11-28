import NeuralGeneralization.AgnosticRadixReadout
import NeuralGeneralization.AgnosticCountingAdderLayers

/-! Mask the modular readout in the two saturation ranges. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers CountingGate ConcreteModel Function

noncomputable section
set_option maxHeartbeats 2200000
set_option backward.isDefEq.respectTransparency false

def maskRadixGate {I J : Type*} [Fintype I] [DecidableEq I] (high low : I) (raw : J → I) :
    J ⊕ Unit → CountingGate I
  | .inl j => allLiterals {high,low,raw j} (fun i => decide (i = high ∨ i = low))
  | .inr _ => copyLiteral high

theorem maskRadixGate_eval {I J : Type*} [Fintype I] [DecidableEq I] (high low : I) (raw : J → I)
    (hRaw : ∀ j, raw j ≠ high ∧ raw j ≠ low) (x : I → Bool) (j : J ⊕ Unit) :
    (maskRadixGate high low raw j).eval x =
      Sum.elim (fun i => !x high && !x low && x (raw i)) (fun _ => x high) j := by
  cases j with
  | inl j =>
    apply Bool.eq_iff_iff.mpr
    simp [maskRadixGate,allLiterals_eval,(hRaw j).1,(hRaw j).2,and_assoc]
  | inr u => simp [maskRadixGate,copyLiteral_eval]

def finishRadixGate {I : Type*} [Fintype I] [DecidableEq I] :
    I ⊕ Unit → CountingGate ((I ⊕ Unit) ⊕ Unit)
  | .inl j => copyLiteral (.inl (.inl j))
  | .inr u => anyLiterals {.inl (.inr u),.inr ()} (fun _ => false)

theorem finishRadixGate_eval {I : Type*} [Fintype I] [DecidableEq I]
    (x : (I ⊕ Unit) ⊕ Unit → Bool) (j : I ⊕ Unit) :
    (finishRadixGate j).eval x =
      Sum.elim (fun i => x (.inl (.inl i))) (fun u => x (.inl (.inr u)) || x (.inr ())) j := by
  cases j with
  | inl j => simp [finishRadixGate,copyLiteral_eval]
  | inr u =>
    apply Bool.eq_iff_iff.mpr
    simp [finishRadixGate,anyLiterals_eval,Bool.or_eq_true]

def countingClipMaskFor {n : ℕ} {I : Type*} [Fintype I] [DecidableEq I] (high low : Fin n) (raw : (I ⊕ Unit) → Fin n) :
    CountingLayers n (Fintype.card ((I ⊕ Unit))) 2 :=
  let mask := fun j : Fin (Fintype.card ((I ⊕ Unit) ⊕ Unit)) =>
    maskRadixGate high low raw ((Fintype.equivFin ((I ⊕ Unit) ⊕ Unit)).symm j)
  .prepend mask (.prepend (enumeratedCountingLayer finishRadixGate) (.done _))

theorem countingClipMaskFor_eval {n : ℕ} {I : Type*} [Fintype I] [DecidableEq I] (high low : Fin n) (raw : (I ⊕ Unit) → Fin n)
    (hRaw : ∀ j, raw j ≠ high ∧ raw j ≠ low) (x : Cube n) (j : (I ⊕ Unit)) :
    (countingClipMaskFor high low raw).run x (Fintype.equivFin ((I ⊕ Unit)) j) =
      if x high then Sum.elim (fun _ => false) (fun _ => true) j
      else if x low then false else x (raw j) := by
  let y : (I ⊕ Unit) ⊕ Unit → Bool := fun i => (maskRadixGate high low raw i).eval x
  simp only [countingClipMaskFor,CountingLayers.run]
  change countLayer (enumeratedCountingLayer finishRadixGate)
    (y ∘ (Fintype.equivFin ((I ⊕ Unit) ⊕ Unit)).symm)
    (Fintype.equivFin ((I ⊕ Unit)) j) = _
  rw [enumeratedCountingLayer_run]
  simp only [countLayer,finishRadixGate_eval,y,maskRadixGate_eval high low raw hRaw]
  cases j <;> cases x high <;> cases x low <;> simp

theorem countingClipMaskFor_width {n : ℕ} {I : Type*} [Fintype I] [DecidableEq I] (high low : Fin n) (raw : (I ⊕ Unit) → Fin n) :
    (countingClipMaskFor high low raw).maxWidth = max n (Fintype.card I+2) := by
  simp only [countingClipMaskFor,CountingLayers.maxWidth,Fintype.card_sum,Fintype.card_unit]
  exact congrArg (max n) (max_eq_left (by omega))

theorem countingClipMaskFor_fanIn {n : ℕ} {I : Type*} [Fintype I] [DecidableEq I] (high low : Fin n) (raw : (I ⊕ Unit) → Fin n) :
    (countingClipMaskFor high low raw).maxFanIn ≤ 3 := by
  unfold countingClipMaskFor
  simp only [CountingLayers.maxFanIn,max_le_iff]
  refine ⟨Finset.sup_le (fun j _ => ?_),Finset.sup_le (fun j _ => ?_),by omega⟩
  · cases (Fintype.equivFin ((I ⊕ Unit) ⊕ Unit)).symm j with
    | inl j =>
      simp only [maskRadixGate,allLiterals,literalsGate_fanIn]
      exact (Finset.card_insert_le _ _).trans (Nat.succ_le_succ ((Finset.card_insert_le _ _).trans (by simp)))
    | inr u => simp [maskRadixGate,copyLiteral,anyLiterals,literalsGate_fanIn]
  · rw [enumeratedCountingLayer_fanIn]
    cases (Fintype.equivFin ((I ⊕ Unit))).symm j with
    | inl j => simp [finishRadixGate,copyLiteral,anyLiterals,literalsGate_fanIn]
    | inr u =>
      simp only [finishRadixGate,anyLiterals,literalsGate_fanIn]
      exact (Finset.card_insert_le _ _).trans (by simp)

def countingClipMask {n t base : ℕ} (high low : Fin n) (raw : RadixReadoutWire t base → Fin n) :
    CountingLayers n (Fintype.card (RadixReadoutWire t base)) 2 :=
  countingClipMaskFor high low raw

theorem countingClipMask_eval {n t base : ℕ} (high low : Fin n) (raw : RadixReadoutWire t base → Fin n)
    (hRaw : ∀ j, raw j ≠ high ∧ raw j ≠ low) (x : Cube n) (j : RadixReadoutWire t base) :
    (countingClipMask high low raw).run x (Fintype.equivFin (RadixReadoutWire t base) j) =
      if x high then Sum.elim (fun _ => false) (fun _ => true) j
      else if x low then false else x (raw j) :=
  countingClipMaskFor_eval high low raw hRaw x j

theorem countingClipMask_width {n t base : ℕ} (high low : Fin n) (raw : RadixReadoutWire t base → Fin n) :
    (countingClipMask high low raw).maxWidth = max n (t*(base-1)+2) := by
  simpa only [countingClipMask,Fintype.card_prod,Fintype.card_fin] using countingClipMaskFor_width high low raw

theorem countingClipMask_fanIn {n t base : ℕ} (high low : Fin n) (raw : RadixReadoutWire t base → Fin n) :
    (countingClipMask high low raw).maxFanIn ≤ 3 :=
  countingClipMaskFor_fanIn high low raw

end
end NeuralGeneralization.Agnostic
