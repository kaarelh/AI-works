import NeuralGeneralization.AgnosticCountingClippedReadout
import NeuralGeneralization.AgnosticBinaryReadout
import NeuralGeneralization.AgnosticClippedModularValue

/-! The clipped affine decoder produces just the retained binary bits.
Its internal radix still has polynomially many local table entries. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers ConcreteModel Function GeneralMargin
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3700000
set_option backward.isDefEq.respectTransparency false

def binaryReadoutBlockBits (k : ℕ) : ℕ := (k+2).log2+1
def binaryReadoutBase (k : ℕ) : ℕ := 2^binaryReadoutBlockBits k

theorem binaryReadoutBlockBits_pos (k : ℕ) : 0 < binaryReadoutBlockBits k := by
  unfold binaryReadoutBlockBits
  omega

theorem binaryReadoutBase_bounds (k : ℕ) : k+2 < binaryReadoutBase k ∧ binaryReadoutBase k ≤ 2*(k+2) := by
  unfold binaryReadoutBase binaryReadoutBlockBits
  refine ⟨Nat.lt_log2_self,?_⟩
  rw [pow_succ,mul_comm]
  apply Nat.mul_le_mul_left
  rw [Nat.log2_eq_log_two]
  exact Nat.pow_log_le_self 2 (by omega)

theorem binaryReadoutBit_zero {t : ℕ} (j : BinaryReadoutWire t) : binaryReadoutBit 0 j = false := by
  simp [binaryReadoutBit,radixDigit]

theorem binaryReadoutBit_full {t : ℕ} (j : BinaryReadoutWire t) :
    binaryReadoutBit (2^t) j = Sum.elim (fun _ => false) (fun _ => true) j := by
  rcases j with j | ⟨⟩
  · have h := (radixDigit_binary_low (2^t) t j.val j.prop).symm
    rw [Nat.mod_self] at h
    have hh : radixDigit 2 (2^t) j.val = 0 := h.trans (by simp [radixDigit])
    change decide (radixDigit 2 (2^t) j.val = 1) = false
    rw [hh]
    decide
  · unfold binaryReadoutBit binaryReadoutPosition
    simp [radixDigit,Nat.div_self (show 0 < (2:ℕ)^t by positivity)]

def clippedBinaryBudget (k s t : ℕ) : ℕ :=
  clippedProgramBudget k (countedComparisonBudget k (s+t) (binaryReadoutBase k)+t+1) t

theorem countedIntegerClippedBinary {k : ℕ} (s t Q : ℕ) (b : ℤ) (a : Fin k → ℤ) :
    ∃ P : CountingLayers k (Fintype.card (BinaryReadoutWire t)) 13,
      P.maxWidth ≤ clippedBinaryBudget k s t ∧ P.maxFanIn ≤ clippedBinaryBudget k s t ∧
      ∀ (x : Cube k) (j : BinaryReadoutWire t),
        P.run x (Fintype.equivFin (BinaryReadoutWire t) j) =
          binaryReadoutBit (clippedModularValue (binaryReadoutBase k) s t (2^t) Q
            (b+∑ i, if x i then a i else 0)) j := by
  let u := binaryReadoutBlockBits k
  let B := binaryReadoutBase k
  let K := (2:ℕ)^t*(B^s/(2*Q))
  let decode := binaryReadoutGate s t u
  let R := modularAffineDecodeLayers (s+t) B ((K:ℤ)*(b+Q)) (fun i => (K:ℤ)*a i) decode
  have hu : 0 < u := binaryReadoutBlockBits_pos k
  have hBase : Fintype.card (Fin k)+2 < B := by
    simpa only [Fintype.card_fin] using (binaryReadoutBase_bounds k).1
  have hB : 0 < B := by omega
  have hR := modularAffineDecodeLayers_budget hB
    ((K:ℤ)*(b+Q)) (fun i => (K:ℤ)*a i) decode (binaryReadoutGate_fanIn s t u)
  obtain ⟨P,hW,hF,hP⟩ := countedClippedProgram Q b a R hR.1 hR.2
  refine ⟨P,?_,?_,?_⟩
  · simpa only [clippedBinaryBudget,Fintype.card_fin,Fintype.card_sum,Fintype.card_unit,add_assoc] using hW
  · simpa only [clippedBinaryBudget,Fintype.card_fin,Fintype.card_sum,Fintype.card_unit,add_assoc] using hF
  intro x j
  let A := b+∑ i, if x i then a i else 0
  have hEval : R.run (x ∘ (Fintype.equivFin (Fin k)).symm) (Fintype.equivFin (BinaryReadoutWire t) j) =
      binaryReadoutBit (countedResidue (B^(s+t+1)) ((K:ℤ)*(A+(Q:ℤ)))/B^s) j := by
    unfold R
    rw [modularAffineDecodeLayers_eval hBase]
    have he : (K:ℤ)*(b+Q)+(∑ i, if x i then (K:ℤ)*a i else 0) = (K:ℤ)*(A+Q) := by
      unfold A
      have h (i : Fin k) : (if x i then (K:ℤ)*a i else 0) = (K:ℤ)*(if x i then a i else 0) := by
        cases x i <;> simp
      simp_rw [h,← Finset.mul_sum]
      ring
    rw [he]
    exact binaryReadoutGate_eval hu _ (fun _ => by simp only [decide_eq_true_eq]; rfl) j
  rw [hP]
  change (if (Q:ℤ) < A then Sum.elim (fun _ => false) (fun _ => true) j
    else if A < -(Q:ℤ) then false
    else R.run (x ∘ (Fintype.equivFin (Fin k)).symm) (Fintype.equivFin (BinaryReadoutWire t) j)) =
      binaryReadoutBit (clippedModularValue B s t (2^t) Q A) j
  unfold clippedModularValue
  rw [hEval]
  by_cases hHi : (Q:ℤ) < A
  · rw [if_pos hHi,if_pos hHi,binaryReadoutBit_full]
  by_cases hLo : A < -(Q:ℤ)
  · rw [if_neg hHi,if_neg hHi,if_pos hLo,if_pos hLo,binaryReadoutBit_zero]
  · rw [if_neg hHi,if_neg hHi,if_neg hLo,if_neg hLo]

def binaryBooleanReadout {t : ℕ} (bits : BinaryReadoutWire t → Bool) : ℝ :=
  2*(∑ j, if bits j then (binaryReadoutWeight j:ℝ) else 0)/(2:ℝ)^t-1

theorem binaryBooleanReadout_value {t y : ℕ} (hy : y ≤ 2^t) :
    binaryBooleanReadout (t := t) (binaryReadoutBit y) = 2*(y:ℝ)/(2:ℝ)^t-1 := by
  unfold binaryBooleanReadout
  have h := binaryReadout_reconstruct hy
  have hR : (∑ j : BinaryReadoutWire t, if binaryReadoutBit y j then (binaryReadoutWeight j:ℝ) else 0) = (y:ℝ) := by
    exact_mod_cast h
  rw [hR]

end
end NeuralGeneralization.Agnostic
