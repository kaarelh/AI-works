import NeuralGeneralization.AgnosticCountingModular
import NeuralGeneralization.AgnosticCountingPrimitives

/-! Thermometer bits of the retained radix digits give a bounded
linear readout. The extra highest-place bit represents exactly one. -/

namespace NeuralGeneralization.Agnostic
open CountingGate
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2700000
set_option backward.isDefEq.respectTransparency false

abbrev RadixReadoutWire (t base : ℕ) := (Fin t × Fin (base-1)) ⊕ Unit

def radixReadoutPosition {t base : ℕ} (j : RadixReadoutWire t base) : ℕ × ℕ :=
  Sum.elim (fun p => (p.1.val,p.2.val+1)) (fun _ => (t,1)) j

def radixReadoutBit (base : ℕ) {t : ℕ} (v : ℕ) (j : RadixReadoutWire t base) : Bool :=
  decide ((radixReadoutPosition j).2 ≤ radixDigit base v (radixReadoutPosition j).1)

def radixReadoutWeight (base : ℕ) {t : ℕ} (j : RadixReadoutWire t base) : ℕ :=
  base^(radixReadoutPosition j).1

theorem radixReadoutWeight_sum {base : ℕ} (hb : 0 < base) (t : ℕ) :
    (∑ j : RadixReadoutWire t base, radixReadoutWeight base j)+1 = 2*base^t := by
  unfold radixReadoutWeight radixReadoutPosition
  rw [Fintype.sum_sum_type,Fintype.sum_prod_type]
  simp only [Sum.elim_inl,Sum.elim_inr,Finset.sum_const,Finset.card_univ,Fintype.card_fin,
    Fintype.card_unit,nsmul_eq_mul,Nat.cast_id,one_mul]
  have h : ∑ a : Fin t, (base-1)*base^a.val = base^t-1 := by
    rw [Fin.sum_univ_eq_sum_range (fun a : ℕ => (base-1)*base^a),← Finset.mul_sum,mul_comm]
    have hG := geom_sum_mul_add (base-1) t
    rw [show base-1+1 = base by omega] at hG
    omega
  rw [h]
  have hp : 0 < base^t := by positivity
  omega

theorem thermometer_count {base : ℕ} (v : ℕ) (hv : v < base) :
    (∑ u : Fin (base-1), if u.val+1 ≤ v then 1 else (0:ℕ)) = v := by
  rw [Fin.sum_univ_eq_sum_range (fun u : ℕ => if u+1 ≤ v then 1 else (0:ℕ)),← Finset.sum_filter]
  have h : (Finset.range (base-1)).filter (fun u => u+1 ≤ v) = Finset.range v := by
    ext i
    simp only [Finset.mem_filter,Finset.mem_range]
    omega
  rw [h]
  simp

theorem radixReadout_reconstruct {base t v : ℕ} (hb : 1 < base) (hv : v ≤ base^t) :
    ∑ j : RadixReadoutWire t base,
      (if radixReadoutBit base v j then radixReadoutWeight base j else 0) = v := by
  rw [Fintype.sum_sum_type,Fintype.sum_prod_type]
  have h (j : Fin t) :
      (∑ u : Fin (base-1),
        if radixReadoutBit base v (Sum.inl (j,u)) then radixReadoutWeight base (Sum.inl (j,u))
        else 0) = radixDigit base v j.val*base^j.val := by
    rw [← thermometer_count (radixDigit base v j.val) (radixDigit_lt (by omega) _ _)]
    simp only [radixReadoutBit,radixReadoutWeight,radixReadoutPosition,Sum.elim_inl,decide_eq_true_eq,
      Finset.sum_mul,ite_mul,one_mul,zero_mul]
  simp_rw [h,Fin.sum_univ_eq_sum_range (fun a => radixDigit base v a*base^a)]
  rw [radixDigits_sum_mod]
  have hd : v/base^t ≤ 1 := by
    apply Nat.le_of_lt_succ
    rw [Nat.div_lt_iff_lt_mul (by positivity)]
    have hp : 0 < base^t := by positivity
    omega
  have hDigit : radixDigit base v t = v/base^t := by
    exact Nat.mod_eq_of_lt (hd.trans_lt hb)
  have hExtra : (∑ j : Unit, if radixReadoutBit base v (Sum.inr j : RadixReadoutWire t base)
      then radixReadoutWeight base (Sum.inr j : RadixReadoutWire t base) else 0) = base^t*(v/base^t) := by
    simp only [radixReadoutBit,radixReadoutWeight,radixReadoutPosition,Sum.elim_inr,decide_eq_true_eq,
      Fintype.sum_unique,hDigit]
    split_ifs with hp
    · rw [show v/base^t = 1 by omega,mul_one]
    · rw [show v/base^t = 0 by omega,mul_zero]
  rw [hExtra]
  exact Nat.mod_add_div _ _

def radixReadoutGate (s t base : ℕ) (j : RadixReadoutWire t base) :
    CountingGate (Fin (s+t+1) × Fin base) :=
  let p := radixReadoutPosition j
  anyLiterals (Finset.univ.filter (fun a => a.1.val = s+p.1 ∧ p.2 ≤ a.2.val)) (fun _ => false)

theorem radixReadoutPosition_le {base t : ℕ} (j : RadixReadoutWire t base) :
    (radixReadoutPosition j).1 ≤ t := by
  rcases j with ⟨p,u⟩ | ⟨⟩
  · exact p.prop.le
  · exact le_rfl

theorem radixReadoutGate_eval {s t base V : ℕ} (hb : 0 < base)
    (bits : Fin (s+t+1) × Fin base → Bool)
    (hBits : ∀ p, bits p = true ↔ radixDigit base V p.1.val = p.2.val)
    (j : RadixReadoutWire t base) :
    (radixReadoutGate s t base j).eval bits = radixReadoutBit base (V/base^s) j := by
  let p := radixReadoutPosition j
  have hPrec : radixDigit base V (s+p.1) = radixDigit base (V/base^s) p.1 := by
    unfold radixDigit
    rw [Nat.div_div_eq_div_mul,pow_add]
  unfold radixReadoutGate radixReadoutBit
  apply Bool.eq_iff_iff.mpr
  simp only [anyLiterals_eval,Finset.mem_filter,Finset.mem_univ,true_and,
    Bool.not_eq_false,decide_eq_true_eq]
  change (∃ i, (i.1.val = s+p.1 ∧ p.2 ≤ i.2.val) ∧ bits i = true) ↔
    p.2 ≤ radixDigit base (V/base^s) p.1
  constructor
  · rintro ⟨i,⟨hi,hj⟩,hOne⟩
    rw [← hPrec,← hi,hBits i |>.mp hOne]
    exact hj
  · intro h
    have hPos : p.1 ≤ t := radixReadoutPosition_le j
    have hi : s+p.1 < s+t+1 := by omega
    let a : Fin (s+t+1) := ⟨s+p.1,hi⟩
    let b : Fin base := ⟨radixDigit base V (s+p.1),radixDigit_lt hb _ _⟩
    exact ⟨(a,b),⟨rfl,by change p.2 ≤ radixDigit base V (s+p.1); rwa [hPrec]⟩,(hBits (a,b)).mpr rfl⟩

theorem radixReadoutGate_fanIn (s t base : ℕ) (j : RadixReadoutWire t base) :
    (radixReadoutGate s t base j).fanIn ≤ (s+t+1)*base := by
  unfold radixReadoutGate anyLiterals
  rw [literalsGate_fanIn]
  exact (Finset.card_filter_le ..).trans_eq (by simp)

end
end NeuralGeneralization.Agnostic
