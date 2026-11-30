import NeuralGeneralization.AgnosticBinaryBooleanCompiler

/-! Binary decoding with total absolute readout coefficient and bias
budget one. The high saturation bit is copied into each low bit. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous CountingGate
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3700000

def unitBinaryWeight {t : ℕ} (j : Fin t) : ℝ := (2:ℝ)^j.val/(2:ℝ)^t

def unitBinaryBits {t : ℕ} (bits : BinaryReadoutWire t → Bool) (j : Fin t) : Bool :=
  bits (Sum.inl j) || bits (Sum.inr ())

def unitBinaryReadout {t : ℕ} (bits : Fin t → Bool) : ℝ :=
  -((2:ℝ)^t)⁻¹+∑ j, unitBinaryWeight j*labelReal (bits j)

theorem unitBinaryWeight_sum (t : ℕ) :
    (∑ j : Fin t, unitBinaryWeight j)+((2:ℝ)^t)⁻¹ = 1 := by
  have h : (∑ j : Fin t, (2:ℝ)^j.val)+1 = (2:ℝ)^t := by
    have hN : (∑ j : Fin t, (2:ℕ)^j.val)+1 = (2:ℕ)^t := by
      have h := binaryReadoutWeight_sum t
      simp only [binaryReadoutWeight,binaryReadoutPosition,Fintype.sum_sum_type,Sum.elim_inl,Sum.elim_inr,
        Fintype.sum_unique] at h
      omega
    exact_mod_cast hN
  unfold unitBinaryWeight
  rw [← Finset.sum_div,← one_div,← add_div,h]
  exact div_self (by positivity)

theorem unitBinaryReadout_range {t : ℕ} (x : Fin t → ℝ) (hx : ∀ j, |x j| ≤ 1) :
    |-((2:ℝ)^t)⁻¹+∑ j, unitBinaryWeight j*x j| ≤ 1 := by
  calc
    _ ≤ |(-((2:ℝ)^t)⁻¹)|+|∑ j, unitBinaryWeight j*x j| := abs_add_le _ _
    _ ≤ ((2:ℝ)^t)⁻¹+∑ j, unitBinaryWeight j := by
      rw [abs_neg,abs_of_nonneg (by positivity : 0 ≤ ((2:ℝ)^t)⁻¹)]
      apply add_le_add_right
      apply (Finset.abs_sum_le_sum_abs _ _).trans
      exact Finset.sum_le_sum fun j _ => by
        rw [abs_mul,abs_of_nonneg (by unfold unitBinaryWeight; positivity)]
        exact mul_le_of_le_one_right (by unfold unitBinaryWeight; positivity) (hx j)
    _ = _ := by rw [add_comm,unitBinaryWeight_sum]

theorem unit_binary_readout_value {t k : ℕ} (hk : k ≤ 2^t) :
    |unitBinaryReadout (unitBinaryBits (binaryReadoutBit (t := t) k))-
      binaryBooleanReadout (t := t) (binaryReadoutBit k)| ≤ 2/(2:ℝ)^t := by
  rw [binaryBooleanReadout_value hk]
  by_cases h : k = 2^t
  · subst k
    have he (j : Fin t) : unitBinaryBits (binaryReadoutBit (2^t)) j = true := by
      unfold unitBinaryBits
      rw [binaryReadoutBit_full,binaryReadoutBit_full]
      rfl
    have h1 := unitBinaryWeight_sum t
    unfold unitBinaryReadout
    simp_rw [he, labelReal_true, mul_one]
    have hEq : -((2:ℝ)^t)⁻¹+(∑ j : Fin t, unitBinaryWeight j)-
        (2*((2^t:ℕ):ℝ)/(2:ℝ)^t-1) = -(2/(2:ℝ)^t) := by
      push_cast
      rw [mul_div_assoc,div_self (by positivity),mul_one,show 2-(1:ℝ)=1 by norm_num]
      linarith only [h1,show (2:ℝ)/(2:ℝ)^t=2*((2:ℝ)^t)⁻¹ by ring]
    rw [hEq,abs_neg,abs_of_nonneg (by positivity)]
  · have hsmall : k < 2^t := lt_of_le_of_ne hk h
    have hClear : binaryReadoutBit k (Sum.inr () : BinaryReadoutWire t) = false := by
      unfold binaryReadoutBit binaryReadoutPosition radixDigit
      rw [Sum.elim_inr,Nat.div_eq_of_lt hsmall]
      decide
    have hRec := binaryReadout_reconstruct hk
    rw [Fintype.sum_sum_type] at hRec
    simp only [hClear,Bool.false_eq_true,if_false,Fintype.sum_unique,add_zero] at hRec
    have hRecR : (∑ j : Fin t, if binaryReadoutBit k (Sum.inl j) then (2:ℝ)^j.val else 0) = (k:ℝ) := by
      have hN : (∑ j : Fin t, if binaryReadoutBit k (Sum.inl j) then (2:ℕ)^j.val else 0) = k := hRec
      exact_mod_cast hN
    have hL (j : Fin t) : unitBinaryWeight j*labelReal (unitBinaryBits (binaryReadoutBit k) j) =
        2*((if binaryReadoutBit k (Sum.inl j) then (2:ℝ)^j.val else 0)/(2:ℝ)^t)-unitBinaryWeight j := by
      unfold unitBinaryBits
      rw [hClear,Bool.or_false]
      cases hb : binaryReadoutBit k (Sum.inl j) <;> simp [unitBinaryWeight,labelReal]; ring
    unfold unitBinaryReadout
    simp_rw [hL]
    rw [Finset.sum_sub_distrib,← Finset.mul_sum,← Finset.sum_div,hRecR]
    have hV := unitBinaryWeight_sum t
    have hEq : -((2:ℝ)^t)⁻¹+(2*((k:ℝ)/(2:ℝ)^t)-∑ j : Fin t,unitBinaryWeight j)-
        (2*(k:ℝ)/(2:ℝ)^t-1) = 0 := by
      rw [mul_div_assoc]
      linarith only [hV]
    rw [hEq,abs_zero]
    positivity

def unitBinaryGate (t : ℕ) (j : Fin t) : CountingGate (BinaryReadoutWire t) :=
  anyLiterals {Sum.inl j,Sum.inr ()} (fun _ => false)

theorem unitBinaryGate_eval {t : ℕ} (j : Fin t) (x : BinaryReadoutWire t → Bool) :
    (unitBinaryGate t j).eval x = unitBinaryBits x j := by
  apply Bool.eq_iff_iff.mpr
  simp only [unitBinaryGate,unitBinaryBits,anyLiterals_eval,Finset.mem_insert,Finset.mem_singleton,
    Bool.not_eq_false,Bool.or_eq_true]
  constructor
  · rintro ⟨i,(rfl | rfl),h⟩
    · exact Or.inl h
    · exact Or.inr h
  · rintro (h | h)
    · exact ⟨Sum.inl j,Or.inl rfl,h⟩
    · exact ⟨Sum.inr (),Or.inr rfl,h⟩

theorem unitBinaryGate_fanIn {t : ℕ} (j : Fin t) : (unitBinaryGate t j).fanIn = 2 := by
  unfold unitBinaryGate anyLiterals
  rw [literalsGate_fanIn,Finset.card_insert_of_notMem (by simp),Finset.card_singleton]

theorem unit_binary_decoding_near_clipped {t : ℕ} (bits : BinaryReadoutWire t → Bool)
    {y : ℝ} (hy : y ≤ 1) :
    |unitBinaryReadout (unitBinaryBits bits)-y| ≤ |binaryBooleanReadout bits-y|+2/(2:ℝ)^t := by
  have hW := unitBinaryWeight_sum t
  have hP : 0 < (2:ℝ)^t := by positivity
  cases hbit : bits (Sum.inr ()) with
  | false =>
    have h' (j : Fin t) : unitBinaryWeight j*labelReal (unitBinaryBits bits j) =
        2*((if bits (Sum.inl j) then (2:ℝ)^j.val else 0)/(2:ℝ)^t)-unitBinaryWeight j := by
      unfold unitBinaryBits
      rw [hbit,Bool.or_false]
      cases bits (Sum.inl j) <;> simp [unitBinaryWeight,labelReal]; ring
    have hEq : unitBinaryReadout (unitBinaryBits bits) = binaryBooleanReadout bits := by
      unfold unitBinaryReadout binaryBooleanReadout
      simp_rw [h',Finset.sum_sub_distrib,← Finset.mul_sum,← Finset.sum_div,Fintype.sum_sum_type]
      simp only [hbit,Bool.false_eq_true,if_false,Fintype.sum_unique,add_zero,binaryReadoutWeight,
        binaryReadoutPosition,Sum.elim_inl,Nat.cast_pow,Nat.cast_ofNat]
      have h := hW
      rw [mul_div_assoc]
      linarith only [h]
    rw [hEq]
    exact le_add_of_nonneg_right (by positivity)
  | true =>
    have hE : unitBinaryReadout (unitBinaryBits bits) = 1-2/(2:ℝ)^t := by
      unfold unitBinaryReadout unitBinaryBits
      simp only [hbit,Bool.or_true,labelReal_true,mul_one]
      have h : 2/(2:ℝ)^t = 2*((2:ℝ)^t)⁻¹ := by ring
      rw [h]
      linarith only [hW]
    have hC : 1 ≤ binaryBooleanReadout bits := by
      have hS : (2:ℝ)^t ≤ ∑ j : BinaryReadoutWire t, if bits j then (binaryReadoutWeight j:ℝ) else 0 := by
        have h := Finset.single_le_sum (s := Finset.univ)
          (f := fun j : BinaryReadoutWire t => if bits j then (binaryReadoutWeight j:ℝ) else 0)
          (fun _ _ => by split_ifs <;> positivity) (Finset.mem_univ (Sum.inr ()))
        simpa only [hbit,if_true,binaryReadoutWeight,binaryReadoutPosition,Sum.elim_inr,Nat.cast_pow,
          Nat.cast_ofNat] using h
      unfold binaryBooleanReadout
      have h := (le_div_iff₀ hP).2 (mul_le_mul_of_nonneg_left hS (by norm_num : 0 ≤ (2:ℝ)))
      linarith only [h]
    rw [hE]
    have h := abs_sub_le (1-2/(2:ℝ)^t) 1 y
    rw [show 1-2/(2:ℝ)^t-1 = -(2/(2:ℝ)^t) by ring,abs_neg,abs_of_nonneg (show 0 ≤ 2/(2:ℝ)^t by positivity),
      abs_of_nonneg (sub_nonneg.mpr hy)] at h
    have hB := abs_of_nonneg (sub_nonneg.mpr (hy.trans hC))
    rw [hB]
    linarith only [h,hC]

def unitBinaryFinalLayer (t : ℕ) : CountingLayers (Fintype.card (BinaryReadoutWire t)) t 1 :=
  CountingLayers.prepend
    (fun j => (unitBinaryGate t j).extendInputs (Fintype.equivFin (BinaryReadoutWire t)).toEmbedding)
    (.done t)

theorem unitBinaryFinalLayer_run (t : ℕ) (x : Fin (Fintype.card (BinaryReadoutWire t)) → Bool) :
    (unitBinaryFinalLayer t).run x = unitBinaryBits (x ∘ Fintype.equivFin (BinaryReadoutWire t)) := by
  funext j
  change ((unitBinaryGate t j).extendInputs _).eval x = _
  rw [extendInputs_eval,unitBinaryGate_eval]
  rfl

theorem unitBinaryFinalLayer_resources (t : ℕ) :
    (unitBinaryFinalLayer t).maxWidth = Fintype.card (BinaryReadoutWire t) ∧
    (unitBinaryFinalLayer t).maxFanIn ≤ 2 := by
  constructor
  · change max (Fintype.card (BinaryReadoutWire t)) t = Fintype.card (BinaryReadoutWire t)
    apply max_eq_left
    simp [Fintype.card_sum]
  · unfold unitBinaryFinalLayer
    change max (Finset.univ.sup fun j : Fin t => ((unitBinaryGate t j).extendInputs _).fanIn) 0 ≤ 2
    refine max_le (Finset.sup_le fun j _ => ?_) (by decide)
    rw [extendInputs_fanIn,unitBinaryGate_fanIn]

end
end NeuralGeneralization.Agnostic
