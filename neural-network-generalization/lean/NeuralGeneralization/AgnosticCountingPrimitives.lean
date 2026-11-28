import NeuralGeneralization.AgnosticCountingGate

/-! Counting gates for arbitrary conjunctions, disjunctions, and signed
literal checks. The multiplicity is one on every selected wire. -/

namespace NeuralGeneralization.Agnostic.CountingGate
open scoped BigOperators

variable {I : Type*} [Fintype I] [DecidableEq I]

def literalsGate (wires : Finset I) (negated : I → Bool) (j : ℕ) : CountingGate I where
  multiplicity i := if i ∈ wires then 1 else 0
  complemented := negated
  threshold := j

theorem literalsGate_fanIn (s : Finset I) (negated : I → Bool) (j : ℕ) :
    (literalsGate s negated j).fanIn = s.card := by
  change (∑ i : I, if i ∈ s then 1 else 0) = s.card
  exact (Finset.card_eq_sum_ite (Finset.subset_univ s)).symm

theorem literalsGate_count (s : Finset I) (negated : I → Bool) (j : ℕ) (x : I → Bool) :
    (literalsGate s negated j).count x = (s.filter fun i => x i ≠ negated i).card := by
  change (∑ i : I, if x i ≠ negated i then (if i ∈ s then 1 else 0) else 0) = _
  calc
    _ = ∑ i ∈ s, (if x i ≠ negated i then (if i ∈ s then 1 else 0) else 0 : ℕ) :=
      (Finset.sum_subset (Finset.subset_univ s) (fun i _ hi => by simp [hi])).symm
    _ = ∑ i ∈ s, (if x i ≠ negated i then 1 else 0 : ℕ) :=
      Finset.sum_congr rfl (fun i hi => by simp only [hi,if_true])
    _ = _ := Finset.sum_boole (R := ℕ) _ s

def allLiterals (s : Finset I) (negated : I → Bool) : CountingGate I :=
  literalsGate s negated s.card

def anyLiterals (s : Finset I) (negated : I → Bool) : CountingGate I :=
  literalsGate s negated 1

theorem allLiterals_eval (s : Finset I) (negated x : I → Bool) :
    (allLiterals s negated).eval x = true ↔ ∀ i ∈ s, x i ≠ negated i := by
  unfold allLiterals eval
  rw [decide_eq_true_eq,literalsGate_count]
  exact ⟨fun h => Finset.card_filter_eq_iff.mp (le_antisymm (Finset.card_filter_le _ _) h),
    fun h => (Finset.card_filter_eq_iff.mpr h).symm.le⟩

theorem anyLiterals_eval (s : Finset I) (negated x : I → Bool) :
    (anyLiterals s negated).eval x = true ↔ ∃ i ∈ s, x i ≠ negated i := by
  unfold anyLiterals eval
  rw [decide_eq_true_eq,literalsGate_count]
  exact Finset.card_pos.trans Finset.filter_nonempty_iff

def copyLiteral (i : I) (negative : Bool := false) : CountingGate I :=
  anyLiterals {i} (fun _ => negative)

theorem copyLiteral_eval (i : I) (negative : Bool) (x : I → Bool) :
    (copyLiteral i negative).eval x = (x i ^^ negative) := by
  have h := anyLiterals_eval {i} (fun _ => negative) x
  simp only [Finset.mem_singleton,exists_eq_left] at h
  unfold copyLiteral
  cases hi : x i <;> cases negative <;> simp_all

end NeuralGeneralization.Agnostic.CountingGate
