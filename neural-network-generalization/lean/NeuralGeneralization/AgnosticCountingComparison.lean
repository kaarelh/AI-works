import NeuralGeneralization.AgnosticCountingWeightedSum

/-! Comparing an integer affine form to zero reduces to one counted sum
and a top-digit test. All large integer constants are stored in the
columns' radix digits and never appear as single gate weights. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2600000
set_option backward.isDefEq.respectTransparency false

private theorem radix_value_lt {base : ℕ} (digits : ℕ → ℕ) (hd : ∀ j, digits j < base) (n : ℕ) :
    ∑ j ∈ Finset.range n, digits j*base^j < base^n := by
  induction n with
  | zero => simp
  | succ n ih =>
    rw [Finset.sum_range_succ,pow_succ]
    calc
      _ < base^n+digits n*base^n := Nat.add_lt_add_right ih _
      _ = (digits n+1)*base^n := by ring
      _ ≤ base^n*base := by rw [mul_comm (base^n)]; exact Nat.mul_le_mul_right _ (hd n)

theorem countedWeightedSum_top_bit {I : Type*} [Fintype I] {J base : ℕ}
    (weights : I → ℕ) (negated x : I → Bool) (hBase : Fintype.card I+1 < base)
    (hFit : ∀ i, weights i < base^(J+1))
    (hSum : countedWeightSum weights negated x < 2*base^J) :
    countedWeightedSum base (J+1) weights negated x (Fin.last J,⟨1,by omega⟩) = true ↔
      base^J ≤ countedWeightSum weights negated x := by
  let S := weightedColumnSum (sumBlockColumns (J := J+1) base weights) negated x
  let D := digitalDigit base (columnSeq S)
  have hB0 : 0 < base := by omega
  have hB2 : 2 ≤ base := by omega
  have hPow : 0 < base^J := pow_pos hB0 _
  have hSumFit : countedWeightSum weights negated x < base^(J+1) := by
    rw [pow_succ,mul_comm]
    exact hSum.trans_le (Nat.mul_le_mul_right _ hB2)
  have hValue : (∑ j ∈ Finset.range (J+1), columnSeq S j*base^j) = countedWeightSum weights negated x :=
    weightedColumnSum_place_value (base := base) weights negated x hFit
  have hWord := correctedDigits_fit_word (columnSeq S) (J+1) (hValue ▸ hSumFit)
  rw [hValue,Finset.sum_range_succ] at hWord
  have hSmall := radix_value_lt D (fun j => Nat.mod_lt _ hB0) J
  have hDigit : countedWeightedSum base (J+1) weights negated x (Fin.last J,⟨1,by omega⟩) = true ↔
      D J = 1 :=
    countingBlockAdder_bounded_inputs (sumBlockColumns base weights) negated x hBase
      (fun j i => (radixDigit_lt hB0 (weights i) j.val).le) _
  rw [hDigit]
  change (∑ j ∈ Finset.range J, D j*base^j)+D J*base^J = _ at hWord
  constructor
  · intro h
    rw [h,one_mul] at hWord
    omega
  · intro h
    have h0 : D J ≠ 0 := by
      intro he
      rw [he,zero_mul,add_zero] at hWord
      omega
    have h2 : D J < 2 := by
      by_contra! he
      have hh := Nat.mul_le_mul_right (base^J) he
      omega
    omega

def countedNaturalComparison {I : Type*} [Fintype I] (base J threshold : ℕ) (weights : I → ℕ)
    (negated x : I → Bool) : Bool :=
  if hBase : 1 < base then
    countedWeightedSum base (J+1)
      (Sum.elim weights (fun _ : Unit => base^J-threshold))
      (Sum.elim negated (fun _ => false)) (Sum.elim x (fun _ => true)) (Fin.last J,⟨1,hBase⟩) &&
        decide (threshold ≤ base^J)
  else false

theorem countedNaturalComparison_correct {I : Type*} [Fintype I] {J base : ℕ} (threshold : ℕ)
    (weights : I → ℕ) (negated x : I → Bool) (hBase : Fintype.card I+2 < base)
    (hFit : ∀ i, weights i < base^J)
    (hSum : countedWeightSum weights negated x < base^J) :
    countedNaturalComparison base J threshold weights negated x = true ↔
      threshold ≤ countedWeightSum weights negated x := by
  have hB : 1 < base := by omega
  unfold countedNaturalComparison
  rw [dif_pos hB]
  by_cases ht : threshold ≤ base^J
  · simp only [ht,decide_true,Bool.and_true]
    let a := Sum.elim weights (fun _ : Unit => base^J-threshold)
    let b := Sum.elim negated (fun _ : Unit => false)
    let z := Sum.elim x (fun _ : Unit => true)
    have he : countedWeightSum a b z = countedWeightSum weights negated x+(base^J-threshold) := by
      unfold countedWeightSum a b z
      rw [Fintype.sum_sum_type]
      simp
    have hSum' : countedWeightSum a b z < 2*base^J := by rw [he]; omega
    have hFit' (i : I ⊕ Unit) : a i < base^(J+1) := by
      rw [pow_succ]
      have hh : base^J < base^J*base := by
        exact (Nat.mul_lt_mul_of_pos_left hB (pow_pos (by omega) _)).trans_le' (by simp)
      cases i with
      | inl i => exact (hFit i).trans hh
      | inr u => exact (Nat.sub_le _ _).trans_lt hh
    have hBase' : Fintype.card (I ⊕ Unit)+1 < base := by
      simp only [Fintype.card_sum,Fintype.card_unit]
      omega
    have h := countedWeightedSum_top_bit (J := J) a b z hBase' hFit' hSum'
    rw [h,he]
    omega
  · simp [ht,show ¬threshold ≤ countedWeightSum weights negated x by omega]

def countedSignedComparison {I : Type*} [Fintype I] (base J : ℕ) (bias : ℤ) (weights : I → ℤ)
    (x : I → Bool) : Bool :=
  let offset := ∑ i, if weights i < 0 then (weights i).natAbs else 0
  countedNaturalComparison base J ((1-bias+(offset:ℤ)).toNat)
    (fun i => (weights i).natAbs) (fun i => decide (weights i < 0)) x

theorem countedSignedComparison_correct {I : Type*} [Fintype I] {J base : ℕ}
    (bias : ℤ) (weights : I → ℤ) (x : I → Bool) (hBase : Fintype.card I+2 < base)
    (hWeights : (∑ i, (weights i).natAbs) < base^J) :
    countedSignedComparison base J bias weights x = true ↔
      0 < bias+(∑ i, if x i then weights i else 0) := by
  let a (i : I) := (weights i).natAbs
  let n (i : I) := decide (weights i < 0)
  let C := ∑ i, if weights i < 0 then a i else 0
  let P := countedWeightSum a n x
  have hP : P ≤ ∑ i, (weights i).natAbs :=
    Finset.sum_le_sum (fun i _ => by split_ifs <;> simp [a])
  have hFit (i : I) : a i < base^J :=
    (Finset.single_le_sum (f := a) (fun _ _ => Nat.zero_le _) (Finset.mem_univ i)).trans_lt hWeights
  have he : (P:ℤ)-(C:ℤ) = ∑ i, if x i then weights i else 0 := by
    unfold P C countedWeightSum
    push_cast
    rw [← Finset.sum_sub_distrib]
    apply Finset.sum_congr rfl
    intro i _
    by_cases h : weights i < 0
    · have hh : (↑(a i):ℤ) = -weights i := by
        exact Int.ofNat_natAbs_of_nonpos h.le
      cases x i <;> simp [n,h,hh]
    · have hh : (↑(a i):ℤ) = weights i := Int.natAbs_of_nonneg (le_of_not_gt h)
      cases x i <;> simp [n,h,hh]
  change countedNaturalComparison base J ((1-bias+(C:ℤ)).toNat) a n x = true ↔ _
  rw [countedNaturalComparison_correct _ _ _ _ hBase hFit (hP.trans_lt hWeights)]
  change (1-bias+(C:ℤ)).toNat ≤ P ↔ _
  omega

end
end NeuralGeneralization.Agnostic
