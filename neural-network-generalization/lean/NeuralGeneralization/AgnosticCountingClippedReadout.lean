import NeuralGeneralization.AgnosticCountingClipMask
import NeuralGeneralization.AgnosticCountingParallelPrograms
import NeuralGeneralization.AgnosticModularReadoutLayers
import NeuralGeneralization.AgnosticClippedRadixApproximation

/-! The clipped rational readout is a thirteen-layer counting program,
independent of the magnitudes of its integer coefficients. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers CountingGate ConcreteModel Function
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3300000
set_option backward.isDefEq.respectTransparency false

theorem booleanAffineValue_int {k : ℕ} (b : ℤ) (u : Fin k → ℤ) (x : Cube k) :
    booleanAffineValue (Fin.cases (b:ℝ) (fun i => (u i:ℝ))) x =
      ((b+∑ i, if x i then u i else 0 : ℤ):ℝ) := by
  unfold booleanAffineValue
  rw [Fin.sum_univ_succ]
  push_cast
  simp only [booleanAffineRow,Fin.cases_zero,Fin.cases_succ,Int.cast_one,one_mul]
  congr 1
  exact Finset.sum_congr rfl (fun i _ => by cases x i <;> simp)

def clippedProgramBudget (k M output : ℕ) : ℕ :=
  k+3*max M (countedComparisonBudget k (k+2) (k+3))+(output+2)+3

theorem countedClippedProgram {k : ℕ} {J : Type*} [Fintype J] [DecidableEq J]
    (Q : ℕ) (b : ℤ) (u : Fin k → ℤ)
    (R : CountingLayers (Fintype.card (Fin k)) (Fintype.card (J ⊕ Unit)) 10)
    {M₀ : ℕ} (hRW : R.maxWidth ≤ M₀) (hRF : R.maxFanIn ≤ M₀) :
    ∃ P : CountingLayers k (Fintype.card (J ⊕ Unit)) 13,
      P.maxWidth ≤ clippedProgramBudget k M₀ (Fintype.card J) ∧
      P.maxFanIn ≤ clippedProgramBudget k M₀ (Fintype.card J) ∧
      ∀ (x : Cube k) (j : J ⊕ Unit),
        let A := b+∑ i, if x i then u i else 0
        P.run x (Fintype.equivFin (J ⊕ Unit) j) =
          if (Q:ℤ) < A then Sum.elim (fun _ => false) (fun _ => true) j
          else if A < -(Q:ℤ) then false
          else R.run (x ∘ (Fintype.equivFin (Fin k)).symm) (Fintype.equivFin (J ⊕ Unit) j) := by
  let W := J ⊕ Unit
  let hi : Fin (k+1) → ℝ := Fin.cases ((b-(Q:ℤ):ℤ):ℝ) (fun i : Fin k => (u i:ℝ))
  let lo : Fin (k+1) → ℝ := Fin.cases ((-(Q:ℤ)-b:ℤ):ℝ) (fun i : Fin k => ((-u i:ℤ):ℝ))
  obtain ⟨Ph,hWh,hFh,hRh⟩ := affineBoolean_counting_threshold hi
  obtain ⟨Pl,hWl,hFl,hRl⟩ := affineBoolean_counting_threshold lo
  let M := max M₀ (countedComparisonBudget k (k+2) (k+3))
  let o : Fin 3 → ℕ := Fin.cases (Fintype.card W) (fun _ => Fintype.card Unit)
  let family : (j : Fin 3) → CountingLayers (Fintype.card (Fin k)) (o j) 10 :=
    Fin.cases (motive := fun j => CountingLayers (Fintype.card (Fin k)) (o j) 10) R
      (Fin.cases Ph (fun _ => Pl))
  have hW : ∀ j, (family j).maxWidth ≤ M := by
    intro j
    refine Fin.cases ?_ (Fin.cases ?_ (fun _ => ?_)) j
    · exact hRW.trans (le_max_left _ _)
    · exact hWh.trans (le_max_right _ _)
    · exact hWl.trans (le_max_right _ _)
  have hF : ∀ j, (family j).maxFanIn ≤ M := by
    intro j
    refine Fin.cases ?_ (Fin.cases ?_ (fun _ => ?_)) j
    · exact hRF.trans (le_max_left _ _)
    · exact hFh.trans (le_max_right _ _)
    · exact hFl.trans (le_max_right _ _)
  let parallel := parallelCountingPrograms family hW
  let raw (j : W) := parallelCountingOutput family hW 0 (Fintype.equivFin W j)
  let high := parallelCountingOutput family hW 1 (Fintype.equivFin Unit ())
  let low := parallelCountingOutput family hW 2 (Fintype.equivFin Unit ())
  let mask := countingClipMaskFor high low raw
  let P := mask.append parallel
  let S := clippedProgramBudget k M₀ (Fintype.card J)
  have hB : k+3*M ≤ S ∧ Fintype.card J+2 ≤ S ∧ 3 ≤ S ∧ M ≤ S := by
    change k+3*M ≤ k+3*M+(Fintype.card J+2)+3 ∧ Fintype.card J+2 ≤ k+3*M+(Fintype.card J+2)+3 ∧
      3 ≤ k+3*M+(Fintype.card J+2)+3 ∧ M ≤ k+3*M+(Fintype.card J+2)+3
    omega
  refine ⟨P,?_,?_,?_⟩
  · apply (maxWidth_append mask parallel).trans
    rw [show parallel.maxWidth = k+3*M from parallelCountingPrograms_width family hW,
      show mask.maxWidth = max (k+3*M) (Fintype.card J+2) from countingClipMaskFor_width high low raw]
    exact max_le hB.1 (max_le hB.1 hB.2.1)
  · unfold P
    rw [maxFanIn_append]
    exact max_le ((parallelCountingPrograms_fanIn family hW hF).trans (max_le (by omega) hB.2.2.2))
      ((countingClipMaskFor_fanIn high low raw).trans hB.2.2.1)
  intro x j
  let A := b+∑ i, if x i then u i else 0
  have hRaw : ∀ j, raw j ≠ high ∧ raw j ≠ low := by
    intro j
    constructor <;> intro h
    · have he := congrArg Prod.fst (Sum.inr.inj ((parallelCountingIndex k 3 M).injective h))
      exact (by decide : (0:Fin 3) ≠ 1) he
    · have he := congrArg Prod.fst (Sum.inr.inj ((parallelCountingIndex k 3 M).injective h))
      exact (by decide : (0:Fin 3) ≠ 2) he
  have hHi : parallel.run x high = decide ((Q:ℤ) < A) := by
    unfold parallel high
    rw [parallelCountingPrograms_run]
    change Ph.run _ _ = _
    apply Bool.eq_iff_iff.mpr
    rw [hRh,booleanAffineValue_int,Int.cast_pos,decide_eq_true_eq]
    dsimp [A]
    omega
  have hLo : parallel.run x low = decide (A < -(Q:ℤ)) := by
    unfold parallel low
    rw [parallelCountingPrograms_run]
    change Pl.run _ _ = _
    apply Bool.eq_iff_iff.mpr
    rw [hRl]
    change (0 < booleanAffineValue (Fin.cases ((-(Q:ℤ)-b:ℤ):ℝ) (fun i => ((-u i:ℤ):ℝ))) x ↔ _)
    rw [booleanAffineValue_int,Int.cast_pos,decide_eq_true_eq]
    have hS : (∑ i, if x i then -u i else 0) = -(∑ i, if x i then u i else 0) := by
      rw [← Finset.sum_neg_distrib]
      exact Finset.sum_congr rfl (fun i _ => by cases x i <;> simp)
    rw [hS]
    dsimp [A]
    omega
  have hEval : parallel.run x (raw j) = R.run (x ∘ (Fintype.equivFin (Fin k)).symm) (Fintype.equivFin W j) := by
    unfold parallel raw
    rw [parallelCountingPrograms_run]
    rfl
  unfold P mask
  rw [run_append,countingClipMaskFor_eval high low raw hRaw,hHi,hLo,hEval]
  simp only [decide_eq_true_eq,A]
  rfl

def clippedReadoutBudget (k s t : ℕ) : ℕ :=
  clippedProgramBudget k (modularReadoutBudget k s t (k+3)) (t*(k+3-1))

theorem countedIntegerClipped {k : ℕ} (s t Q : ℕ) (b : ℤ) (u : Fin k → ℤ) :
    ∃ P : CountingLayers k (Fintype.card (RadixReadoutWire t (k+3))) 13,
      P.maxWidth ≤ clippedReadoutBudget k s t ∧ P.maxFanIn ≤ clippedReadoutBudget k s t ∧
      ∀ (x : Cube k) (j : RadixReadoutWire t (k+3)),
        P.run x (Fintype.equivFin (RadixReadoutWire t (k+3)) j) =
          clippedRadixBits s t (k+3) Q (b+∑ i, if x i then u i else 0) j := by
  let B := k+3
  let K := B^t*(B^s/(2*Q))
  let R := modularReadoutLayers s t B ((K:ℤ)*(b+Q)) (fun i => (K:ℤ)*u i)
  have hRB := modularReadoutLayers_budget (s := s) (t := t) (base := B) (by omega)
    ((K:ℤ)*(b+Q)) (fun i : Fin k => (K:ℤ)*u i)
  obtain ⟨P,hW,hF,hRun⟩ := countedClippedProgram Q b u R hRB.1 hRB.2
  refine ⟨P,?_,?_,?_⟩
  · simpa only [clippedReadoutBudget,Fintype.card_fin,Fintype.card_prod] using hW
  · simpa only [clippedReadoutBudget,Fintype.card_fin,Fintype.card_prod] using hF
  intro x j
  rw [hRun]
  let A := b+∑ i, if x i then u i else 0
  have hBase : Fintype.card (Fin k)+2 < B := by simp [B]
  have hMod : R.run (x ∘ (Fintype.equivFin (Fin k)).symm)
      (Fintype.equivFin (RadixReadoutWire t B) j) =
      radixReadoutBit B (countedResidue (B^(s+t+1)) ((K:ℤ)*(A+(Q:ℤ)))/B^s) j := by
    unfold R
    rw [modularReadoutLayers_eval hBase]
    rw [show (K:ℤ)*(b+Q)+(∑ i, if x i then (K:ℤ)*u i else 0) = (K:ℤ)*(A+Q) by
      unfold A
      have h (i : Fin k) : (if x i then (K:ℤ)*u i else 0) = (K:ℤ)*(if x i then u i else 0) := by
        cases x i <;> simp
      simp_rw [h,← Finset.mul_sum]
      ring]
  rw [hMod]
  rfl

end
end NeuralGeneralization.Agnostic
