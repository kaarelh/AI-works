import NeuralGeneralization.AgnosticRadixReadout

/-! A block of power-of-two radix digits can be read as a binary word.
The selected final width is exactly the number of retained bits. -/

namespace NeuralGeneralization.Agnostic
open CountingGate
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3000000
set_option backward.isDefEq.respectTransparency false

abbrev BinaryReadoutWire (t : ℕ) := Fin t ⊕ Unit

def binaryReadoutPosition {t : ℕ} (j : BinaryReadoutWire t) : ℕ :=
  Sum.elim Fin.val (fun _ => t) j

theorem binaryReadoutPosition_le {t : ℕ} (j : BinaryReadoutWire t) :
    binaryReadoutPosition j ≤ t := by
  rcases j with j | ⟨⟩
  · exact j.prop.le
  · exact le_rfl

def binaryReadoutBit {t : ℕ} (v : ℕ) (j : BinaryReadoutWire t) : Bool :=
  decide (radixDigit 2 v (binaryReadoutPosition j) = 1)

def binaryReadoutWeight {t : ℕ} (j : BinaryReadoutWire t) : ℕ := 2^binaryReadoutPosition j

theorem binaryReadoutWeight_sum (t : ℕ) :
    (∑ j : BinaryReadoutWire t, binaryReadoutWeight j)+1 = 2*2^t := by
  unfold binaryReadoutWeight binaryReadoutPosition
  rw [Fintype.sum_sum_type]
  simp only [Sum.elim_inl,Sum.elim_inr,Fintype.sum_unique]
  rw [Fin.sum_univ_eq_sum_range (fun j : ℕ => 2^j)]
  have h : (∑ j ∈ Finset.range t, (2:ℕ)^j)+1 = 2^t := by
    simpa only [show (1:ℕ)+1 = 2 from rfl,mul_one] using geom_sum_mul_add (1:ℕ) t
  omega

theorem binaryReadout_reconstruct {t v : ℕ} (hv : v ≤ 2^t) :
    ∑ j : BinaryReadoutWire t, (if binaryReadoutBit v j then binaryReadoutWeight j else 0) = v := by
  have hD (j : BinaryReadoutWire t) :
      (if binaryReadoutBit v j then binaryReadoutWeight j else 0) =
        radixDigit 2 v (binaryReadoutPosition j)*2^binaryReadoutPosition j := by
    unfold binaryReadoutBit binaryReadoutWeight
    simp only [decide_eq_true_eq]
    have h := radixDigit_lt (by decide : 0 < 2) v (binaryReadoutPosition j)
    by_cases hj : radixDigit 2 v (binaryReadoutPosition j) = 1
    · simp [hj]
    · have h0 : radixDigit 2 v (binaryReadoutPosition j) = 0 := by omega
      simp [h0]
  simp only [hD,binaryReadoutPosition,Fintype.sum_sum_type,Sum.elim_inl,Sum.elim_inr,Fintype.sum_unique]
  rw [Fin.sum_univ_eq_sum_range (fun j : ℕ => radixDigit 2 v j*2^j),← Finset.sum_range_succ,
    radixDigits_sum_mod]
  exact Nat.mod_eq_of_lt (hv.trans_lt (Nat.pow_lt_pow_right (by decide) (Nat.lt_succ_self t)))

theorem radixDigit_binary_low (n u j : ℕ) (hj : j < u) :
    radixDigit 2 (n%(2^u)) j = radixDigit 2 n j := by
  have hb : (2:ℕ)^u = 2^j*2^(u-j) := by rw [← pow_add,Nat.add_sub_of_le hj.le]
  have hp : 0 < (2:ℕ)^j := by positivity
  unfold radixDigit
  rw [hb,Nat.mod_mul,Nat.add_mul_div_left _ _ hp,Nat.div_eq_of_lt (Nat.mod_lt _ hp),zero_add,
    Nat.mod_mod_of_dvd]
  have he : u-j = (u-j-1)+1 := by omega
  rw [he,pow_succ]
  exact ⟨2^(u-j-1),Nat.mul_comm _ _⟩

theorem radixDigit_binary_block (V s u j : ℕ) (hu : 0 < u) :
    radixDigit 2 (radixDigit (2^u) V (s+j/u)) (j%u) = radixDigit 2 (V/(2^u)^s) j := by
  have hShift : radixDigit (2^u) V (s+j/u) = radixDigit (2^u) (V/(2^u)^s) (j/u) := by
    unfold radixDigit
    rw [Nat.div_div_eq_div_mul,pow_add]
  rw [hShift]
  let w := V/(2^u)^s
  change radixDigit 2 (radixDigit (2^u) w (j/u)) (j%u) = _
  have hInner : radixDigit (2^u) w (j/u) = (w/(2^u)^(j/u))%(2^u) := rfl
  rw [hInner,radixDigit_binary_low _ _ _ (Nat.mod_lt _ hu)]
  change (w/(2^u)^(j/u)/2^(j%u))%2 = (w/2^j)%2
  rw [Nat.div_div_eq_div_mul,← pow_mul 2 u (j/u),← pow_add,Nat.div_add_mod]

def binaryReadoutGate (s t u : ℕ) (j : BinaryReadoutWire t) :
    CountingGate (Fin (s+t+1) × Fin (2^u)) :=
  let b := binaryReadoutPosition j
  anyLiterals (Finset.univ.filter (fun p => p.1.val = s+b/u ∧ radixDigit 2 p.2.val (b%u) = 1))
    (fun _ => false)

theorem binaryReadoutGate_eval {s t u V : ℕ} (hu : 0 < u)
    (bits : Fin (s+t+1) × Fin (2^u) → Bool)
    (hBits : ∀ p, bits p = true ↔ radixDigit (2^u) V p.1.val = p.2.val)
    (j : BinaryReadoutWire t) :
    (binaryReadoutGate s t u j).eval bits = binaryReadoutBit (V/(2^u)^s) j := by
  let b := binaryReadoutPosition j
  have he := radixDigit_binary_block V s u b hu
  have hB : 0 < (2:ℕ)^u := by positivity
  unfold binaryReadoutGate binaryReadoutBit
  apply Bool.eq_iff_iff.mpr
  simp only [anyLiterals_eval,Finset.mem_filter,Finset.mem_univ,true_and,Bool.not_eq_false,
    decide_eq_true_eq]
  change (∃ i, (i.1.val = s+b/u ∧ radixDigit 2 i.2.val (b%u) = 1) ∧ bits i = true) ↔
    radixDigit 2 (V/(2^u)^s) b = 1
  rw [← he]
  constructor
  · rintro ⟨i,⟨hi,hj⟩,hTrue⟩
    rw [← hi,(hBits i).mp hTrue]
    exact hj
  · intro h
    have hPos : b/u ≤ t := (Nat.div_le_self _ _).trans (binaryReadoutPosition_le j)
    let i : Fin (s+t+1) := ⟨s+b/u,by omega⟩
    let v : Fin (2^u) := ⟨radixDigit (2^u) V (s+b/u),radixDigit_lt hB _ _⟩
    exact ⟨(i,v),⟨rfl,h⟩,(hBits (i,v)).mpr rfl⟩

theorem binaryReadoutGate_fanIn (s t u : ℕ) (j : BinaryReadoutWire t) :
    (binaryReadoutGate s t u j).fanIn ≤ (s+t+1)*2^u := by
  unfold binaryReadoutGate anyLiterals
  rw [literalsGate_fanIn]
  exact (Finset.card_filter_le ..).trans_eq (by simp)

end
end NeuralGeneralization.Agnostic
