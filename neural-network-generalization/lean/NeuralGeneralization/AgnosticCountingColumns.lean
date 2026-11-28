import NeuralGeneralization.AgnosticCountingPrimitives
import NeuralGeneralization.AgnosticDigitalCarry

/-! The first three layers of the block adder build column-sum tests and
one-hot tests for adjacent pairs of column sums. -/

namespace NeuralGeneralization.Agnostic
open CountingGate
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2300000
set_option backward.isDefEq.respectTransparency false

abbrev ColumnThresholdWire (J cap : ℕ) := Fin J × Fin (cap+2)
abbrev ColumnValueWire (J cap : ℕ) := Fin J × Fin (cap+1)
abbrev ColumnPairWire (J cap : ℕ) := Fin J × (Fin (cap+1) × Fin (cap+1))

def countLayer {I O : Type*} [Fintype I] (g : O → CountingGate I) (x : I → Bool) : O → Bool :=
  fun i => (g i).eval x

def columnThresholdGate {I : Type*} {J cap : ℕ}
    (digits : Fin J → I → ℕ) (negated : I → Bool) (w : ColumnThresholdWire J cap) : CountingGate I :=
  ⟨digits w.1,negated,w.2.val⟩

def weightedColumnSum {I : Type*} [Fintype I] {J : ℕ}
    (digits : Fin J → I → ℕ) (negated x : I → Bool) (j : Fin J) : ℕ :=
  ∑ i, if x i ≠ negated i then digits j i else 0

theorem columnThresholdGate_eval {I : Type*} [Fintype I] {J cap : ℕ}
    (digits : Fin J → I → ℕ) (negated x : I → Bool) (w : ColumnThresholdWire J cap) :
    (columnThresholdGate digits negated w).eval x = true ↔ w.2.val ≤ weightedColumnSum digits negated x w.1 := by
  exact decide_eq_true_iff

def valueLowerWire {J cap : ℕ} (w : ColumnValueWire J cap) : ColumnThresholdWire J cap :=
  (w.1,⟨w.2.val,by omega⟩)

def valueUpperWire {J cap : ℕ} (w : ColumnValueWire J cap) : ColumnThresholdWire J cap :=
  (w.1,⟨w.2.val+1,by omega⟩)

theorem valueLowerWire_ne_upper {J cap : ℕ} (w : ColumnValueWire J cap) :
    valueLowerWire w ≠ valueUpperWire w := by
  intro h
  have h' := congrArg (fun u : ColumnThresholdWire J cap => u.2.val) h
  change w.2.val = w.2.val+1 at h'
  omega

def columnValueGate {J cap : ℕ} (w : ColumnValueWire J cap) : CountingGate (ColumnThresholdWire J cap) :=
  allLiterals {valueLowerWire w,valueUpperWire w} (fun u => decide (u = valueUpperWire w))

theorem columnValueGate_eval {J cap : ℕ} {sum : Fin J → ℕ}
    (x : ColumnThresholdWire J cap → Bool)
    (hx : ∀ w, x w = true ↔ w.2.val ≤ sum w.1) (w : ColumnValueWire J cap) :
    (columnValueGate w).eval x = true ↔ sum w.1 = w.2.val := by
  unfold columnValueGate
  rw [allLiterals_eval]
  have hne := valueLowerWire_ne_upper w
  have hLower : x (valueLowerWire w) = true ↔ w.2.val ≤ sum w.1 := hx (valueLowerWire w)
  have hUpper : x (valueUpperWire w) = true ↔ w.2.val+1 ≤ sum w.1 := hx (valueUpperWire w)
  have he : (∀ i ∈ ({valueLowerWire w,valueUpperWire w} : Finset (ColumnThresholdWire J cap)),
      x i ≠ decide (i = valueUpperWire w)) ↔
      x (valueLowerWire w) = true ∧ x (valueUpperWire w) ≠ true := by
    simp [hne]
  rw [he,hLower]
  have hu : x (valueUpperWire w) ≠ true ↔ ¬(w.2.val+1 ≤ sum w.1) := not_congr hUpper
  rw [hu]
  omega

def previousColumn {J : ℕ} (j : Fin J) : Fin J :=
  ⟨j.val-1,lt_of_le_of_lt (Nat.sub_le _ _) j.prop⟩

def columnPairGate {J cap : ℕ} (w : ColumnPairWire J cap) : CountingGate (ColumnValueWire J cap) :=
  if w.1.val = 0 then
    if w.2.1.val = 0 then copyLiteral (w.1,w.2.2) else anyLiterals ∅ (fun _ => false)
  else allLiterals {(previousColumn w.1,w.2.1),(w.1,w.2.2)} (fun _ => false)

theorem columnPairGate_eval {J cap : ℕ} {sum : Fin J → ℕ}
    (x : ColumnValueWire J cap → Bool)
    (hx : ∀ w, x w = true ↔ sum w.1 = w.2.val) (w : ColumnPairWire J cap) :
    (columnPairGate w).eval x = true ↔
      (if w.1.val = 0 then 0 else sum (previousColumn w.1)) = w.2.1.val ∧ sum w.1 = w.2.2.val := by
  unfold columnPairGate
  split_ifs with h h'
  · rw [copyLiteral_eval]
    simpa only [Bool.xor_false,← h',true_and] using hx (w.1,w.2.2)
  · rw [anyLiterals_eval]
    simp [h',eq_comm (a := 0)]
  · rw [allLiterals_eval]
    simp only [Finset.mem_insert,Finset.mem_singleton,forall_eq_or_imp,forall_eq,Bool.not_eq_false]
    exact and_congr (hx _) (hx _)

theorem columnThresholdGate_fanIn_le {I : Type*} [Fintype I] {J cap B : ℕ}
    (digits : Fin J → I → ℕ) (negated : I → Bool) (w : ColumnThresholdWire J cap)
    (h : ∀ j i, digits j i ≤ B) :
    (columnThresholdGate digits negated w).fanIn ≤ Fintype.card I*B := by
  change (∑ i : I, digits w.1 i) ≤ _
  calc
    _ ≤ ∑ _i : I, B := Finset.sum_le_sum fun i _ => h _ _
    _ = _ := by simp

end
end NeuralGeneralization.Agnostic
