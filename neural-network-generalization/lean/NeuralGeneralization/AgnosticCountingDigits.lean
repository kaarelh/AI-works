import NeuralGeneralization.AgnosticCountingLookahead

/-! Two counting layers decode each corrected base digit. The output
one-hot representation can be read as any fixed function of the digit. -/

namespace NeuralGeneralization.Agnostic
open CountingGate
open scoped BigOperators Classical

noncomputable section
set_option maxHeartbeats 2300000
set_option backward.isDefEq.respectTransparency false

abbrev DigitChoiceWire (J cap : ℕ) := ColumnPairWire J cap × Bool

def previousCarryBit {J : ℕ} (base : ℕ) (sum : Fin J → ℕ) (j : Fin J) : Bool :=
  if j.val = 0 then false else decide (blockCarryLookahead base (columnSeq sum) (previousColumn j).val)

def digitChoiceGate {J cap : ℕ} (w : DigitChoiceWire J cap) : CountingGate (ColumnCarryWire J cap) :=
  if w.1.1.val = 0 then
    if w.2 then anyLiterals ∅ (fun _ => false) else copyLiteral (.inl w.1)
  else
    allLiterals {.inl w.1,.inr (previousColumn w.1.1)}
      (fun k => !w.2 && decide (k = .inr (previousColumn w.1.1)))

theorem digitChoiceGate_eval {J cap : ℕ} (base : ℕ) (sum : Fin J → ℕ) (x : ColumnCarryWire J cap → Bool)
    (hPair : ∀ p, x (.inl p) = true ↔ previousColumnValue sum p.1 = p.2.1.val ∧ sum p.1 = p.2.2.val)
    (hCarry : ∀ j, x (.inr j) = true ↔ blockCarryLookahead base (columnSeq sum) j.val)
    (p : ColumnPairWire J cap) (e : Bool) :
    (digitChoiceGate (p,e)).eval x = true ↔
      (previousColumnValue sum p.1 = p.2.1.val ∧ sum p.1 = p.2.2.val) ∧
        previousCarryBit base sum p.1 = e := by
  have hBit (j : Fin J) : x (.inr j) = decide (blockCarryLookahead base (columnSeq sum) j.val) := by
    cases h : x (.inr j)
    · exact (decide_eq_false fun hn => Bool.false_ne_true ((h.symm.trans ((hCarry j).mpr hn)))).symm
    · exact (decide_eq_true ((hCarry j).mp h)).symm
  unfold digitChoiceGate previousCarryBit
  by_cases hj : p.1.val = 0
  · cases e <;> simp [hj,anyLiterals_eval,copyLiteral_eval,hPair]
  have hChoice :
      (∀ i ∈ ({.inl p,.inr (previousColumn p.1)} : Finset (ColumnCarryWire J cap)),
        x i ≠ (!e && decide (i = .inr (previousColumn p.1)))) ↔
      x (.inl p) = true ∧ x (.inr (previousColumn p.1)) = e := by
    cases e <;> simp
  simp only [hj,if_false,allLiterals_eval,hChoice,hPair,hBit]

def blockDigitGate {J cap base : ℕ} (w : Fin J × Fin base) : CountingGate (DigitChoiceWire J cap) :=
  anyLiterals (Finset.univ.filter fun p : DigitChoiceWire J cap =>
    p.1.1 = w.1 ∧
    ((p.1.2.2.val%base+p.1.2.1.val/base)+(if p.2 then 1 else 0))%base = w.2.val) (fun _ => false)

theorem digitalDigit_eq_previous {J base : ℕ} (hBase : 1 < base) (sum : Fin J → ℕ)
    (hColumns : ∀ j, (columnSeq sum j)/base+1 < base) (j : Fin J) :
    digitalDigit base (columnSeq sum) j.val =
      (sum j%base+previousColumnValue sum j/base+(if previousCarryBit base sum j then 1 else 0))%base := by
  by_cases h : j.val = 0
  · have hSeq := columnSeq_apply sum j
    rw [h] at hSeq
    simp only [h,digitalDigit,digitalCarry,add_zero,previousColumnValue,previousCarryBit,if_true,
      Bool.false_eq_true,if_false,Nat.zero_div,Nat.mod_mod,hSeq]
  let i := previousColumn j
  have hi : i.val+1 = j.val := by
    change j.val-1+1 = j.val
    omega
  have hDigit := digitalDigit_eq_lookahead hBase (columnSeq sum) hColumns i.val
  rw [hi,columnSeq_apply,columnSeq_apply] at hDigit
  rw [hDigit,previousColumnValue,previousCarryBit,if_neg h,if_neg h]
  by_cases he : blockCarryLookahead base (columnSeq sum) i.val <;> simp [he,i]

theorem blockDigitGate_eval {J cap base : ℕ} (hBase : 1 < base) (sum : Fin J → ℕ)
    (hCap : ∀ j, sum j ≤ cap) (hCols : ∀ j, (columnSeq sum j)/base+1 < base)
    (x : DigitChoiceWire J cap → Bool)
    (hChoice : ∀ p e, x (p,e) = true ↔
      (previousColumnValue sum p.1 = p.2.1.val ∧ sum p.1 = p.2.2.val) ∧
          previousCarryBit base sum p.1 = e) (w : Fin J × Fin base) :
    (blockDigitGate w).eval x = true ↔ digitalDigit base (columnSeq sum) w.1.val = w.2.val := by
  rw [digitalDigit_eq_previous hBase sum hCols]
  simp only [blockDigitGate,anyLiterals_eval,Finset.mem_filter,Finset.mem_univ,true_and,Bool.not_eq_false]
  constructor
  · rintro ⟨⟨⟨j,a,b⟩,e⟩,⟨hj,hd⟩,hx⟩
    change j = w.1 at hj
    subst j
    obtain ⟨⟨ha,hb⟩,he⟩ := (hChoice (w.1,(a,b)) e).mp hx
    rw [ha,hb,he]
    exact hd
  · intro hd
    have hp : previousColumnValue sum w.1 ≤ cap := by
      unfold previousColumnValue
      split_ifs
      · exact Nat.zero_le _
      · exact hCap _
    let p : ColumnPairWire J cap :=
      (w.1,(⟨previousColumnValue sum w.1,Nat.lt_succ_of_le hp⟩,
        ⟨sum w.1,Nat.lt_succ_of_le (hCap _)⟩))
    let e := previousCarryBit base sum w.1
    exact ⟨(p,e),⟨rfl,hd⟩,(hChoice p e).mpr ⟨⟨rfl,rfl⟩,rfl⟩⟩

end
end NeuralGeneralization.Agnostic
