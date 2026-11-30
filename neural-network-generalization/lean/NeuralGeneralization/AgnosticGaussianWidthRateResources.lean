import NeuralGeneralization.AgnosticGaussianWidthRates
import NeuralGeneralization.AgnosticRawWidthGrowthQuantities

/-! Transfer the compiler's width and coefficient budgets through the
physical label rescaling and the logarithmic calibration. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 6400000
set_option backward.isDefEq.respectTransparency false

theorem gaussian_width_log_resource {n : ℕ} (hn : 0 < n)
    {A k q X : ℝ} (hA : 1 ≤ A) (hk : 0 ≤ k) (hq : 0 ≤ q) (hX : 0 < X)
    (h : X ≤ A*(n:ℝ)^k*(rawSampleLog n)^q) :
    Real.log X ≤ (Real.log A+k+q)*rawSampleLog n := by
  let L := rawSampleLog n
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hL₀ : 0 < L := zero_lt_one.trans_le hL
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hN : Real.log (n:ℝ) ≤ L := by
    unfold L rawSampleLog
    have h := Real.log_le_log hn₀ (show (n:ℝ) ≤ (n:ℝ)+2 by linarith)
    linarith only [h]
  have hL' : Real.log L ≤ L := (Real.log_le_sub_one_of_pos hL₀).trans (sub_le_self _ zero_le_one)
  have h' := Real.log_le_log hX h
  rw [Real.log_mul (by positivity) (by positivity),Real.log_mul (by positivity) (by positivity),
    Real.log_rpow hn₀,Real.log_rpow hL₀] at h'
  have hK := mul_le_mul_of_nonneg_left hN hk
  have hQ := mul_le_mul_of_nonneg_left hL' hq
  have hA' := le_mul_of_one_le_right (Real.log_nonneg hA) hL
  change Real.log X ≤ (Real.log A+k+q)*L
  nlinarith only [h',hK,hQ,hA']

theorem gaussian_width_labels_resource {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    ∃ U ≥ 1, 4*s^2 ≤ U ∧ ∀ {n : ℕ}, 0 < n →
      gaussianWidthLabelCap s δ n ≤ U*rawSampleLog n ∧
      gaussianWidthLabelError s δ n ≤ U*((n:ℝ)^2)⁻¹ := by
  let U := 2+4*s^2+s*(1+8*(Real.log (8/δ)+1))+2*s
  have hA : 1 ≤ 8/δ := (le_div_iff₀ hδ).2 (by linarith only [hδ₁])
  have hp : 0 ≤ Real.log (8/δ) := Real.log_nonneg hA
  have hQ : 0 ≤ s*(1+8*(Real.log (8/δ)+1)) := by positivity
  refine ⟨U,by unfold U; linarith only [hs,hQ,sq_nonneg s],
    by unfold U; linarith only [hs,hQ],?_⟩
  intro n hn
  let L := rawSampleLog n
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hLog : Real.log (8*(n:ℝ)/δ) ≤ (Real.log (8/δ)+1)*L := by
    have h := gaussian_width_log_resource hn hA zero_le_one (q := 0) le_rfl
      (show 0 < 8*(n:ℝ)/δ by positivity) (by rw [Real.rpow_one,Real.rpow_zero,mul_one]; apply le_of_eq; ring)
    simpa only [add_zero] using h
  have hLog₀ : 0 ≤ Real.log (8*(n:ℝ)/δ) := Real.log_nonneg (by
    have hN : 1 ≤ (n:ℝ) := by exact_mod_cast hn
    apply (le_div_iff₀ hδ).2
    linarith only [hN,hδ₁])
  have hSq : Real.sqrt (8*Real.log (8*(n:ℝ)/δ)) ≤ (1+8*(Real.log (8/δ)+1))*L := by
    have h := (Real.sqrt_le_iff).2 (show 0 ≤ 1+8*Real.log (8*(n:ℝ)/δ) ∧
      8*Real.log (8*(n:ℝ)/δ) ≤ (1+8*Real.log (8*(n:ℝ)/δ))^2 from
      ⟨by positivity,by nlinarith only [sq_nonneg (8*Real.log (8*(n:ℝ)/δ)),hLog₀]⟩)
    have h' := mul_le_mul_of_nonneg_left hLog (by norm_num : (0:ℝ) ≤ 8)
    have hs' : 1+8*Real.log (8*(n:ℝ)/δ) ≤ (1+8*(Real.log (8/δ)+1))*L := by
      nlinarith only [h',hL]
    exact h.trans hs'
  constructor
  · unfold gaussianWidthLabelCap
    apply max_le
    · exact one_le_mul_of_one_le_of_one_le (by unfold U; linarith only [hs,hQ,sq_nonneg s]) hL
    · calc
        _ ≤ s*((1+8*(Real.log (8/δ)+1))*L) := mul_le_mul_of_nonneg_left hSq hs.le
        _ ≤ _ := by
          rw [← mul_assoc]
          exact mul_le_mul_of_nonneg_right (by unfold U; linarith only [hs,sq_nonneg s]) (by linarith only [hL])
  · unfold gaussianWidthLabelError
    have h : (δ/(8*(n:ℝ)))^2 ≤ ((n:ℝ)^2)⁻¹ := by
      rw [← inv_pow]
      apply pow_le_pow_left₀ (by positivity)
      rw [← one_div]
      apply (div_le_div_iff₀ (by positivity) hn₀).2
      have h' := mul_le_mul_of_nonneg_right hδ₁ hn₀.le
      linarith only [hn₀,h']
    exact (mul_le_mul_of_nonneg_left h (by positivity)).trans
      (mul_le_mul_of_nonneg_right (by unfold U; linarith only [hQ,sq_nonneg s]) (by positivity))

theorem gaussian_width_comparison_risk_bounded {d m r : ℕ} (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    {s : ℝ} (hs : 0 < s)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) :
    let R := sInf (range (fun g : AffineReluTeacher d m r => risk D g.output))
    0 ≤ R ∧ R ≤ 4*s^2 := by
  let g₀ : AffineReluTeacher d m r := ⟨0,0,0⟩
  have hG : g₀.output = 0 := by
    funext x
    simp [g₀,AffineReluTeacher.output]
  let S := range (fun g : AffineReluTeacher d m r => risk D g.output)
  have hS₀ : ∀ x ∈ S, 0 ≤ x := by
    rintro _ ⟨g,rfl⟩
    exact integral_nonneg (fun _ => sq_nonneg _)
  have hS : BddBelow S := ⟨0,hS₀⟩
  have hR := csInf_le hS (mem_range_self g₀)
  refine ⟨le_csInf ⟨_,mem_range_self g₀⟩ hS₀,hR.trans ?_⟩
  rw [hG]
  have h := (marginal_gaussian_clip_moment D hs (M := 0) le_rfl hTail).2
  simp only [zero_pow (by decide : (2:ℕ) ≠ 0),neg_zero,zero_div,Real.exp_zero,mul_one] at h
  simpa [risk,clip] using h

theorem gaussian_width_action_resource_growth {c δ U P a p : ℝ}
    (hc : 1 ≤ c) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hP : 1 ≤ P) (ha : 0 ≤ a) (hp : 0 ≤ p) :
    ∃ K > 0, ∀ {d W n : ℕ}, 0 < n → ∀ {B : ℝ},
      1 ≤ gaussianWidthTeacherScale d W (U*B) →
      gaussianWidthTeacherScale d W (U*B) ≤ P*(n:ℝ)^a*(rawSampleLog n)^p →
      gaussianWidthTeacherAction c d W n δ (U*B) ≤ K*(n:ℝ)^(2*a)*(rawSampleLog n)^(2*p+2) := by
  let A := c*P/δ
  have hA : 1 ≤ A := (le_div_iff₀ hδ).2 (by
    rw [one_mul]
    exact hδ₁.trans (one_le_mul_of_one_le_of_one_le hc hP))
  let K := c*P^2*(Real.log A+1+a+p)^2
  have hL₀ : 0 < Real.log A+1+a+p := by linarith only [Real.log_nonneg hA,ha,hp]
  refine ⟨K,by positivity,?_⟩
  intro d W n hn B hZ hBound
  let Z := gaussianWidthTeacherScale d W (U*B)
  let L := rawSampleLog n
  have hN : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hN₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hL : 0 < L := zero_lt_one.trans_le (raw_sample_log_ge_one n)
  have hArg : 1 ≤ c*(n:ℝ)*Z/δ := (le_div_iff₀ hδ).2 (by
    rw [one_mul]
    exact hδ₁.trans (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hc hN) hZ))
  have hRes : c*(n:ℝ)*Z/δ ≤ A*(n:ℝ)^(1+a)*L^p := by
    have h := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hBound (by positivity : 0 ≤ c*(n:ℝ))) hδ.le
    apply h.trans_eq
    rw [Real.rpow_add hN₀,Real.rpow_one]
    unfold A
    ring
  have hLog := gaussian_width_log_resource hn hA (show 0 ≤ 1+a by positivity) hp (zero_lt_one.trans_le hArg) hRes
  have hZ₂ := pow_le_pow_left₀ (zero_le_one.trans hZ) hBound 2
  have hLog₂ := pow_le_pow_left₀ (Real.log_nonneg hArg) hLog 2
  unfold gaussianWidthTeacherAction
  apply (mul_le_mul (mul_le_mul_of_nonneg_left hZ₂ (zero_le_one.trans hc)) hLog₂
    (sq_nonneg _) (by positivity)).trans_eq
  change c*(P*(n:ℝ)^a*L^p)^2*((Real.log A+(1+a)+p)*L)^2 = _
  rw [mul_pow,mul_pow,← Real.rpow_mul_natCast hN₀.le,← Real.rpow_mul_natCast hL.le,
    Real.rpow_add hL,Real.rpow_two,Nat.cast_ofNat,show a*(2:ℝ) = 2*a by ring,show p*(2:ℝ) = 2*p by ring]
  unfold K
  ring

theorem gaussian_width_calibration_resource {c δ : ℝ} (d H : ℕ) (hc : 1 ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    ∃ T > 0, ∀ {n : ℕ}, 0 < n →
      let q := (12*(H+1)+30 : ℕ)
      0 ≤ gaussianWidthCalibrationCoefficient c d H n δ ∧
      gaussianWidthCalibrationCoefficient c d H n δ ≤ T*(rawSampleLog n)^(q:ℝ)/(n:ℝ) := by
  let A := c*((d:ℝ)+1)/δ
  let q := 12*(H+1)+30
  have hA : 1 ≤ A := (le_div_iff₀ hδ).2 (by
    rw [one_mul]
    exact hδ₁.trans (one_le_mul_of_one_le_of_one_le hc (le_add_of_nonneg_left (Nat.cast_nonneg d))))
  let T := c*((d:ℝ)+1)^2*(Real.log A+1)^q
  refine ⟨T,by positivity [Real.log_nonneg hA],?_⟩
  intro n hn q'
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hArg : 1 ≤ A*(n:ℝ) := one_le_mul_of_one_le_of_one_le hA hn₁
  have hLog : Real.log (A*(n:ℝ)) ≤ (Real.log A+1)*rawSampleLog n := by
    have h := gaussian_width_log_resource hn hA zero_le_one (q := 0) le_rfl (zero_lt_one.trans_le hArg)
    have hRes : A*(n:ℝ) ≤ A*(n:ℝ)^(1:ℝ)*(rawSampleLog n)^(0:ℝ) := by
      rw [Real.rpow_one,Real.rpow_zero,mul_one]
    simpa only [add_zero] using h hRes
  have hEq : c*(n:ℝ)*((d:ℝ)+1)/δ = A*(n:ℝ) := by unfold A; ring
  unfold gaussianWidthCalibrationCoefficient
  rw [hEq,Real.rpow_natCast]
  refine ⟨by positivity [Real.log_nonneg hArg],?_⟩
  apply (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left
    (pow_le_pow_left₀ (Real.log_nonneg hArg) hLog q) (by positivity)) (Nat.cast_nonneg n)).trans_eq
  unfold T q'
  rw [mul_pow]
  change c*((d:ℝ)+1)^2*((Real.log A+1)^q*(rawSampleLog n)^q)/(n:ℝ) =
    c*((d:ℝ)+1)^2*(Real.log A+1)^q*(rawSampleLog n)^q/(n:ℝ)
  ring

end
end NeuralGeneralization.Agnostic
