import NeuralGeneralization.AgnosticCountingDigits

/-! A constant-depth block adder built from the literal counting gates.
The output describes each corrected base digit by a one-hot vector. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2300000
set_option backward.isDefEq.respectTransparency false

def countingBlockAdder {I : Type*} [Fintype I] {J cap base : ℕ}
    (digits : Fin J → I → ℕ) (negated x : I → Bool) : Fin J × Fin base → Bool :=
  let s₁ : ColumnThresholdWire J cap → Bool := countLayer (columnThresholdGate digits negated) x
  let s₂ : ColumnValueWire J cap → Bool := countLayer columnValueGate s₁
  let s₃ : ColumnPairWire J cap → Bool := countLayer columnPairGate s₂
  let s₄ : ColumnFlagWire J cap → Bool := countLayer (columnFlagGate base) s₃
  let s₅ : CarryCandidateWire J cap → Bool := countLayer carryCandidateGate s₄
  let s₆ : ColumnCarryWire J cap → Bool := countLayer columnCarryGate s₅
  let s₇ : DigitChoiceWire J cap → Bool := countLayer digitChoiceGate s₆
  countLayer blockDigitGate s₇

theorem countingBlockAdder_digit {I : Type*} [Fintype I] {J cap base : ℕ}
    (digits : Fin J → I → ℕ) (negated x : I → Bool)
    (hBase : 1 < base)
    (hCap : ∀ j, weightedColumnSum digits negated x j ≤ cap)
    (hCols : ∀ j : ℕ, columnSeq (weightedColumnSum digits negated x) j/base+1 < base)
    (w : Fin J × Fin base) :
    countingBlockAdder (cap := cap) digits negated x w = true ↔
      digitalDigit base (columnSeq (weightedColumnSum digits negated x)) w.1.val = w.2.val := by
  let sum := weightedColumnSum digits negated x
  let s₁ : ColumnThresholdWire J cap → Bool := countLayer (columnThresholdGate digits negated) x
  let s₂ : ColumnValueWire J cap → Bool := countLayer columnValueGate s₁
  let s₃ : ColumnPairWire J cap → Bool := countLayer columnPairGate s₂
  let s₄ : ColumnFlagWire J cap → Bool := countLayer (columnFlagGate base) s₃
  let s₅ : CarryCandidateWire J cap → Bool := countLayer carryCandidateGate s₄
  let s₆ : ColumnCarryWire J cap → Bool := countLayer columnCarryGate s₅
  let s₇ : DigitChoiceWire J cap → Bool := countLayer digitChoiceGate s₆
  have h₁ (w : ColumnThresholdWire J cap) : s₁ w = true ↔ w.2.val ≤ sum w.1 :=
    columnThresholdGate_eval digits negated x w
  have h₂ (w : ColumnValueWire J cap) : s₂ w = true ↔ sum w.1 = w.2.val :=
    columnValueGate_eval s₁ h₁ w
  have h₃ (w : ColumnPairWire J cap) : s₃ w = true ↔ previousColumnValue sum w.1 = w.2.1.val ∧
      sum w.1 = w.2.2.val := columnPairGate_eval s₂ h₂ w
  have h₄ (j : Fin J) (c : Bool) : s₄ (.inr (j,c)) = true ↔
      columnFlagCondition base (previousColumnValue sum j) (sum j) c :=
    columnFlagGate_flag base sum hCap s₃ h₃ j c
  have h₅ (i j : Fin J) : s₅ (.inr (i,j)) = true ↔ i.val ≤ j.val ∧
      blockCarryGenerates base (columnSeq sum) i.val ∧
      ∀ k : Fin J, i.val < k.val → k.val ≤ j.val → blockCarryPropagates base (columnSeq sum) k.val :=
    carryCandidateGate_candidate sum base s₄ h₄ i j
  have h₆ (j : Fin J) : s₆ (.inr j) = true ↔ blockCarryLookahead base (columnSeq sum) j.val :=
    columnCarryGate_carry sum base s₅ h₅ j
  have hp (p : ColumnPairWire J cap) : s₆ (.inl p) = true ↔
      previousColumnValue sum p.1 = p.2.1.val ∧ sum p.1 = p.2.2.val := by
    have ha : s₆ (.inl p) = s₅ (.inl p) := columnCarryGate_pair s₅ p
    have hb : s₅ (.inl p) = s₄ (.inl p) := carryCandidateGate_pair s₄ p
    have hc : s₄ (.inl p) = s₃ p := columnFlagGate_pair base s₃ p
    rw [ha,hb,hc,h₃]
  have h₇ (p : ColumnPairWire J cap) (e : Bool) : s₇ (p,e) = true ↔
      (previousColumnValue sum p.1 = p.2.1.val ∧ sum p.1 = p.2.2.val) ∧
        previousCarryBit base sum p.1 = e :=
    digitChoiceGate_eval base sum s₆ hp h₆ p e
  exact blockDigitGate_eval hBase sum hCap hCols s₇ h₇ w

theorem countingBlockAdder_bounded_inputs {I : Type*} [Fintype I] {J base : ℕ}
    (digits : Fin J → I → ℕ) (negated x : I → Bool)
    (hBase : Fintype.card I+1 < base) (hDigit : ∀ j i, digits j i ≤ base)
    (w : Fin J × Fin base) :
    countingBlockAdder (cap := Fintype.card I*base) digits negated x w = true ↔
      digitalDigit base (columnSeq (weightedColumnSum digits negated x)) w.1.val = w.2.val := by
  have hB0 : 0 < base := by omega
  have hCap (j : Fin J) : weightedColumnSum digits negated x j ≤ Fintype.card I*base := by
    calc
      _ ≤ ∑ _i : I, base := Finset.sum_le_sum fun i _ => by split_ifs; exact hDigit _ _; omega
      _ = _ := by simp
  apply countingBlockAdder_digit digits negated x (by omega) hCap
  intro n
  have hN : columnSeq (weightedColumnSum digits negated x) n ≤ Fintype.card I*base := by
    unfold columnSeq
    split_ifs
    · exact hCap _
    · omega
  have hDiv := Nat.div_le_div_right (c := base) hN
  rw [Nat.mul_div_cancel _ hB0] at hDiv
  omega

end
end NeuralGeneralization.Agnostic
