import NeuralGeneralization.AgnosticCountingAdder
import Mathlib.Data.Nat.Log
import Mathlib.Tactic

/-! A constant-depth counted sum of fixed natural weights selected by
Boolean literals. Its word is exact whenever the total fits. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2700000
set_option backward.isDefEq.respectTransparency false

def radixDigit (base n j : ℕ) : ℕ := (n/base^j)%base

theorem radixDigit_lt {base : ℕ} (h : 0 < base) (n j : ℕ) : radixDigit base n j < base :=
  Nat.mod_lt _ h

theorem radixDigits_sum_mod (base n len : ℕ) :
    ∑ j ∈ Finset.range len, radixDigit base n j*base^j = n%base^len := by
  induction len with
  | zero => simp [Nat.mod_one]
  | succ len ih =>
    rw [Finset.sum_range_succ,ih,pow_succ,Nat.mod_mul]
    unfold radixDigit
    ac_rfl

def countedWeightSum {I : Type*} [Fintype I] (weights : I → ℕ) (negated x : I → Bool) : ℕ :=
  ∑ i, if x i ≠ negated i then weights i else 0

def sumBlockColumns {I : Type*} {J : ℕ} (base : ℕ) (weights : I → ℕ) (j : Fin J) (i : I) : ℕ :=
  radixDigit base (weights i) j.val

def countedWeightedSum {I : Type*} [Fintype I] (base J : ℕ) (weights : I → ℕ) (negated x : I → Bool) :
    Fin J × Fin base → Bool :=
  countingBlockAdder (cap := Fintype.card I*base) (sumBlockColumns base weights) negated x

theorem weightedColumnSum_place_value {I : Type*} [Fintype I] {J base : ℕ}
    (weights : I → ℕ) (negated x : I → Bool) (hFit : ∀ i, weights i < base^J) :
    let S := weightedColumnSum (sumBlockColumns (J := J) base weights) negated x
    ∑ j ∈ Finset.range J, columnSeq S j*base^j = countedWeightSum weights negated x := by
  intro S
  have h₁ : (∑ j ∈ Finset.range J, columnSeq S j*base^j) = ∑ j : Fin J, S j*base^j.val := by
    have h := Fin.sum_univ_eq_sum_range (n := J) (fun j : ℕ => columnSeq S j*base^j)
    simpa only [columnSeq_apply] using h.symm
  rw [h₁]
  unfold countedWeightSum
  simp only [S,weightedColumnSum,sumBlockColumns,Finset.sum_mul]
  rw [Finset.sum_comm]
  apply Finset.sum_congr rfl
  intro i _
  by_cases hi : x i ≠ negated i
  · simp only [if_pos hi]
    rw [Fin.sum_univ_eq_sum_range (fun j : ℕ => radixDigit base (weights i) j*base^j),
      radixDigits_sum_mod,Nat.mod_eq_of_lt (hFit i)]
  · simp only [if_neg hi,zero_mul,Finset.sum_const_zero]

theorem correctedDigits_fit_word {base : ℕ} (columns : ℕ → ℕ)
    (J : ℕ) (hFit : (∑ j ∈ Finset.range J, columns j*base^j) < base^J) :
    (∑ j ∈ Finset.range J, digitalDigit base columns j*base^j) =
      ∑ j ∈ Finset.range J, columns j*base^j := by
  have h := digitalDigits_partial_value base columns J
  have hCarry : digitalCarry base columns J = 0 := by
    by_contra hn
    have hp : base^J ≤ digitalCarry base columns J*base^J := by
      simpa only [one_mul] using Nat.mul_le_mul_right (base^J) (show 1 ≤ digitalCarry base columns J by omega)
    omega
  simpa only [hCarry,zero_mul,add_zero] using h

theorem countedWeightedSum_represents {I : Type*} [Fintype I] {J base : ℕ}
    (weights : I → ℕ) (negated x : I → Bool) (hBase : Fintype.card I+1 < base)
    (hFit : ∀ i, weights i < base^J)
    (hSum : countedWeightSum weights negated x < base^J) :
    ∑ j : Fin J, ∑ u : Fin base,
      (if countedWeightedSum base J weights negated x (j,u) then u.val*base^j.val else 0) =
        countedWeightSum weights negated x := by
  let S := weightedColumnSum (sumBlockColumns (J := J) base weights) negated x
  let z (j : Fin J) := digitalDigit base (columnSeq S) j.val
  have hBase0 : 0 < base := by omega
  have hD (j : Fin J) : z j < base := Nat.mod_lt _ hBase0
  have hCorrect (j : Fin J) (u : Fin base) : countedWeightedSum base J weights negated x (j,u) = true ↔
      z j = u.val :=
    countingBlockAdder_bounded_inputs (sumBlockColumns base weights) negated x hBase
      (fun j i => (radixDigit_lt hBase0 (weights i) j.val).le) (j,u)
  have hWord : (∑ j : Fin J, ∑ u : Fin base,
      (if countedWeightedSum base J weights negated x (j,u) then u.val*base^j.val else 0)) =
        ∑ j : Fin J, z j*base^j.val := by
    apply Finset.sum_congr rfl
    intro j _
    let v : Fin base := ⟨z j,hD j⟩
    have hSame (u : Fin base) : z j = u.val ↔ u = v := by rw [Fin.ext_iff]; exact eq_comm
    simp only [hCorrect,hSame,Finset.sum_ite_eq',Finset.mem_univ,if_true,v]
  have hValue := weightedColumnSum_place_value (base := base) weights negated x hFit
  change (∑ j ∈ Finset.range J, columnSeq S j*base^j) = countedWeightSum weights negated x at hValue
  have hWordVal := correctedDigits_fit_word (columnSeq S) J (hValue ▸ hSum)
  rw [hWord]
  change (∑ j : Fin J, digitalDigit base (columnSeq S) j.val*base^j.val) = _
  rw [Fin.sum_univ_eq_sum_range (fun j : ℕ => digitalDigit base (columnSeq S) j*base^j)]
  exact hWordVal.trans hValue

end
end NeuralGeneralization.Agnostic
