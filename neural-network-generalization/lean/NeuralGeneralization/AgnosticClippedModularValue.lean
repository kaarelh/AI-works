import NeuralGeneralization.AgnosticCountingModular
import NeuralGeneralization.AgnosticFixedDivisorReadout
import NeuralGeneralization.GeneralMarginComparison

/-! A fixed reciprocal and a modular affine accumulator approximate
a clipped rational value with an arbitrary output precision. -/

namespace NeuralGeneralization.Agnostic
open GeneralMargin

noncomputable section
set_option maxHeartbeats 2700000

def clippedModularValue (base s t D Q : ℕ) (A : ℤ) : ℕ :=
  if (Q:ℤ) < A then D else if A < -(Q:ℤ) then 0
  else
    let K := D*(base^s/(2*Q))
    countedResidue (base^(s+t+1)) ((K:ℤ)*(A+(Q:ℤ)))/base^s

theorem clippedModularValue_approximation {base s t D Q : ℕ} (hb : 1 < base) (hD : 0 < D)
    (hQ : 0 < Q) (hDcap : D ≤ base^t) (hShift : D*(2*Q) ≤ base^s) (A : ℤ) :
    let y := clippedModularValue base s t D Q A
    y ≤ D ∧ |2*(y:ℝ)/(D:ℝ)-1-clip 1 ((A:ℝ)/(Q:ℝ))| ≤ 4/(D:ℝ) := by
  intro y
  let P := base^s
  let K := D*(P/(2*Q))
  have hQR : 0 < (Q:ℝ) := Nat.cast_pos.mpr hQ
  have hDR : 0 < (D:ℝ) := Nat.cast_pos.mpr hD
  by_cases hHigh : (Q:ℤ) < A
  · have hDiv : 1 ≤ (A:ℝ)/(Q:ℝ) := by
      apply (le_div_iff₀ hQR).mpr
      have h : (Q:ℝ) ≤ (A:ℝ) := by exact_mod_cast hHigh.le
      simpa only [one_mul] using h
    have he : y = D := by simp only [y,clippedModularValue,hHigh,if_true]
    rw [he,clip_of_ge zero_le_one hDiv]
    refine ⟨le_rfl,?_⟩
    rw [show 2*(D:ℝ)/(D:ℝ) = 2 by field_simp]
    norm_num
    positivity
  by_cases hLow : A < -(Q:ℤ)
  · have hDiv : (A:ℝ)/(Q:ℝ) ≤ -1 := by
      apply (div_le_iff₀ hQR).mpr
      have h : (A:ℝ) ≤ -(Q:ℝ) := by exact_mod_cast hLow.le
      simpa only [neg_one_mul] using h
    have he : y = 0 := by simp only [y,clippedModularValue,if_neg hHigh,if_pos hLow]
    rw [he,clip_of_le zero_le_one hDiv]
    refine ⟨Nat.zero_le _,?_⟩
    norm_num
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
    calc
      _ ≤ P*D := hK
      _ ≤ P*base^t := Nat.mul_le_mul_left _ hDcap
      _ = base^(s+t) := by unfold P; rw [pow_add]
      _ < _ := Nat.pow_lt_pow_right hb (by omega)
  have hRes : countedResidue (base^(s+t+1)) ((K:ℤ)*(A+(Q:ℤ))) = K*N := by
    apply Int.ofNat_inj.mp
    have hb₀ : 0 < base := by omega
    rw [countedResidue_cast (by positivity),← hNC,← Nat.cast_mul]
    exact Int.emod_eq_of_lt (by positivity) (by exact_mod_cast hMod)
  have hy : y = K*N/P := by
    unfold y clippedModularValue
    rw [if_neg hHigh,if_neg hLow]
    exact congrArg (fun x : ℕ => x/P) hRes
  have hY : y ≤ D ∧ 0 ≤ (N:ℝ)/(2*Q:ℕ)-(y:ℝ)/D ∧
      (N:ℝ)/(2*Q:ℕ)-(y:ℝ)/D ≤ 2/(D:ℝ) := by
    rw [hy]
    have he : D*N*(P/(2*Q)) = K*N := by unfold K; ring
    have h := scaledFixedDivisor_approximation (P := P) hD (by omega : 0 < 2*Q) hN hShift
    dsimp only at h
    rwa [he] at h
  have hLoR : -(Q:ℝ) ≤ (A:ℝ) := by exact_mod_cast (le_of_not_gt hLow)
  have hHiR : (A:ℝ) ≤ (Q:ℝ) := by exact_mod_cast (le_of_not_gt hHigh)
  have hClip : clip 1 ((A:ℝ)/(Q:ℝ)) = (A:ℝ)/(Q:ℝ) := by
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
  refine ⟨hY.1,?_⟩
  rw [hClip,← he]
  have hA : 2*(y:ℝ)/D-1-(2*((N:ℝ)/(2*Q:ℕ))-1) = -2*((N:ℝ)/(2*Q:ℕ)-(y:ℝ)/D) := by ring
  rw [hA,abs_mul,abs_of_nonneg hY.2.1]
  norm_num
  have hE := mul_le_mul_of_nonneg_left hY.2.2 (show 0 ≤ (2:ℝ) by norm_num)
  simp only [Nat.cast_mul,Nat.cast_ofNat] at hE
  exact hE.trans_eq (by ring)

end
end NeuralGeneralization.Agnostic
