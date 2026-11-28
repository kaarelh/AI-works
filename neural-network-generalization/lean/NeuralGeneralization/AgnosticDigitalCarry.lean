import Mathlib.Data.Nat.ModEq
import Mathlib.Algebra.BigOperators.Intervals
import Mathlib.Tactic

/-! Base-block addition by carry lookahead. The block size can be the
first power of two above the number of summands, so all local tables
have polynomial size. -/

namespace NeuralGeneralization.Agnostic

open scoped BigOperators Classical

def digitalCarry (base : ℕ) (columns : ℕ → ℕ) : ℕ → ℕ
  | 0 => 0
  | j+1 => (columns j+digitalCarry base columns j)/base

def digitalDigit (base : ℕ) (columns : ℕ → ℕ) (j : ℕ) : ℕ :=
  (columns j+digitalCarry base columns j)%base

def previousColumnQuotient (base : ℕ) (columns : ℕ → ℕ) : ℕ → ℕ
  | 0 => 0
  | j+1 => columns j/base

def blockCarryGenerates (base : ℕ) (columns : ℕ → ℕ) (j : ℕ) : Prop :=
  base ≤ columns j%base+previousColumnQuotient base columns j

def blockCarryPropagates (base : ℕ) (columns : ℕ → ℕ) (j : ℕ) : Prop :=
  columns j%base+previousColumnQuotient base columns j+1 = base

def blockCarryLookahead (base : ℕ) (columns : ℕ → ℕ) (j : ℕ) : Prop :=
  ∃ i ≤ j, blockCarryGenerates base columns i ∧
    ∀ k, i < k → k ≤ j → blockCarryPropagates base columns k

theorem blockCarryLookahead_zero (base : ℕ) (columns : ℕ → ℕ) (hb : 0 < base) :
    ¬blockCarryLookahead base columns 0 := by
  rintro ⟨i,hi,hGen,_⟩
  obtain rfl : i = 0 := by omega
  exact (Nat.mod_lt (columns 0) hb).not_ge (by
    simpa only [blockCarryGenerates,previousColumnQuotient,add_zero] using hGen)

theorem blockCarryLookahead_succ (base : ℕ) (columns : ℕ → ℕ) (j : ℕ) :
    blockCarryLookahead base columns (j+1) ↔
      blockCarryGenerates base columns (j+1) ∨
        (blockCarryPropagates base columns (j+1) ∧ blockCarryLookahead base columns j) := by
  constructor
  · rintro ⟨i,hi,hGen,hProp⟩
    by_cases hij : i = j+1
    · exact Or.inl (hij ▸ hGen)
    exact Or.inr ⟨hProp (j+1) (by omega) le_rfl,i,by omega,hGen,
      fun k hik hkj => hProp k hik (by omega)⟩
  · rintro (hGen | ⟨hProp,⟨i,hi,hGen,hPre⟩⟩)
    · exact ⟨j+1,le_rfl,hGen,fun _ hlt hle => (hlt.not_ge hle).elim⟩
    refine ⟨i,by omega,hGen,?_⟩
    intro k hik hkj
    by_cases hk : k = j+1
    · exact hk.symm ▸ hProp
    exact hPre k hik (by omega)

private theorem nat_add_div_small_right {a c base : ℕ} (hb : 0 < base) (hc : c < base) :
    (a+c)/base = a/base+(if base ≤ a%base+c then 1 else 0) := by
  have he : a+c = (a%base+c)+base*(a/base) := by
    have h := Nat.mod_add_div a base
    omega
  nth_rw 1 [he]
  rw [Nat.add_mul_div_left _ _ hb,add_comm]
  congr 1
  have hMod := Nat.mod_lt a hb
  split_ifs with h
  · apply Nat.div_eq_of_lt_le <;> omega
  · exact Nat.div_eq_of_lt (by omega)

theorem digitalCarry_eq_lookahead {base : ℕ} (hb : 1 < base)
    (columns : ℕ → ℕ) (hColumns : ∀ j, columns j/base+1 < base) (j : ℕ) :
    digitalCarry base columns (j+1) =
      columns j/base+(if blockCarryLookahead base columns j then 1 else 0) := by
  classical
  induction j with
  | zero =>
    simp only [digitalCarry,add_zero,if_neg (blockCarryLookahead_zero base columns (by omega))]
  | succ j ih =>
    rw [digitalCarry,ih,nat_add_div_small_right (by omega)]
    · rw [blockCarryLookahead_succ]
      simp only [blockCarryGenerates,blockCarryPropagates,previousColumnQuotient]
      by_cases h : blockCarryLookahead base columns j
      · simp [h]
        split_ifs <;> omega
      · simp [h]
    · have h := hColumns j
      split_ifs <;> omega

theorem digitalDigit_eq_lookahead {base : ℕ} (hb : 1 < base)
    (columns : ℕ → ℕ) (hColumns : ∀ j, columns j/base+1 < base) (j : ℕ) :
    digitalDigit base columns (j+1) =
      ((columns (j+1))%base+columns j/base+
        (if blockCarryLookahead base columns j then 1 else 0))%base := by
  classical
  rw [digitalDigit,digitalCarry_eq_lookahead hb columns hColumns,← Nat.mod_add_mod,add_assoc]

theorem digitalDigits_partial_value (base : ℕ) (columns : ℕ → ℕ) (n : ℕ) :
    (∑ j ∈ Finset.range n, digitalDigit base columns j*base^j)+digitalCarry base columns n*base^n =
      ∑ j ∈ Finset.range n, columns j*base^j := by
  induction n with
  | zero => simp [digitalCarry]
  | succ n ih =>
    rw [Finset.sum_range_succ,Finset.sum_range_succ,pow_succ]
    have h := congrArg (fun u : ℕ => u*base^n)
      (Nat.mod_add_div (columns n+digitalCarry base columns n) base)
    change (digitalDigit base columns n+base*digitalCarry base columns (n+1))*base^n =
      (columns n+digitalCarry base columns n)*base^n at h
    simp only [add_mul,mul_assoc] at h
    have hEq : digitalCarry base columns (n+1)*(base^n*base) =
        base*(digitalCarry base columns (n+1)*base^n) := by ring
    rw [hEq]
    omega

end NeuralGeneralization.Agnostic
