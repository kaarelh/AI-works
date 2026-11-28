import NeuralGeneralization.AgnosticCountingWeightedSum
import Mathlib.Data.Int.ModEq

/-! The fixed-depth base adder also evaluates signed affine forms
modulo a power of the radix. Negative weights use complemented wires
and a fixed correction in the bias. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2400000

def countedResidue (modulus : ℕ) (b : ℤ) : ℕ := (b%(modulus:ℤ)).toNat

theorem countedResidue_lt {modulus : ℕ} (hm : 0 < modulus) (b : ℤ) :
    countedResidue modulus b < modulus := by
  have hI : 0 < (modulus:ℤ) := by exact_mod_cast hm
  unfold countedResidue
  exact (Int.toNat_lt (Int.emod_nonneg _ hI.ne')).mpr (Int.emod_lt_of_pos _ hI)

theorem countedResidue_cast {modulus : ℕ} (hm : 0 < modulus) (b : ℤ) :
    (countedResidue modulus b:ℤ) = b%(modulus:ℤ) := by
  unfold countedResidue
  exact Int.toNat_of_nonneg (Int.emod_nonneg _ (by exact_mod_cast hm.ne'))

def modularAffineWeights {I : Type*} (modulus : ℕ) (a : I → ℤ) (offset : ℤ) : I ⊕ Unit → ℕ :=
  Sum.elim (fun i => countedResidue modulus |a i|) (fun _ => countedResidue modulus offset)

def modularAffineSigns {I : Type*} (a : I → ℤ) : I ⊕ Unit → Bool :=
  Sum.elim (fun i => decide (a i < 0)) (fun _ => false)

theorem modularAffineWeightedSum {I : Type*} [Fintype I] {modulus : ℕ}
    (hm : 0 < modulus) (a : I → ℤ) (b : ℤ) (x : I → Bool) :
    let offset := b+∑ i, min 0 (a i)
    (countedWeightSum (modularAffineWeights modulus a offset) (modularAffineSigns a)
      (Sum.elim x (fun _ => true)))%modulus = countedResidue modulus (b+∑ i, if x i then a i else 0) := by
  intro offset
  let S := countedWeightSum (modularAffineWeights modulus a offset) (modularAffineSigns a)
    (Sum.elim x (fun _ => true))
  let L (i : I) : ℤ :=
    if x i ≠ decide (a i < 0) then (countedResidue modulus |a i|:ℤ) else 0
  let R (i : I) : ℤ := (if x i then a i else 0)-min 0 (a i)
  have hEach (i : I) : Int.ModEq (modulus:ℤ) (L i) (R i) := by
    have hResidue : Int.ModEq (modulus:ℤ) (countedResidue modulus |a i|) |a i| := by
      rw [countedResidue_cast hm]
      exact Int.mod_modEq _ _
    by_cases h : a i < 0
    · cases hx : x i
      · simpa [L,R,hx,h,min_eq_right h.le,abs_of_neg h] using hResidue
      · simp [L,R,hx,h,min_eq_right h.le]
    · have ha := le_of_not_gt h
      cases hx : x i
      · simp [L,R,hx,h,min_eq_left ha]
      · simpa [L,R,hx,h,min_eq_left ha,abs_of_nonneg ha] using hResidue
  have hSum (s : Finset I) : Int.ModEq (modulus:ℤ) (∑ i ∈ s,L i) (∑ i ∈ s,R i) := by
    classical
    induction s using Finset.induction_on with
    | empty => simp
    | @insert i s hi ih =>
      simp only [Finset.sum_insert,hi,not_false_eq_true]
      exact (hEach i).add ih
  have hS : (S:ℤ) = (∑ i,L i)+(countedResidue modulus offset:ℤ) := by
    unfold S countedWeightSum
    rw [Fintype.sum_sum_type]
    push_cast
    simp only [modularAffineWeights,modularAffineSigns,Sum.elim_inl,Sum.elim_inr,Bool.true_eq_false,
      ne_eq,not_false_eq_true,if_true,Finset.sum_const,Finset.card_univ,Fintype.card_unit,one_nsmul]
    rfl
  have hR : (∑ i,R i)+offset = b+∑ i, if x i then a i else 0 := by
    unfold R offset
    rw [Finset.sum_sub_distrib]
    ring
  have hc : Int.ModEq (modulus:ℤ) (countedResidue modulus offset) offset := by
    rw [countedResidue_cast hm]
    exact Int.mod_modEq _ _
  have h := (hSum Finset.univ).add hc
  rw [← hS,hR] at h
  apply Int.ofNat_inj.mp
  rw [Int.natCast_mod,countedResidue_cast hm]
  exact h

theorem digitSum_lt_place {base : ℕ} (f : ℕ → ℕ)
    (hf : ∀ j, f j < base) (n : ℕ) :
    (∑ j ∈ Finset.range n, f j*base^j) < base^n := by
  induction n with
  | zero => simp
  | succ n ih =>
    rw [Finset.sum_range_succ,pow_succ]
    have h := Nat.mul_le_mul_right (base^n) (hf n)
    change (f n+1)*base^n ≤ base*base^n at h
    rw [Nat.add_mul,one_mul] at h
    rw [mul_comm (base^n) base]
    omega

theorem digitalDigits_partial_mod {base : ℕ} (hb : 0 < base) (columns : ℕ → ℕ) (n : ℕ) :
    (∑ j ∈ Finset.range n, digitalDigit base columns j*base^j) =
      (∑ j ∈ Finset.range n, columns j*base^j)%base^n := by
  have h := congrArg (fun s : ℕ => s%base^n) (digitalDigits_partial_value base columns n)
  have hLt := digitSum_lt_place (digitalDigit base columns)
    (fun j => Nat.mod_lt (columns j+digitalCarry base columns j) hb) n
  rw [Nat.add_mul_mod_self_right,Nat.mod_eq_of_lt hLt] at h
  exact h

theorem radixDigit_of_partial_digits {base : ℕ} (hb : 0 < base) (f : ℕ → ℕ)
    (hf : ∀ j, f j < base) {J j : ℕ} (hj : j < J) :
    radixDigit base (∑ l ∈ Finset.range J, f l*base^l) j = f j := by
  unfold radixDigit
  induction J with
  | zero => omega
  | succ J ih =>
    rw [Finset.sum_range_succ]
    by_cases he : j = J
    · subst j
      rw [Nat.add_mul_div_right _ _ (by positivity),Nat.div_eq_of_lt (digitSum_lt_place f hf J),
        zero_add,Nat.mod_eq_of_lt (hf J)]
    · have hL : j < J := by omega
      have hEq : f J*base^J = (f J*base^(J-j))*base^j := by
        rw [mul_assoc,← pow_add,Nat.sub_add_cancel hL.le]
      rw [hEq,Nat.add_mul_div_right _ _ (by positivity),Nat.add_mod]
      rw [show (f J*base^(J-j))%base = 0 by
        have hExp : J-j = (J-j-1)+1 := by omega
        rw [hExp,pow_succ,← mul_assoc,Nat.mul_mod_left]]
      rw [add_zero,Nat.mod_mod]
      exact ih hL

theorem countedWeightedSum_radix {I : Type*} [Fintype I] {J base : ℕ}
    (weights : I → ℕ) (negated x : I → Bool) (hBase : Fintype.card I+1 < base)
    (hFit : ∀ i, weights i < base^J) (p : Fin J × Fin base) :
    countedWeightedSum base J weights negated x p = true ↔
      radixDigit base ((countedWeightSum weights negated x)%base^J) p.1.val = p.2.val := by
  have hb : 0 < base := by omega
  let S := weightedColumnSum (sumBlockColumns (J := J) base weights) negated x
  have hValue := weightedColumnSum_place_value (base := base) weights negated x hFit
  change (∑ j ∈ Finset.range J, columnSeq S j*base^j) = countedWeightSum weights negated x at hValue
  have hMod := (digitalDigits_partial_mod hb (columnSeq S) J).trans (congrArg (fun a => a%base^J) hValue)
  rw [← hMod,radixDigit_of_partial_digits hb (digitalDigit base (columnSeq S)) (fun _ => Nat.mod_lt _ hb) p.1.prop]
  exact countingBlockAdder_bounded_inputs (sumBlockColumns base weights) negated x hBase
    (fun j i => (radixDigit_lt hb (weights i) j.val).le) p

end
end NeuralGeneralization.Agnostic
