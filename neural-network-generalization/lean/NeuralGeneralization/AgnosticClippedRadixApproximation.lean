import NeuralGeneralization.AgnosticRadixReadout
import NeuralGeneralization.AgnosticFixedDivisorReadout
import NeuralGeneralization.GeneralMarginComparison

/-! A modular affine accumulator, fixed integer reciprocal, and two
clipping flags suffice to approximate a clipped rational readout. -/

namespace NeuralGeneralization.Agnostic
open GeneralMargin
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2500000

def clippedRadixBits (s t base Q : ℕ) (A : ℤ) (j : RadixReadoutWire t base) : Bool :=
  if (Q:ℤ) < A then Sum.elim (fun _ => false) (fun _ => true) j
  else if A < -(Q:ℤ) then false
  else
    let K := base^t*(base^s/(2*Q))
    radixReadoutBit base
      (countedResidue (base^(s+t+1)) ((K:ℤ)*(A+(Q:ℤ)))/base^s) j

def radixBooleanReadout {t : ℕ} (base : ℕ) (bits : RadixReadoutWire t base → Bool) : ℝ :=
  2*(∑ j, if bits j then (radixReadoutWeight base j:ℝ) else 0)/(base:ℝ)^t-1

theorem clippedRadixBits_approximation {s t base Q : ℕ} (hb : 1 < base) (hQ : 0 < Q)
    (hD : base^t*(2*Q) ≤ base^s) (A : ℤ) :
    |radixBooleanReadout base (clippedRadixBits s t base Q A)-clip 1 ((A:ℝ)/(Q:ℝ))|
      ≤ 4/(base:ℝ)^t := by
  let D := base^t
  let P := base^s
  let K := D*(P/(2*Q))
  have hBase : 0 < base := by omega
  have hQR : 0 < (Q:ℝ) := Nat.cast_pos.mpr hQ
  have hDR : 0 < (base:ℝ)^t := by positivity
  have hD₀ : 0 < D := by unfold D; positivity
  by_cases hHigh : (Q:ℤ) < A
  · have hDiv : 1 ≤ (A:ℝ)/(Q:ℝ) := by
      apply (le_div_iff₀ hQR).mpr
      have h : (Q:ℝ) ≤ (A:ℝ) := by exact_mod_cast hHigh.le
      simpa only [one_mul] using h
    rw [clip_of_ge zero_le_one hDiv]
    simp only [radixBooleanReadout,clippedRadixBits,hHigh,if_true,Fintype.sum_sum_type,
      Sum.elim_inl,Sum.elim_inr,Bool.false_eq_true,if_false,Finset.sum_const_zero,Fintype.sum_unique,
      radixReadoutWeight,radixReadoutPosition,zero_add,Nat.cast_pow]
    have hEq : 2*(base:ℝ)^t/((base:ℝ)^t) = 2 := by field_simp
    rw [hEq]
    norm_num
    positivity
  by_cases hLow : A < -(Q:ℤ)
  · have hDiv : (A:ℝ)/(Q:ℝ) ≤ -1 := by
      apply (div_le_iff₀ hQR).mpr
      have h : (A:ℝ) ≤ -(Q:ℝ) := by exact_mod_cast hLow.le
      simpa only [neg_one_mul] using h
    rw [clip_of_le zero_le_one hDiv]
    simp only [radixBooleanReadout,clippedRadixBits,if_neg hHigh,if_pos hLow,Bool.false_eq_true,
      if_false,Finset.sum_const_zero,mul_zero,zero_div,zero_sub,sub_self,abs_zero]
    positivity
  let N := (A+(Q:ℤ)).toNat
  have hN₀ : 0 ≤ A+(Q:ℤ) := by omega
  have hNC : (N:ℤ) = A+(Q:ℤ) := Int.toNat_of_nonneg hN₀
  have hN : N ≤ 2*Q := by omega
  have hMod : K*N < base^(s+t+1) := by
    have hK : K*N ≤ P*D := by
      have hM := Nat.mul_le_mul_left (P/(2*Q)) hN
      have hP := Nat.div_mul_le_self P (2*Q)
      unfold K
      rw [mul_assoc]
      exact (Nat.mul_le_mul_left D (hM.trans hP)).trans_eq (Nat.mul_comm _ _)
    have hPD : P*D = base^(s+t) := (pow_add _ _ _).symm
    rw [hPD] at hK
    exact hK.trans_lt (Nat.pow_lt_pow_right hb (by omega))
  have hResidue : countedResidue (base^(s+t+1)) ((K:ℤ)*(A+(Q:ℤ))) = K*N := by
    apply Int.ofNat_inj.mp
    rw [countedResidue_cast (by positivity),← hNC,← Nat.cast_mul]
    exact Int.emod_eq_of_lt (by positivity) (by exact_mod_cast hMod)
  let y := K*N/P
  have hY : y ≤ D ∧ 0 ≤ (N:ℝ)/(2*Q:ℕ)-(y:ℝ)/D ∧
      (N:ℝ)/(2*Q:ℕ)-(y:ℝ)/D ≤ 2/(D:ℝ) := by
    have he : D*N*(P/(2*Q)) = K*N := by unfold K; ring
    have h := scaledFixedDivisor_approximation (P := P) hD₀ (by omega : 0 < 2*Q) hN hD
    dsimp only at h
    rwa [he] at h
  have hYBits := radixReadout_reconstruct hb hY.1
  have hOut : radixBooleanReadout base (clippedRadixBits s t base Q A) = 2*(y:ℝ)/D-1 := by
    have hBits (j : RadixReadoutWire t base) :
        clippedRadixBits s t base Q A j = radixReadoutBit base y j := by
      unfold clippedRadixBits
      rw [if_neg hHigh,if_neg hLow]
      change radixReadoutBit base (countedResidue _ ((K:ℤ)*(A+(Q:ℤ)))/P) j = _
      rw [hResidue]
    simp only [radixBooleanReadout,hBits]
    have hRe : (∑ j : RadixReadoutWire t base,
        if radixReadoutBit base y j then (radixReadoutWeight base j:ℝ) else 0) = (y:ℝ) := by
      exact_mod_cast hYBits
    change 2*(∑ j : RadixReadoutWire t base, if radixReadoutBit base y j then (radixReadoutWeight base j:ℝ)
      else 0)/(base:ℝ)^t-1 = _
    rw [hRe]
    simp only [D,Nat.cast_pow]
  have hLoR : -(Q:ℝ) ≤ (A:ℝ) := by exact_mod_cast (le_of_not_gt hLow)
  have hHiR : (A:ℝ) ≤ (Q:ℝ) := by exact_mod_cast (le_of_not_gt hHigh)
  have hInt : clip 1 ((A:ℝ)/(Q:ℝ)) = (A:ℝ)/(Q:ℝ) := by
    have hLo : -1 ≤ (A:ℝ)/(Q:ℝ) := by
      apply (le_div_iff₀ hQR).mpr
      simpa only [neg_one_mul] using hLoR
    unfold clip
    rw [min_eq_right ((div_le_one hQR).mpr hHiR),max_eq_right hLo]
  have hNC' : (N:ℝ) = (A:ℝ)+(Q:ℝ) := by exact_mod_cast hNC
  have he : 2*((N:ℝ)/(2*Q:ℕ))-1 = (A:ℝ)/(Q:ℝ) := by
    rw [hNC']
    push_cast
    field_simp
    ring
  rw [hOut,hInt,← he]
  have ha : 2*(y:ℝ)/D-1-(2*((N:ℝ)/(2*Q:ℕ))-1) = -2*((N:ℝ)/(2*Q:ℕ)-(y:ℝ)/D) := by ring
  rw [ha,abs_mul,abs_of_nonneg hY.2.1]
  norm_num
  have hE := mul_le_mul_of_nonneg_left hY.2.2 (show 0 ≤ (2:ℝ) by norm_num)
  simp only [D,Nat.cast_pow,Nat.cast_mul,Nat.cast_ofNat] at hE ⊢
  exact hE.trans_eq (by ring)

end
end NeuralGeneralization.Agnostic
