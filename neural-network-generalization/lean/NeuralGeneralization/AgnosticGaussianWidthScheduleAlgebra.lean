import NeuralGeneralization.AgnosticGaussianWidthGrowingCases
import NeuralGeneralization.AgnosticGaussianMidpointGrowth

/-! Rate comparison and eventual containment in a learner of width n. -/

namespace NeuralGeneralization.Agnostic
open Filter
open scoped Topology

noncomputable section
set_option maxHeartbeats 3800000
set_option backward.isDefEq.respectTransparency false

theorem gaussian_width_rate_bound_at_exponent {H n : ℕ} (hn : 0 < n) {a t η : ℝ}
    (hη : 0 ≤ η) (ht : η ≤ t)
    (h : η ≤ 1/(gaussianLocalizedV H:ℝ)-2*a) :
    gaussianWidthRate H n a t ≤ 3*(n:ℝ)^(-η) := by
  obtain ⟨hv,hρ,hr,he⟩ := gaussian_width_risk_exponents H
  let v := (gaussianLocalizedV H:ℝ)
  let ρ := (gaussianLocalizedRho H:ℝ)
  let p := gaussianWidthRiskPower H
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  change η ≤ 1/v-2*a at h
  have hp : 1 ≤ p := (by norm_num : (1:ℝ) ≤ 2).trans hr
  have h₂ : -1/ρ+2*p*a ≤ -η := by
    have hf : p*(1/v-2*a) = 1/ρ-2*p*a := by
      rw [mul_sub,show p*(1/v) = p/v by ring,he]
      ring
    have hmul := mul_le_mul_of_nonneg_left h (zero_le_one.trans hp)
    have h₁ := le_mul_of_one_le_left hη hp
    change p*(1/v-2*a) = 1/ρ-2*p*a at hf
    rw [hf] at hmul
    calc
      _ = -(1/ρ-2*p*a) := by ring
      _ ≤ _ := neg_le_neg (h₁.trans hmul)
  have hA := Real.rpow_le_rpow_of_exponent_le hn₁ (neg_le_neg ht)
  have hB := Real.rpow_le_rpow_of_exponent_le hn₁
    (show -1/v+2*a ≤ -η from (show -1/v+2*a = -(1/v-2*a) by ring).le.trans (neg_le_neg h))
  have hC := Real.rpow_le_rpow_of_exponent_le hn₁ h₂
  unfold gaussianWidthRate
  linarith only [hA,hB,hC]

theorem gaussian_width_absorb_sample_logs {C j ε : ℝ} (hC : 0 < C)
    (_hj : 0 ≤ j) (hε : 0 < ε) :
    ∀ᶠ n : ℕ in atTop, C*(rawSampleLog n)^j ≤ (n:ℝ)^ε := by
  let k := ⌈j⌉₊
  have hk : j ≤ (k:ℝ) := Nat.le_ceil j
  have hK : 0 < C*(2:ℝ)^k := by positivity
  filter_upwards [eventually_ge_atTop (2:ℕ),gaussian_midpoint_log_power_absorbed
    (δ := 1) zero_lt_one le_rfl hK hε k] with n hn h
  let L := Real.log (Real.exp 1*(n:ℝ))
  have hn₂ : 2 ≤ (n:ℝ) := by exact_mod_cast hn
  have hn₀ : 0 < (n:ℝ) := by linarith
  have hL : L = 1+Real.log (n:ℝ) := by
    unfold L
    rw [Real.log_mul (Real.exp_ne_zero _) hn₀.ne',Real.log_exp]
  have hN : 0 ≤ Real.log (n:ℝ) := Real.log_nonneg (by linarith)
  have hComp : rawSampleLog n ≤ 2*L := by
    have h0 := Real.log_le_log (show 0 < (n:ℝ)+2 by positivity) (show (n:ℝ)+2 ≤ 2*(n:ℝ) by linarith)
    rw [Real.log_mul (by norm_num : (2:ℝ) ≠ 0) hn₀.ne'] at h0
    have h1 := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 2)
    unfold rawSampleLog
    linarith only [h0,h1,hL,hN]
  have hPow : (rawSampleLog n)^j ≤ (2*L)^k := by
    have h₀ := Real.rpow_le_rpow_of_exponent_le (raw_sample_log_ge_one n) hk
    rw [Real.rpow_natCast] at h₀
    exact h₀.trans (pow_le_pow_left₀ (zero_le_one.trans (raw_sample_log_ge_one n)) hComp _)
  rw [div_one] at h
  have h' := mul_le_mul_of_nonneg_left hPow hC.le
  rw [mul_pow,← mul_assoc] at h'
  exact h'.trans h

theorem gaussian_width_eventual_capacity {W : ℕ → ℕ} {C j w : ℝ} (hC : 0 < C) (hj : 0 ≤ j)
    (hw : w < 1)
    (h : ∀ᶠ n : ℕ in atTop, (W n:ℝ) ≤ C*(n:ℝ)^w*(rawSampleLog n)^j) :
    ∀ᶠ n : ℕ in atTop, W n ≤ n := by
  filter_upwards [eventually_ge_atTop (1:ℕ),h,
    gaussian_width_absorb_sample_logs hC hj (sub_pos.mpr hw)] with n hn hW hLog
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have h' : (W n:ℝ) ≤ (n:ℝ)^w*(n:ℝ)^(1-w) := hW.trans (by
    have hh := mul_le_mul_of_nonneg_left hLog (Real.rpow_nonneg hn₀.le w)
    exact (le_of_eq (by ring)).trans hh)
  rw [← Real.rpow_add hn₀,show w+(1-w) = 1 by ring,Real.rpow_one] at h'
  exact_mod_cast h'

theorem gaussian_width_growing_excess_vanishes {H : ℕ} {C j a t : ℝ}
    (hC : 0 < C) (hj : 0 ≤ j) (ht : 0 < t) (ha : 2*a < 1/(gaussianLocalizedV H:ℝ)) :
    Tendsto (fun n : ℕ => C*(rawSampleLog n)^j*gaussianWidthRate H n a t) atTop (𝓝 0) := by
  let β := min t (1/(gaussianLocalizedV H:ℝ)-2*a)
  have hb : 0 < β := lt_min ht (sub_pos.mpr ha)
  have hInit := gaussian_width_absorb_sample_logs (show 0 < 3*C by positivity) hj
    (show 0 < β/2 by positivity)
  have htend : Tendsto (fun n : ℕ => (n:ℝ)^(-(β/2))) atTop (𝓝 0) :=
    (tendsto_rpow_neg_atTop (show 0 < β/2 by positivity)).comp tendsto_natCast_atTop_atTop
  have hNonneg (n : ℕ) : 0 ≤ gaussianWidthRate H n a t := by
    unfold gaussianWidthRate
    exact add_nonneg (add_nonneg (Real.rpow_nonneg (Nat.cast_nonneg n) _)
      (Real.rpow_nonneg (Nat.cast_nonneg n) _)) (Real.rpow_nonneg (Nat.cast_nonneg n) _)
  refine squeeze_zero' (Eventually.of_forall (fun n => mul_nonneg
    (mul_nonneg hC.le (Real.rpow_nonneg (zero_le_one.trans (raw_sample_log_ge_one n)) _)) (hNonneg n))) ?_ htend
  filter_upwards [eventually_ge_atTop (1:ℕ),hInit] with n hn hLog
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hh := gaussian_width_rate_bound_at_exponent hn hb.le (min_le_left _ _) (min_le_right _ _)
  calc
    _ ≤ C*(rawSampleLog n)^j*(3*(n:ℝ)^(-β)) := mul_le_mul_of_nonneg_left hh
      (mul_nonneg hC.le (Real.rpow_nonneg (zero_le_one.trans (raw_sample_log_ge_one n)) _))
    _ = (3*C*(rawSampleLog n)^j)*(n:ℝ)^(-β) := by ring
    _ ≤ (n:ℝ)^(β/2)*(n:ℝ)^(-β) := mul_le_mul_of_nonneg_right hLog (by positivity)
    _ = _ := by rw [← Real.rpow_add hn₀,show β/2 + -β = -(β/2) by ring]

end
end NeuralGeneralization.Agnostic
