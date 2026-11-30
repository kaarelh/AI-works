import NeuralGeneralization.AgnosticReluSharpUpper
import NeuralGeneralization.AgnosticReluLowerGrowth
import NeuralGeneralization.AgnosticGaussianConsistencySchedules

/-! Quantitative growth of the explicit ReLU upper-bound calibration. -/
namespace NeuralGeneralization.Agnostic
open Filter
open scoped Topology

noncomputable section

private theorem raw_log_upper {n : ℕ} (hn : 0 < n) :
    Real.log (n:ℝ) ≤ rawSampleLog n := by
  have h := Real.log_le_log (Nat.cast_pos.mpr hn) (show (n:ℝ) ≤ (n:ℝ)+2 by linarith)
  unfold rawSampleLog
  linarith only [h]

private theorem relu_shell_log_bound {d r : ℕ} (hd : 0 < d) {T δ : ℝ} (hT : 1 ≤ T)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    ∃ A > (0:ℝ), ∀ n ≥ 2,
      reluShellDeviation d r n (reluUpperShellCount n T) δ ≤ A*(rawSampleLog n)^2/Real.sqrt n := by
  let Z := (Real.log 2)⁻¹+3
  let C := 5+Real.log (T+1)+Real.log (4/δ)+2*Z
  let κ := reluUnitCapacity d r
  let b := (1+reluUnitAmplitude d r)^2
  let A := 4*(4096*κ*Z^2+128*Real.sqrt b*(C+1))+2*Real.sqrt (2*b*Real.log 2)
  have hLog2 : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hT₀ : 0 < T := zero_lt_one.trans_le hT
  have hZ : 0 < Z := by unfold Z; positivity
  have hLδ : 0 ≤ Real.log (4/δ) := Real.log_nonneg ((le_div_iff₀ hδ).2 (by linarith only [hδ₁]))
  have hLT : 0 ≤ Real.log (T+1) := Real.log_nonneg (by linarith only [hT])
  have hC : 0 < C := by unfold C; positivity
  have hκ : 0 ≤ κ := by unfold κ reluUnitCapacity reluUnitAmplitude; positivity
  have hb : 0 < b := by
    have hv : 0 ≤ reluUnitAmplitude d r := by unfold reluUnitAmplitude; positivity
    unfold b
    positivity
  refine ⟨A,by unfold A; positivity,?_⟩
  intro n hn
  have hn₀ : 0 < n := by omega
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  let s := rawSampleLog n
  have hs : 1 ≤ s := raw_sample_log_ge_one n
  have hs₀ : 0 < s := zero_lt_one.trans_le hs
  let J := reluUpperShellCount n T
  let j := (Nat.clog 2 (n+n):ℝ)+1
  have hj₀ : 0 < j := by unfold j; positivity
  have hj : j ≤ Z*s := by
    have h := relu_lower_clog_le_log (n := n+n) (by omega)
    rw [Nat.cast_add,show (n:ℝ)+(n:ℝ) = 2*(n:ℝ) by ring,
      Real.log_mul (by norm_num) hnR.ne',add_div,div_self hLog2.ne'] at h
    have hS := div_le_div_of_nonneg_right (raw_log_upper hn₀) hLog2.le
    have h₃ := mul_le_mul_of_nonneg_left hs (show 0 ≤ (3:ℝ) by norm_num)
    unfold j Z
    rw [add_mul,inv_mul_eq_div]
    linarith only [h,hS,h₃]
  let m := ⌈T*(n:ℝ)⌉₊
  have hCm : (m:ℝ) ≤ T*(n:ℝ)+1 := (Nat.ceil_lt_add_one (by positivity)).le
  have hJ : Real.log ((J:ℝ)+1) ≤ Real.log (T+1)+2*s := by
    have hJ₀ : J+1 ≤ m+1 := by
      change Nat.clog 2 m+1 ≤ m+1
      have hPow : m ≤ 2^m := by
        induction m with
        | zero => simp
        | succ m hm =>
          have hp : 0 < (2:ℕ)^m := by positivity
          rw [pow_succ]
          omega
      exact Nat.add_le_add_right (Nat.clog_le_of_le_pow hPow) _
    have hUpper : (J:ℝ)+1 ≤ (T+1)*((n:ℝ)+2) := by
      have h : ((J+1:ℕ):ℝ) ≤ ((m+1:ℕ):ℝ) := Nat.cast_le.mpr hJ₀
      push_cast at h
      nlinarith only [h,hCm,hT,hnR]
    have h := Real.log_le_log (show 0 < (J:ℝ)+1 by positivity) hUpper
    rw [Real.log_mul (by positivity) (by positivity)] at h
    unfold s rawSampleLog
    linarith only [h,Real.log_nonneg (by linarith only [hnR] : (1:ℝ) ≤ (n:ℝ)+2)]
  let u := squareLossShellConfidence n J δ
  have hu : u ≤ C*s := by
    have he : u = 1+Real.log (4/δ)+2*Real.log j+Real.log ((J:ℝ)+1) := by
      unfold u squareLossShellConfidence
      change 1+Real.log (4*j^2*((J:ℝ)+1)/δ) = _
      rw [show 4*j^2*((J:ℝ)+1)/δ = (4/δ)*j^2*((J:ℝ)+1) by ring]
      rw [Real.log_mul (by positivity) (by positivity),Real.log_mul (by positivity) (by positivity),
        Real.log_pow]
      ring
    have hlogJ := (Real.log_le_sub_one_of_pos hj₀).trans (by linarith : j-1 ≤ j)
    have hS := le_mul_of_one_le_right (show 0 ≤ 3+Real.log (4/δ)+Real.log (T+1) by positivity) hs
    unfold C
    nlinarith only [he,hj,hJ,hlogJ,hS,hs]
  have hSqrtU : Real.sqrt u ≤ (C+1)*s := by
    apply (Real.sqrt_le_iff).2
    refine ⟨by positivity,?_⟩
    have hP : 0 ≤ C*s := by positivity
    have h₁ : C*s+1 ≤ (C+1)*s := by nlinarith only [hs]
    have h₂ := pow_le_pow_left₀ (show 0 ≤ C*s+1 by positivity) h₁ 2
    nlinarith only [hu,h₂,sq_nonneg (C*s)]
  have hjP := pow_le_pow_left₀ hj₀.le hj 2
  rw [mul_pow] at hjP
  have hS₁ : s ≤ s^2 := le_self_pow₀ hs (by decide)
  have hS₂ : 1 ≤ s^2 := one_le_pow₀ hs
  have hE : Real.sqrt (2*b*Real.log 2/(n:ℝ)) = Real.sqrt (2*b*Real.log 2)/Real.sqrt n := by
    rw [Real.sqrt_div (by positivity)]
  unfold reluShellDeviation squareLossDeviation squareLossComplexityRadius
  change 2*(2*((4096*κ*j^2+128*Real.sqrt b*Real.sqrt u)/Real.sqrt n)+
    Real.sqrt (2*b*Real.log 2/(n:ℝ))) ≤ _
  rw [hE]
  have hB := mul_le_mul_of_nonneg_left (hSqrtU.trans (mul_le_mul_of_nonneg_left hS₁ (by positivity)))
    (show 0 ≤ 128*Real.sqrt b by positivity)
  have hK := mul_le_mul_of_nonneg_left hjP (show 0 ≤ 4096*κ by positivity)
  have hF := mul_le_mul_of_nonneg_left hS₂ (Real.sqrt_nonneg (2*b*Real.log 2))
  have hCut := Real.sqrt_pos.mpr hnR
  unfold A
  apply (le_div_iff₀ hCut).2
  field_simp
  nlinarith only [hB,hK,hF]

theorem relu_upper_regularization_log_bound {d r : ℕ} (hd : 0 < d) {T δ : ℝ}
    (hT : 1 ≤ T) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    ∃ C > (0:ℝ), ∀ n ≥ 2,
      let l := reluUpperRegularization d r n T δ
      let A := reluShellDeviation d r n (reluUpperShellCount n T) δ
      0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧
        l ≤ C*(rawSampleLog n)^2*(n:ℝ)^(-(1/(r+2:ℝ))) ∧
        A ≤ C*(rawSampleLog n)^2*(n:ℝ)^(-(1/2):ℝ) := by
  obtain ⟨B,hB,hDev⟩ := relu_shell_log_bound (r := r) hd hT hδ hδ₁
  let p := reluDepthPower r
  let D := 4*(2:ℝ)^p*T^(p-1/2)*B
  let C := 1+B+D^p⁻¹
  have hT₀ : 0 < T := zero_lt_one.trans_le hT
  have hD : 0 < D := by unfold D; positivity
  have hp₁ : 1 ≤ p := by
    unfold p reluDepthPower
    linarith only [Nat.cast_nonneg (α := ℝ) r]
  have hp : 0 < p := zero_lt_one.trans_le hp₁
  have hq : p⁻¹ ≤ 1 := inv_le_one_of_one_le₀ hp₁
  have hC : 0 < C := by unfold C; positivity
  refine ⟨C,hC,?_⟩
  intro n hn l A
  let s := rawSampleLog n
  have hs : 1 ≤ s := raw_sample_log_ge_one n
  have hn₀ : 0 < n := by omega
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hA : 0 ≤ A := reluShellDeviation_nonneg hd
  have hlN : (n:ℝ)⁻¹ ≤ l := le_max_left _ _
  have hl : 0 < l := (inv_pos.mpr hnR).trans_le hlN
  have hBound : A ≤ B*s^2*(n:ℝ)^(-(1/2):ℝ) := by
    have h := hDev n hn
    rw [div_eq_mul_inv,Real.sqrt_eq_rpow,← Real.rpow_neg hnR.le] at h
    exact h
  refine ⟨hl,hlN,?_,hBound.trans (mul_le_mul_of_nonneg_right
    (mul_le_mul_of_nonneg_right (by unfold C; linarith only [Real.rpow_nonneg hD.le p⁻¹] : B ≤ C)
      (sq_nonneg s)) (Real.rpow_nonneg hnR.le _))⟩
  change max (n:ℝ)⁻¹ ((4*((2:ℝ)^p*A)*T^(p-1/2))^p⁻¹) ≤ _
  apply max_le
  · have hExp : (-1:ℝ) ≤ -(1/(r+2:ℝ)) := by
      have h : 1/(r+2:ℝ) ≤ 1 := (div_le_one (by positivity)).2
        (by linarith only [Nat.cast_nonneg (α := ℝ) r])
      linarith only [h]
    rw [← Real.rpow_neg_one]
    apply (Real.rpow_le_rpow_of_exponent_le hn₁ hExp).trans
    apply le_mul_of_one_le_left (Real.rpow_nonneg hnR.le _)
    exact one_le_mul_of_one_le_of_one_le
      (by unfold C; linarith only [hB,Real.rpow_nonneg hD.le p⁻¹]) (one_le_pow₀ hs)
  · have hX : 4*((2:ℝ)^p*A)*T^(p-1/2) ≤ D*s^2*(n:ℝ)^(-(1/2):ℝ) := by
      have h := mul_le_mul_of_nonneg_left hBound
        (show 0 ≤ 4*(2:ℝ)^p*T^(p-1/2) by positivity)
      calc
        _ = (4*(2:ℝ)^p*T^(p-1/2))*A := by ring
        _ ≤ _ := h
        _ = _ := by unfold D; ring
    have hX₀ : 0 ≤ 4*((2:ℝ)^p*A)*T^(p-1/2) := by positivity
    have h := Real.rpow_le_rpow hX₀ hX (inv_nonneg.mpr hp.le)
    rw [Real.mul_rpow (by positivity) (Real.rpow_nonneg hnR.le _),
      Real.mul_rpow hD.le (sq_nonneg s),← Real.rpow_mul hnR.le] at h
    have hExp : (-(1/2):ℝ)*p⁻¹ = -(1/(r+2:ℝ)) := by
      unfold p reluDepthPower
      field_simp
    rw [hExp] at h
    apply h.trans
    apply mul_le_mul_of_nonneg_right _ (Real.rpow_nonneg hnR.le _)
    apply mul_le_mul (by unfold C; linarith only [hB] : D^p⁻¹ ≤ C) _ (Real.rpow_nonneg (sq_nonneg s) _) hC.le
    simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_le (one_le_pow₀ hs (n := 2)) hq

end
end NeuralGeneralization.Agnostic
