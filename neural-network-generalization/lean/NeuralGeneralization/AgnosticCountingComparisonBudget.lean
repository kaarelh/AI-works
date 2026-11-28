import NeuralGeneralization.AgnosticCountingComparisonLayers
import NeuralGeneralization.AgnosticBooleanAffine

/-! Explicit width and fan-in resources for the coefficient-independent
Boolean affine threshold compiler. -/

namespace NeuralGeneralization.Agnostic
open CountingGate CountingLayers ConcreteModel Function
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2700000
set_option backward.isDefEq.respectTransparency false

def countedComparisonBudget (n J base : ℕ) : ℕ :=
  let L := J+1
  let cap := (n+1)*base
  let P := L*((cap+1)*(cap+1))
  n+(n+1)+cap+L*(cap+2)+L*(cap+1)+P+(P+L*2)+(P+L*L)+(P+L)+P*2+L*base+1

theorem countedNaturalComparisonLayers_budget {I : Type*} [Fintype I] {base : ℕ}
    (hBase : 1 < base) (J threshold : ℕ) (weights : I → ℕ) (negated : I → Bool) :
    let S := countedComparisonBudget (Fintype.card I) J base
    let P := countedNaturalComparisonLayers hBase J threshold weights negated
    P.maxWidth ≤ S ∧ P.maxFanIn ≤ S := by
  intro S P
  let attach := enumeratedCountingLayer (attachTrueCountGate (I := I))
  let a := Sum.elim weights (fun _ : Unit => base^J-threshold)
  let b := Sum.elim negated (fun _ : Unit => false)
  let core := countingBlockAdderLayers (J := J+1) (cap := Fintype.card (I ⊕ Unit)*base) base
    (sumBlockColumns base a) b
  let select := enumeratedCountingLayer (extractThresholdGate (J := J) hBase threshold)
  let finish := CountingLayers.prepend select (.done (Fintype.card Unit))
  have hCW : core.maxWidth ≤ S := by
    unfold core S countedComparisonBudget
    rw [countingBlockAdderLayers_width]
    simp only [Fintype.card_sum,Fintype.card_unit,max_le_iff]
    omega
  have hCIn : core.maxFanIn ≤ S := by
    apply (countingBlockAdderLayers_fanIn base _ _ ?_).trans
    · apply max_le _ hCW
      unfold S countedComparisonBudget
      simp only [Fintype.card_sum,Fintype.card_unit]
      omega
    exact fun j i => (radixDigit_lt (by omega : 0 < base) (a i) j.val).le
  have hFW : finish.maxWidth ≤ S := by
    unfold finish S countedComparisonBudget
    simp only [CountingLayers.maxWidth,Fintype.card_prod,Fintype.card_fin,Fintype.card_unit,max_le_iff]
    omega
  have hAttach (i : Fin (Fintype.card (I ⊕ Unit))) : (attach i).fanIn ≤ 1 := by
    unfold attach
    rw [enumeratedCountingLayer_fanIn]
    rcases (Fintype.equivFin (I ⊕ Unit)).symm i with j | u
    · simp [attachTrueCountGate,copyLiteral,anyLiterals,literalsGate_fanIn]
    · simp [attachTrueCountGate,allLiterals,literalsGate_fanIn]
  have hSelect (i : Fin (Fintype.card Unit)) : (select i).fanIn ≤ 1 := by
    unfold select
    rw [enumeratedCountingLayer_fanIn]
    unfold extractThresholdGate
    split_ifs <;> simp [copyLiteral,anyLiterals,literalsGate_fanIn]
  have hOne : 1 ≤ S := by simp [S,countedComparisonBudget]
  have hIn : Fintype.card I ≤ S := by
    dsimp [S,countedComparisonBudget]
    omega
  change (CountingLayers.prepend attach (CountingLayers.append finish core)).maxWidth ≤ S ∧ _
  constructor
  · simp only [CountingLayers.maxWidth,max_le_iff]
    exact ⟨hIn,(CountingLayers.maxWidth_append finish core).trans (max_le hCW hFW)⟩
  · change max (Finset.univ.sup fun i => (attach i).fanIn) (CountingLayers.append finish core).maxFanIn ≤ S
    rw [CountingLayers.maxFanIn_append]
    apply max_le (Finset.sup_le (fun i _ => (hAttach i).trans hOne))
    apply max_le hCIn
    unfold finish
    simp only [CountingLayers.maxFanIn,Nat.max_zero]
    exact Finset.sup_le (fun i _ => (hSelect i).trans hOne)

theorem affineBoolean_counting_threshold {k : ℕ} (a : Fin (k+1) → ℝ) :
    ∃ P : CountingLayers (Fintype.card (Fin k)) (Fintype.card Unit) 10,
      P.maxWidth ≤ countedComparisonBudget k (k+2) (k+3) ∧
      P.maxFanIn ≤ countedComparisonBudget k (k+2) (k+3) ∧
      ∀ x : Cube k, P.run (x ∘ (Fintype.equivFin (Fin k)).symm) (Fintype.equivFin Unit ()) = true ↔
        0 < booleanAffineValue a x := by
  obtain ⟨w,hw,hSign⟩ := boolean_affine_integer_threshold a
  let b := w 0
  let u (i : Fin k) := w i.succ
  let P := countedSignedComparisonLayers (base := k+3) (show 1 < k+3 by omega) (k+2) b u
  let offset := ∑ i, if u i < 0 then (u i).natAbs else 0
  have hB := countedNaturalComparisonLayers_budget (base := k+3) (show 1 < k+3 by omega) (k+2)
    ((1-b+(offset:ℤ)).toNat) (fun i => (u i).natAbs) (fun i => decide (u i < 0))
  refine ⟨P,?_,?_,?_⟩
  · simpa only [P,countedSignedComparisonLayers,offset,Fintype.card_fin] using hB.1
  · simpa only [P,countedSignedComparisonLayers,offset,Fintype.card_fin] using hB.2
  intro x
  have hWeight : (∑ i, (u i).natAbs) < (k+3)^(k+2) := by
    have h (i : Fin k) : (u i).natAbs ≤ (k+1).factorial := by
      rw [← Nat.cast_le (α := ℤ),Int.natCast_natAbs]
      exact hw i.succ
    calc
      _ ≤ ∑ _i : Fin k, (k+1).factorial := Finset.sum_le_sum fun i _ => h i
      _ = k*(k+1).factorial := by simp
      _ ≤ k*(k+1)^(k+1) := Nat.mul_le_mul_left _ (Nat.factorial_le_pow _)
      _ ≤ k*(k+3)^(k+1) := Nat.mul_le_mul_left _ (Nat.pow_le_pow_left (by omega) _)
      _ < _ := by
        have hpow : 0 < (k+3)^(k+1) := by positivity
        have hk : k < k+3 := by omega
        exact (Nat.mul_lt_mul_of_pos_right hk hpow).trans_eq (by rw [pow_succ (k+3) (k+1),mul_comm])
  have hFit : Fintype.card (Fin k)+2 < k+3 := by simp
  have hCircuit := countedSignedComparisonLayers_correct (J := k+2) b u x hFit hWeight
  apply hCircuit.trans
  have he : b+(∑ i, if x i then u i else 0) = ∑ i, booleanAffineRow x i*w i := by
    rw [Fin.sum_univ_succ]
    simp only [booleanAffineRow,Fin.cases_zero,Fin.cases_succ,one_mul,b]
    apply congrArg (fun t => w 0+t)
    exact Finset.sum_congr rfl (fun i _ => by cases x i <;> simp [u])
  simpa only [he] using hSign x

end
end NeuralGeneralization.Agnostic
