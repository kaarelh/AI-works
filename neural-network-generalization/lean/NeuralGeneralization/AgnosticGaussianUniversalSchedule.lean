import NeuralGeneralization.AgnosticGaussianWideVariance
import NeuralGeneralization.AgnosticRawCompilerResourceGrowth
import NeuralGeneralization.AgnosticRawWidthGrowthSchedules

/-! The fixed-dimension ReLU likelihood scales do not require a moment bound
or confidence level as input. Those quantities determine the onset only. -/

namespace NeuralGeneralization.Agnostic
open Filter
open scoped Topology

noncomputable section

/-- The deterministic schedules (GF4) and (GA3), for powers six and eight. -/
def gaussianUniversalLambda (p d n : ℕ) : ℝ :=
  Real.log ((n:ℝ)+2)^p/Real.sqrt n+((d:ℝ)+2)*Real.log ((n:ℝ)+2)^p/n

theorem gaussian_width_scales_le_log (d : ℕ) {L δ : ℝ} (hL : 1 ≤ L)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    ∃ A ≥ (1:ℝ), ∀ {n : ℕ}, 0 < n →
      1 ≤ gaussianWidthLog d n L δ ∧
      gaussianWidthLog d n L δ ≤ A*rawSampleLog n ∧
      0 ≤ gaussianWidthCutoff d n L ∧
      gaussianWidthCutoff d n L ≤ 1000*((d:ℝ)+2)*A*rawSampleLog n := by
  let c := Real.exp 1*((d:ℝ)+L+1)/δ
  have hc : 0 < c := by unfold c; positivity [zero_le_one.trans hL]
  have hc₁ : Real.exp 1 ≤ c := by
    apply le_trans _ (le_div_self (mul_nonneg (Real.exp_pos _).le (by positivity : 0 ≤ (d:ℝ)+L+1)) hδ hδ₁)
    exact le_mul_of_one_le_right (Real.exp_pos _).le (by linarith only [hL,Nat.cast_nonneg (α := ℝ) d])
  have hcl : 1 ≤ Real.log c := by
    simpa only [Real.log_exp] using Real.log_le_log (Real.exp_pos _) hc₁
  refine ⟨1+Real.log c,by linarith only [hcl],?_⟩
  intro n _
  let x : ℝ := (n:ℝ)+1
  have hx : 1 ≤ x := by unfold x; linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hx₀ : 0 < x := zero_lt_one.trans_le hx
  have hxlog : 0 ≤ Real.log x := Real.log_nonneg hx
  have hlog : Real.log x ≤ rawSampleLog n := by
    have h := Real.log_le_log hx₀ (show x ≤ (n:ℝ)+2 by unfold x; linarith)
    unfold rawSampleLog
    linarith only [h]
  have hEq : gaussianWidthLog d n L δ = Real.log c+Real.log x := by
    unfold gaussianWidthLog gaussianWidthBase c x
    rw [show Real.exp 1*((n:ℝ)+1)*((d:ℝ)+L+1)/δ =
      (Real.exp 1*((d:ℝ)+L+1)/δ)*((n:ℝ)+1) by ring,Real.log_mul hc.ne' hx₀.ne']
  let base := gaussianWidthBase d n L
  have hbase : Real.exp 1 ≤ base := by
    unfold base gaussianWidthBase
    exact (le_mul_of_one_le_right (Real.exp_pos _).le hx).trans
      (le_mul_of_one_le_right (by positivity) (by linarith only [hL,Nat.cast_nonneg (α := ℝ) d]))
  have hb₀ : 0 < base := (Real.exp_pos _).trans_le hbase
  have hb₁ : 1 ≤ Real.log base := by
    simpa only [Real.log_exp] using Real.log_le_log (Real.exp_pos _) hbase
  have hb : Real.log base ≤ gaussianWidthLog d n L δ :=
    Real.log_le_log hb₀ (le_div_self hb₀.le hδ hδ₁)
  have hw : gaussianWidthLog d n L δ ≤ (1+Real.log c)*rawSampleLog n := by
    rw [hEq,add_mul,one_mul]
    have hc' : Real.log c ≤ Real.log c*rawSampleLog n :=
      le_mul_of_one_le_right (zero_le_one.trans hcl) (raw_sample_log_ge_one n)
    linarith only [hlog,hc']
  exact ⟨by linarith only [hEq,hcl,hxlog],hw,
    mul_nonneg (by positivity) (zero_le_one.trans hb₁),
    (mul_le_mul_of_nonneg_left (hb.trans hw) (by positivity : 0 ≤ 1000*((d:ℝ)+2)))
      |>.trans_eq (by ring)⟩

theorem gaussian_width_lambda_log_upper (d : ℕ) {L δ : ℝ} (hL : 1 ≤ L)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    ∃ C > (0:ℝ), ∀ {n : ℕ}, 0 < n →
      let U := C*((rawSampleLog n)^2/Real.sqrt n+((d:ℝ)+2)*(rawSampleLog n)^5/n)
      gaussianWideVarianceLambda d n L δ ≤ U ∧ gaussianWidthLambda d n L δ ≤ U := by
  obtain ⟨A,hA,hLog⟩ := gaussian_width_scales_le_log d hL hδ hδ₁
  let B : ℝ := 10^16*A^4
  let C : ℝ := 1048576*(Real.sqrt ((L+1)*B)+1000*A*B)
  have hA₀ : 0 < A := zero_lt_one.trans_le hA
  have hB : 0 < B := by unfold B; positivity
  refine ⟨C,by unfold C; positivity,?_⟩
  intro n hn U
  let s := rawSampleLog n
  let b := gaussianWidthSquareScale d n L δ
  let K := gaussianWidthCutoff d n L
  have hs : 1 ≤ s := raw_sample_log_ge_one _
  have hs₀ : 0 ≤ s := zero_le_one.trans hs
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  obtain ⟨hw₁,hw,hK₀,hK⟩ := hLog hn
  have hb₀ : 0 ≤ b := by unfold b gaussianWidthSquareScale; positivity
  have hb : b ≤ B*s^4/n := by
    unfold b gaussianWidthSquareScale
    have h := pow_le_pow_left₀ (zero_le_one.trans hw₁) hw 4
    rw [mul_pow] at h
    apply div_le_div_of_nonneg_right _ hn₀.le
    calc
      _ ≤ (10:ℝ)^16*(A^4*s^4) := mul_le_mul_of_nonneg_left h (by positivity)
      _ = _ := by unfold B; ring
  have hS : Real.sqrt ((L+1)*b) ≤ Real.sqrt ((L+1)*B)*(s^2/Real.sqrt n) := by
    apply (Real.sqrt_le_iff).2
    refine ⟨by positivity,?_⟩
    rw [mul_pow,div_pow,Real.sq_sqrt hn₀.le,Real.sq_sqrt (by positivity : 0 ≤ (L+1)*B)]
    exact (mul_le_mul_of_nonneg_left hb (by linarith only [hL] : 0 ≤ L+1)).trans_eq (by ring)
  have hSL : Real.sqrt (L*b) ≤ Real.sqrt ((L+1)*b) :=
    Real.sqrt_le_sqrt (mul_le_mul_of_nonneg_right (by linarith only : L ≤ L+1) hb₀)
  have hT : K*b ≤ (1000*A*B)*(((d:ℝ)+2)*s^5/n) :=
    (mul_le_mul hK hb hb₀ (by positivity)).trans_eq (by ring)
  have hT' : ((d:ℝ)+2)*b ≤ (1000*A*B)*(((d:ℝ)+2)*s^5/n) := by
    apply (mul_le_mul_of_nonneg_left hb (by positivity)).trans
    have hOne : 1 ≤ 1000*A*s := by
      calc
        1 ≤ 1000*A := by linarith only [hA]
        _ ≤ 1000*A*s := le_mul_of_one_le_right (by positivity) hs
    have h := le_mul_of_one_le_right (show 0 ≤ ((d:ℝ)+2)*(B*s^4/n) by positivity) hOne
    exact h.trans_eq (by ring)
  let a := s^2/Real.sqrt n
  let t := ((d:ℝ)+2)*s^5/n
  let r := Real.sqrt ((L+1)*B)
  let q := 1000*A*B
  have hdom : r*a+q*t ≤ (r+q)*(a+t) := by
    have h₁ : 0 ≤ r*t := by unfold r t; positivity
    have h₂ : 0 ≤ q*a := by unfold q a; positivity
    nlinarith only [h₁,h₂]
  have hV : 1048576*(r*a+q*t) ≤ U := by
    unfold U C
    exact (mul_le_mul_of_nonneg_left hdom (by norm_num)).trans_eq (by unfold r q a t s; ring)
  refine ⟨?_,?_⟩
  · exact (mul_le_mul_of_nonneg_left (add_le_add (hSL.trans hS) hT') (by norm_num)).trans hV
  · exact ((mul_le_mul_of_nonneg_left (add_le_add hS hT) (by norm_num : 0 ≤ (512:ℝ))).trans
      (mul_le_mul_of_nonneg_right (by norm_num : (512:ℝ) ≤ 1048576) (by positivity))).trans hV

theorem gaussian_universal_lambda_eventually_small (p d : ℕ) :
    ∀ᶠ n : ℕ in atTop, gaussianUniversalLambda p d n ≤ 1 := by
  have hC : 0 < (3:ℝ)*((d:ℝ)+3) := by positivity
  have hA := raw_sample_log_eventually_absorbed (3*((d:ℝ)+3)) hC p
    (show (0:ℝ) < 1/4 by norm_num)
  filter_upwards [hA,eventually_ge_atTop (1:ℕ)] with n hn hn₁
  have hn₀ : 0 < n := hn₁
  have hnR : 1 ≤ (n:ℝ) := by exact_mod_cast hn₁
  have hnP : 0 < (n:ℝ) := zero_lt_one.trans_le hnR
  have hLog : 0 ≤ Real.log ((n:ℝ)+2) := Real.log_nonneg (by linarith only [hnR])
  have hLog' : Real.log ((n:ℝ)+2) ≤ rawSampleLog n := by unfold rawSampleLog; linarith only
  have hP := pow_le_pow_left₀ hLog hLog' p
  have hS : (n:ℝ)^(1/4:ℝ) ≤ Real.sqrt n := by
    rw [Real.sqrt_eq_rpow]
    exact Real.rpow_le_rpow_of_exponent_le hnR (by norm_num)
  have hN : Real.sqrt n ≤ (n:ℝ) := by
    rw [Real.sqrt_eq_rpow]
    calc
      (n:ℝ)^(1/2:ℝ) ≤ (n:ℝ)^(1:ℝ) := Real.rpow_le_rpow_of_exponent_le hnR (by norm_num)
      _ = (n:ℝ) := Real.rpow_one _
  have hB : ((d:ℝ)+3)*Real.log ((n:ℝ)+2)^p ≤ Real.sqrt n := by
    have h := (mul_le_mul_of_nonneg_left hP hC.le).trans (hn.trans
      (raw_sample_rpow_convert hn₀ (by norm_num : (0:ℝ) ≤ 1/4) (by norm_num)))
    have h' : ((d:ℝ)+3)*Real.log ((n:ℝ)+2)^p ≤ (n:ℝ)^(1/4:ℝ) := by linarith only [h]
    exact h'.trans hS
  unfold gaussianUniversalLambda
  have hD := div_le_div_of_nonneg_left
    (show 0 ≤ ((d:ℝ)+2)*Real.log ((n:ℝ)+2)^p by positivity) (Real.sqrt_pos.mpr hnP) hN
  calc
    _ ≤ Real.log ((n:ℝ)+2)^p/Real.sqrt n+((d:ℝ)+2)*Real.log ((n:ℝ)+2)^p/Real.sqrt n :=
      add_le_add_right hD _
    _ = ((d:ℝ)+3)*Real.log ((n:ℝ)+2)^p/Real.sqrt n := by ring
    _ ≤ 1 := (div_le_one (Real.sqrt_pos.mpr hnP)).2 hB

theorem gaussian_universal_lambda_eventually_admissible (d : ℕ) {L δ : ℝ}
    (hL : 1 ≤ L) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) {p : ℕ} (hp : 6 ≤ p) :
    ∀ᶠ n : ℕ in atTop,
      gaussianWideVarianceLambda d n L δ ≤ gaussianUniversalLambda p d n ∧
      gaussianWidthLambda d n L δ ≤ gaussianUniversalLambda p d n ∧
      gaussianUniversalLambda p d n ≤ 1 := by
  obtain ⟨C,hC,hUpper⟩ := gaussian_width_lambda_log_upper d hL hδ hδ₁
  have hlog := Real.tendsto_log_atTop.comp
    (tendsto_atTop_add_const_right _ (2:ℝ) tendsto_natCast_atTop_atTop)
  have he := hlog.eventually_ge_atTop (max 1 (32*C))
  filter_upwards [he,eventually_ge_atTop (1:ℕ),gaussian_universal_lambda_eventually_small p d]
    with n hℓ hn h₁
  let ℓ := Real.log ((n:ℝ)+2)
  let s := rawSampleLog n
  have hℓ₁ : 1 ≤ ℓ := (le_max_left _ _).trans hℓ
  have hℓC : 32*C ≤ ℓ := (le_max_right _ _).trans hℓ
  have hℓ₀ : 0 ≤ ℓ := zero_le_one.trans hℓ₁
  have hs : s ≤ 2*ℓ := by unfold s rawSampleLog; change 1+ℓ ≤ 2*ℓ; linarith only [hℓ₁]
  have hs₀ : 0 ≤ s := zero_le_one.trans (raw_sample_log_ge_one _)
  have hP : C*s^5 ≤ ℓ^p := by
    calc
      C*s^5 ≤ C*(2*ℓ)^5 := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hs₀ hs _) hC.le
      _ = (32*C)*ℓ^5 := by ring
      _ ≤ ℓ*ℓ^5 := mul_le_mul_of_nonneg_right hℓC (pow_nonneg hℓ₀ _)
      _ = ℓ^6 := by ring
      _ ≤ ℓ^p := pow_le_pow_right₀ hℓ₁ hp
  have hP₂ : C*s^2 ≤ ℓ^p :=
    (mul_le_mul_of_nonneg_left (pow_le_pow_right₀ (raw_sample_log_ge_one n) (by decide : 2 ≤ 5)) hC.le).trans hP
  have hU : C*(s^2/Real.sqrt n+((d:ℝ)+2)*s^5/n) ≤ gaussianUniversalLambda p d n := by
    unfold gaussianUniversalLambda
    change _ ≤ ℓ^p/Real.sqrt n+((d:ℝ)+2)*ℓ^p/n
    rw [mul_add,← mul_div_assoc,← mul_div_assoc,show C*(((d:ℝ)+2)*s^5) = ((d:ℝ)+2)*(C*s^5) by ring]
    exact add_le_add (div_le_div_of_nonneg_right hP₂ (Real.sqrt_nonneg _))
      (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hP (by positivity)) (Nat.cast_nonneg _))
  obtain ⟨hW,hA⟩ := hUpper (n := n) hn
  exact ⟨hW.trans hU,hA.trans hU,h₁⟩

end
end NeuralGeneralization.Agnostic
