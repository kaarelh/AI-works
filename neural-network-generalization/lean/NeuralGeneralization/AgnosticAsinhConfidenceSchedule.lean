import NeuralGeneralization.AgnosticAsinhWidthExpectedComparison

/-! A fixed-architecture confidence schedule for polynomially small
failure probabilities and a marginal exponential-square label moment. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8500000

def rawAsinhConfidenceRange (K : ℝ) (n : ℕ) (δ : ℝ) : ℝ :=
  max 1 (K*Real.sqrt (12*Real.log (((n:ℝ)+2)/δ)))

def rawAsinhConfidenceScale (K q : ℝ) : ℝ :=
  rawAsinhScale (K*Real.sqrt (1+q))

def rawAsinhConfidenceTemperature (K q : ℝ) (n : ℕ) (η : ℝ) : ℝ :=
  rawAsinhTemperature (rawAsinhConfidenceScale K q) n/η

theorem raw_asinh_confidence_label_exponents {K δ : ℝ} (hK : 0 < K) {n : ℕ}
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1/2) :
    let B := rawAsinhConfidenceRange K n δ
    Real.exp (-B^2/(2*K^2)) ≤ ((n:ℝ)+2)⁻¹^6 ∧
      2*(n:ℝ)*Real.exp (-B^2/K^2) ≤ δ/3 := by
  intro B
  let x := (n:ℝ)+2
  let a := Real.log (x/δ)
  have hx₂ : 2 ≤ x := by unfold x; linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hx : 0 < x := by linarith only [hx₂]
  have ha : 0 ≤ a := Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hx₂,hδ₁]))
  have hB : K^2*(12*a) ≤ B^2 := by
    have h := pow_le_pow_left₀ (by positivity : 0 ≤ K*Real.sqrt (12*a))
      (le_max_right 1 (K*Real.sqrt (12*a))) 2
    rw [mul_pow,Real.sq_sqrt (by positivity)] at h
    exact h
  have hE (m : ℕ) (hm : (m:ℝ) ≤ 12) :
      Real.exp (-B^2/K^2) ≤ (δ/x)^m := by
    have hA : (m:ℝ)*a ≤ B^2/K^2 := by
      apply (le_div_iff₀ (sq_pos_of_pos hK)).mpr
      have h := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right hm ha) (sq_nonneg K)
      nlinarith only [h,hB]
    have hExp : Real.exp (-B^2/K^2) ≤ Real.exp (-((m:ℝ)*a)) := by
      apply Real.exp_le_exp.mpr
      rw [neg_div,neg_le_neg_iff]
      exact hA
    rw [Real.exp_neg,Real.exp_nat_mul,show Real.exp a = x/δ from Real.exp_log (div_pos hx hδ),
      ← inv_pow,inv_div] at hExp
    exact hExp
  have h₆ : Real.exp (-B^2/(2*K^2)) ≤ (δ/x)^6 := by
    have h : (6:ℝ)*a ≤ B^2/(2*K^2) := by
      apply (le_div_iff₀ (by positivity : 0 < 2*K^2)).mpr
      nlinarith only [hB]
    have hExp : Real.exp (-B^2/(2*K^2)) ≤ Real.exp (-(6*a)) := by
      apply Real.exp_le_exp.mpr
      rw [neg_div,neg_le_neg_iff]
      exact h
    rw [Real.exp_neg,← show ((6:ℕ):ℝ) = 6 by norm_num,
      Real.exp_nat_mul,show Real.exp a = x/δ from Real.exp_log (div_pos hx hδ),← inv_pow,inv_div] at hExp
    exact hExp
  refine ⟨h₆.trans (pow_le_pow_left₀ (by positivity) ?_ 6),?_⟩
  · rw [← one_div]
    exact div_le_div_of_nonneg_right (by linarith only [hδ₁]) hx.le
  · apply (mul_le_mul_of_nonneg_left (hE 2 (by norm_num)) (by positivity)).trans
    have hn : 0 ≤ (n:ℝ) := Nat.cast_nonneg _
    have hSq : 3*(n:ℝ) ≤ x^2 := by unfold x; nlinarith only [hn,sq_nonneg (n:ℝ)]
    have hh := mul_le_mul_of_nonneg_right hδ₁ (show 0 ≤ (n:ℝ)*δ by positivity)
    rw [div_pow,← mul_div_assoc]
    apply (div_le_iff₀ (sq_pos_of_pos hx)).mpr
    nlinarith only [hh,mul_le_mul_of_nonneg_right hSq hδ.le]

theorem raw_asinh_confidence_range_bound {K q : ℝ} (hK : 0 < K) (hq : 0 ≤ q)
    {n : ℕ} (hn : 0 < n) {δ : ℝ} (hδ : 0 < δ)
    (hδ₁ : δ ≤ 1/2) (hδn : (n:ℝ)^(-q) ≤ δ) :
    let B := rawAsinhConfidenceRange K n δ
    let K' := K*Real.sqrt (1+q)
    1 ≤ B ∧ B ≤ rawWidthLabelRange K' n := by
  intro B K'
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hLog : 0 ≤ Real.log ((n:ℝ)+2) := Real.log_nonneg (by linarith only [hn₁])
  have hδL := Real.log_le_log (Real.rpow_pos_of_pos hn₀ _) hδn
  rw [Real.log_rpow hn₀] at hδL
  let a := Real.log (((n:ℝ)+2)/δ)
  have ha₀ : 0 ≤ a := Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hδ₁,hn₁]))
  have ha : a ≤ (1+q)*Real.log ((n:ℝ)+2) := by
    unfold a
    rw [Real.log_div (by positivity) hδ.ne']
    have h := mul_le_mul_of_nonneg_left (Real.log_le_log hn₀ (by linarith : (n:ℝ) ≤ (n:ℝ)+2)) hq
    nlinarith only [h,hδL]
  have hK' : 0 < K' := by unfold K'; positivity
  have hBound : K*Real.sqrt (12*a) ≤ K'*Real.sqrt (20*Real.log ((n:ℝ)+2)) := by
    apply (sq_le_sq₀ (by positivity) (by positivity)).mp
    rw [mul_pow,mul_pow,Real.sq_sqrt (by positivity : 0 ≤ 12*a),
      Real.sq_sqrt (by positivity : 0 ≤ 20*Real.log ((n:ℝ)+2))]
    have hEq : K'^2 = K^2*(1+q) := by unfold K'; rw [mul_pow,Real.sq_sqrt (by positivity)]
    rw [hEq]
    have h := mul_le_mul_of_nonneg_left ha (show 0 ≤ 12*K^2 by positivity)
    nlinarith only [h,mul_nonneg (show 0 ≤ K^2*(1+q) by positivity) hLog]
  refine ⟨le_max_left _ _,?_⟩
  unfold B rawAsinhConfidenceRange rawWidthLabelRange
  exact max_le_max le_rfl hBound

theorem raw_asinh_confidence_schedule {K q : ℝ} (hK : 0 < K) (hq : 0 ≤ q)
    {n : ℕ} (hn : 0 < n) {δ η : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1/2)
    (hδn : (n:ℝ)^(-q) ≤ δ) (hη : 0 < η) (hη₁ : η ≤ 1/2) :
    let B := rawAsinhConfidenceRange K n δ
    let A := rawAsinhConfidenceScale K q
    let M := rawAsinhCutoff A n
    let T := rawAsinhConfidenceTemperature K q n η
    1 ≤ B ∧ 1536 ≤ A ∧ 4*B ≤ M ∧ M ≤ 2*A*((n:ℝ)+1) ∧ 0 < T ∧
      rawAsinhVarianceBound+B^2 ≤ T ∧ 2*(M+3*B)^2 ≤ (η/8)*T := by
  intro B A M T
  let K' := K*Real.sqrt (1+q)
  have hK' : 0 < K' := by unfold K'; positivity
  obtain ⟨hB,hB'⟩ := raw_asinh_confidence_range_bound hK hq hn hδ hδ₁ hδn
  have hFit := (mul_le_mul_of_nonneg_left hB' (by norm_num : (0:ℝ) ≤ 4)).trans (raw_asinh_width_fits hK' n)
  change 4*B ≤ M at hFit
  obtain ⟨hA,hM,hTemp,_,_,_,hMV⟩ := raw_asinh_schedule_bounds hK' n
  have hA' : 0 ≤ A := by change 0 ≤ rawAsinhScale K'; linarith only [hA]
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hTV : rawAsinhVarianceBound ≤ M := by
    have hV : rawAsinhVarianceBound ≤ A := by
      change rawAsinhVarianceBound ≤ rawAsinhScale K'
      unfold rawAsinhScale
      nlinarith only [hK',sq_nonneg K']
    exact hV.trans (le_mul_of_one_le_right hA' (raw_sample_log_ge_one n))
  have hB₀ : 0 ≤ B := zero_le_one.trans hB
  have hB₁ : B ≤ M := by linarith only [hFit,hB₀]
  have hB₂ : B^2 ≤ M^2 := pow_le_pow_left₀ hB₀ hB₁ 2
  have hT : 0 < T := div_pos hTemp hη
  have hTT : 256*M^2 ≤ T := by
    change 256*M^2 ≤ 256*M^2/η
    exact le_div_self (by positivity) hη (by linarith only [hη₁])
  refine ⟨hB,hA,hFit,hMV,hT,?_,?_⟩
  · have h : M ≤ M^2 := le_self_pow₀ (show 1 ≤ M from hM) (by decide : (2:ℕ) ≠ 0)
    linarith only [hTV,hB₂,h,hTT,sq_nonneg M]
  · have h := pow_le_pow_left₀ (show 0 ≤ M+3*B by positivity)
      (show M+3*B ≤ 2*M by linarith only [hFit,hB₀]) 2
    have hEq : (η/8)*T = 32*M^2 := by
      change (η/8)*(256*M^2/η) = _
      field_simp
      ring
    rw [hEq]
    nlinarith only [h,sq_nonneg M]

end
end NeuralGeneralization.Agnostic
