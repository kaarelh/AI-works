import NeuralGeneralization.AgnosticSharedRawPrior

/-! The normalized readout centers pay for total variation and
the bias through the Gaussian quadratic cost. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2600000
set_option backward.isDefEq.respectTransparency false

def readoutVariation {m : ℕ} (v : Fin m → ℝ) : ℝ := ∑ i, |v i|

def variationGateCenter {m : ℕ} (v : Fin m → ℝ) (i : Fin m) : ℝ :=
  let L := readoutVariation v
  if L = 0 then 1/(m:ℝ) else (|v i|+L/(m:ℝ))/(2*L)

def variationGaussianCenter {m : ℕ} (v : Fin m → ℝ) (i : Fin m) : ℝ :=
  v i/Real.sqrt (variationGateCenter v i)

theorem readoutVariation_nonneg {m : ℕ} (v : Fin m → ℝ) : 0 ≤ readoutVariation v :=
  Finset.sum_nonneg fun i _ => abs_nonneg (v i)

theorem variationGateCenter_lower {m : ℕ} (hm : 0 < m) (v : Fin m → ℝ) (i : Fin m) :
    1/(2*(m:ℝ)) ≤ variationGateCenter v i := by
  let L := readoutVariation v
  have hL := readoutVariation_nonneg v
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  unfold variationGateCenter
  change 1/(2*(m:ℝ)) ≤ if L = 0 then 1/(m:ℝ) else (|v i|+L/(m:ℝ))/(2*L)
  split_ifs with h
  · exact div_le_div_of_nonneg_left zero_le_one hmR (by linarith only [hmR])
  · have hL' : 0 < L := lt_of_le_of_ne hL (Ne.symm h)
    rw [div_le_div_iff₀ (by positivity) (by positivity)]
    have he : (|v i|+L/(m:ℝ))*(2*(m:ℝ)) = 2*(m:ℝ)*|v i|+2*L := by field_simp
    rw [he]
    nlinarith only [mul_nonneg hmR.le (abs_nonneg (v i))]

theorem variationGateCenter_pos {m : ℕ} (hm : 0 < m) (v : Fin m → ℝ) (i : Fin m) :
    0 < variationGateCenter v i :=
  (by positivity : (0:ℝ) < 1/(2*(m:ℝ))).trans_le (variationGateCenter_lower hm v i)

theorem variationGateCenter_sum {m : ℕ} (hm : 0 < m) (v : Fin m → ℝ) :
    ∑ i, variationGateCenter v i = 1 := by
  let L := readoutVariation v
  have hmR : (m:ℝ) ≠ 0 := (Nat.cast_pos.mpr hm).ne'
  unfold variationGateCenter
  change (∑ i, if L = 0 then 1/(m:ℝ) else (|v i|+L/(m:ℝ))/(2*L)) = _
  by_cases hL : L = 0
  · simp [hL,nsmul_eq_mul,hmR]
  simp only [if_neg hL,← Finset.sum_div,Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,
    Fintype.card_fin,nsmul_eq_mul]
  change (L+(m:ℝ)*L/(m:ℝ))/(2*L) = _
  field_simp
  norm_num

theorem variationGateCenter_le_one {m : ℕ} (hm : 0 < m) (v : Fin m → ℝ) (i : Fin m) :
    variationGateCenter v i ≤ 1 :=
  (Finset.single_le_sum (fun j _ => (variationGateCenter_pos hm v j).le) (Finset.mem_univ i)).trans_eq
    (variationGateCenter_sum hm v)

theorem variationGaussianCenter_energy {m : ℕ} (hm : 0 < m) (v : Fin m → ℝ) :
    ∑ i, (variationGaussianCenter v i)^2 ≤ 2*(readoutVariation v)^2 := by
  let L := readoutVariation v
  have hL := readoutVariation_nonneg v
  have hEach (i : Fin m) : (variationGaussianCenter v i)^2 ≤ 2*L*|v i| := by
    let a := variationGateCenter v i
    have ha : 0 < a := variationGateCenter_pos hm v i
    change (v i/Real.sqrt a)^2 ≤ _
    rw [div_pow,Real.sq_sqrt ha.le]
    by_cases h : L = 0
    · have hv : |v i| ≤ L := Finset.single_le_sum (fun j _ => abs_nonneg (v j)) (Finset.mem_univ i)
      have hz : v i = 0 := abs_eq_zero.mp (le_antisymm (hv.trans_eq h) (abs_nonneg _))
      simp [hz,h]
    have hL' : 0 < L := lt_of_le_of_ne hL (Ne.symm h)
    have hRatio : |v i| /(2*L) ≤ a := by
      unfold a variationGateCenter
      change |v i| /(2*L) ≤ if L = 0 then _ else _
      rw [if_neg h]
      apply div_le_div_of_nonneg_right _ (by positivity)
      exact le_add_of_nonneg_right (div_nonneg hL (Nat.cast_nonneg _))
    apply (div_le_iff₀ ha).mpr
    have hA := mul_le_mul_of_nonneg_right ((div_le_iff₀ (by positivity : 0 < 2*L)).mp hRatio) (abs_nonneg (v i))
    rw [← pow_two,sq_abs] at hA
    exact hA.trans_eq (by ring)
  calc
    _ ≤ ∑ i, 2*L*|v i| := Finset.sum_le_sum fun i _ => hEach i
    _ = _ := by rw [← Finset.mul_sum]; change 2*L*L = 2*L^2; ring

theorem sqrt_readout_factor_perturbation {p a v z ε : ℝ}
    (hp : 0 ≤ p) (hp₁ : p ≤ 1) (ha : 0 < a)
    (hz : |z-v/Real.sqrt a| ≤ ε) :
    |Real.sqrt p*z-v| ≤ ε+|v| *|p-a| /a := by
  let q := Real.sqrt p
  let s := Real.sqrt a
  have hq : 0 ≤ q := Real.sqrt_nonneg p
  have hs : 0 < s := Real.sqrt_pos.mpr ha
  have hq₁ : q ≤ 1 := by simpa only [Real.sqrt_one] using Real.sqrt_le_sqrt hp₁
  have hDist : |q-s| *(q+s) = |p-a| := by
    rw [← abs_of_nonneg (add_nonneg hq hs.le),← abs_mul]
    congr 1
    rw [show (q-s)*(q+s) = q^2-s^2 by ring,Real.sq_sqrt hp,Real.sq_sqrt ha.le]
  have hFrac : |q-s| /s ≤ |p-a| /a := by
    apply (div_le_div_iff₀ hs ha).mpr
    rw [← hDist]
    have hs₂ : s^2 = a := Real.sq_sqrt ha.le
    rw [← hs₂]
    calc
      |q-s| * s^2 = (|q-s| * s)*s := by ring
      _ ≤ (|q-s| * (q+s))*s := mul_le_mul_of_nonneg_right
        (mul_le_mul_of_nonneg_left (le_add_of_nonneg_left hq) (abs_nonneg _)) hs.le
  have he : q*z-v = q*(z-v/s)+v*((q-s)/s) := by field_simp; ring
  rw [he]
  apply (abs_add_le _ _).trans
  rw [abs_mul q,abs_of_nonneg hq,abs_mul v,abs_div,abs_of_pos hs,← mul_div_assoc]
  have hD : q*|z-v/s| ≤ ε := (mul_le_of_le_one_left (abs_nonneg _) hq₁).trans hz
  exact add_le_add hD (by simpa only [← mul_div_assoc] using
    mul_le_mul_of_nonneg_left hFrac (abs_nonneg v))

end
end NeuralGeneralization.Agnostic
