import NeuralGeneralization.AgnosticGaussianBoundedGrowing
import NeuralGeneralization.AgnosticGaussianShallowGrowing

/-! Vanishing finite-teacher errors at the paper's likelihood schedules. -/
namespace NeuralGeneralization.Agnostic
open Filter BatchTwoContinuous ConcreteModel
open scoped NNReal

noncomputable section

private theorem log_power_decay_eventually {C : ℝ} (k : ℕ) {b ε : ℝ}
    (hb : 0 < b) (hb₁ : b ≤ 1) (hε : 0 < ε) :
    ∀ᶠ n : ℕ in atTop, C*(rawSampleLog n)^k*(n:ℝ)^(-b) < ε := by
  let A := 6*max C 1/ε
  have hA : 0 < A := div_pos (mul_pos (by norm_num) (zero_lt_one.trans_le (le_max_right _ _))) hε
  filter_upwards [raw_sample_log_eventually_absorbed A hA k (show 0 < b/2 by positivity),
    eventually_ge_atTop (1:ℕ)] with n hn hn₁
  have hn₀ : 0 < n := hn₁
  have hnR : (1:ℝ) ≤ n := by exact_mod_cast hn₁
  have hnP : 0 < (n:ℝ) := zero_lt_one.trans_le hnR
  have hPow : 0 ≤ (rawSampleLog n)^k := pow_nonneg (zero_le_one.trans (raw_sample_log_ge_one n)) _
  have h := hn.trans (raw_sample_rpow_convert hn₀ (by positivity : 0 ≤ b/2) (by linarith : b/2 ≤ 1))
  have he := mul_le_mul_of_nonneg_right h (Real.rpow_nonneg hnP.le (-b))
  rw [mul_assoc (3:ℝ),← Real.rpow_add hnP] at he
  have hR : (n:ℝ)^(b/2 + -b) ≤ 1 := by
    simpa only [Real.rpow_zero] using Real.rpow_le_rpow_of_exponent_le hnR (by linarith : b/2 + -b ≤ 0)
  have h₁ := he.trans (mul_le_mul_of_nonneg_left hR (by norm_num : (0:ℝ) ≤ 3))
  have h₃ : C ≤ A*(ε/6) := by
    have he : A*(ε/6) = max C 1 := by unfold A; field_simp
    rw [he]
    exact le_max_left _ _
  have hh := mul_le_mul_of_nonneg_right
    (mul_le_mul_of_nonneg_right h₃ hPow) (Real.rpow_nonneg hnP.le (-b))
  have hConv : A*(ε/6)*(rawSampleLog n)^k*(n:ℝ)^(-b) =
    (ε/6)*(A*(rawSampleLog n)^k*(n:ℝ)^(-b)) := by ring
  rw [hConv] at hh
  rw [mul_one] at h₁
  exact hh.trans_lt ((mul_le_mul_of_nonneg_left h₁ (by positivity)).trans_lt (by linarith))

theorem gaussian_relu_fixed_teacher_schedule {d : ℕ} {L δ P ε : ℝ}
    (hL : 1 ≤ L) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hP : 0 ≤ P) (hε : 0 < ε) :
    ∀ᶠ n : ℕ in atTop,
      gaussianWidthLambda d n L δ ≤ gaussianUniversalLambda 8 d n ∧
      gaussianUniversalLambda 8 d n ≤ 1 ∧
      128*gaussianUniversalLambda 8 d n*(P+gaussianWidthCutoff d n L+1) < ε := by
  obtain ⟨C,hC,hScale⟩ := gaussian_width_scales_le_log d hL hδ hδ₁
  let A := 128*((d:ℝ)+3)*(P+1000*((d:ℝ)+2)*C+1)
  filter_upwards [gaussian_universal_lambda_eventually_admissible d hL hδ hδ₁ (by decide : 6 ≤ 8),
    log_power_decay_eventually (C := A) 9 (by norm_num : 0 < (1/2:ℝ)) (by norm_num) hε,
    eventually_ge_atTop (1:ℕ)] with n hn hE hn₁
  have hn₀ : 0 < n := hn₁
  have hnP : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  obtain ⟨_,hLo,hHi⟩ := hn
  obtain ⟨_,_,hK⟩ := hScale hn₀
  let s := rawSampleLog n
  have hs : 1 ≤ s := raw_sample_log_ge_one n
  have hP₁ : 0 ≤ P+1 := by positivity
  have hB : P+gaussianWidthCutoff d n L+1 ≤ (P+1000*((d:ℝ)+2)*C+1)*s := by
    have hh := le_mul_of_one_le_right hP₁ hs
    dsimp [s] at hh ⊢
    nlinarith only [hh,hK]
  have hU := gaussian_universal_lambda_upper 8 d hn₀
  have hl : 0 ≤ gaussianUniversalLambda 8 d n := by
    unfold gaussianUniversalLambda
    positivity
  refine ⟨hLo,hHi,?_⟩
  calc
    _ ≤ 128*(((d:ℝ)+3)*s^8/Real.sqrt n)*((P+1000*((d:ℝ)+2)*C+1)*s) := by
      apply mul_le_mul
      · exact mul_le_mul_of_nonneg_left hU (by norm_num)
      · exact hB
      · unfold gaussianWidthCutoff gaussianWidthBase
        have hLog : 0 ≤ Real.log (Real.exp 1*((n:ℝ)+1)*((d:ℝ)+L+1)) :=
          Real.log_nonneg (one_le_mul_of_one_le_of_one_le
            (one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one)
              (by linarith only [Nat.cast_nonneg (α := ℝ) n]))
            (by linarith only [Nat.cast_nonneg (α := ℝ) d,hL]))
        positivity
      · positivity
    _ = A*s^9*(n:ℝ)^(-(1/2):ℝ) := by
      rw [Real.sqrt_eq_rpow,Real.rpow_neg hnP.le]
      dsimp [A]
      ring
    _ < ε := hE

theorem gaussian_bounded_fixed_teacher_schedule {d k : ℕ} (w : Weights d k 0)
    {a : ℝ≥0} {K L δ ε : ℝ} (hK : 0 < K) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hL : 6/δ ≤ L) (hε : 0 < ε) :
    ∀ᶠ n : ℕ in atTop,
      let l := (n:ℝ)^(-(3/4):ℝ)
      let b := gaussianMonotoneSquareScale d n K δ
      256*b ≤ l ∧
        (2*gaussianBoundedCloneConstant a K+2)*l*gaussianBoundedCloneResource n w L+
          137*L*b/l+6/((n:ℝ)+1)^30 < ε := by
  obtain ⟨C,hC,hScale⟩ := gaussian_bounded_fixed_log_scale d hK.le hδ hδ₁ hL
  have hL₁ : 1 ≤ L := (show (1:ℝ) ≤ 6 by norm_num).trans
    ((le_div_self (by norm_num) hδ hδ₁).trans hL)
  let v := Real.exp 1*(shallowReadoutVariation w+1)*(Real.sqrt L+1)
  let e := 1+gaussianBoundedCloneEnergy w+((d:ℝ)+2)*Real.log v
  let A := e+((d:ℝ)+2)
  have hv : 1 ≤ v := one_le_mul_of_one_le_of_one_le
    (one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one)
      (by linarith only [shallow_readout_variation_nonneg w]))
    (by linarith only [Real.sqrt_nonneg L])
  have he : 0 ≤ e := by
    unfold e
    have hEn := (sq_nonneg (shallowReadoutVariation w)).trans (gaussian_bounded_clone_energy_ge_variation w)
    have hLog := Real.log_nonneg hv
    positivity
  let B := 2*gaussianBoundedCloneConstant a K+2
  have hB : 0 ≤ B := by
    unfold B gaussianBoundedCloneConstant
    have hLog := Real.log_nonneg (show 1 ≤ 2*(a:ℝ)+K+1 by linarith only [NNReal.coe_nonneg a,hK])
    linarith only [hLog]
  filter_upwards [log_power_decay_eventually (C := 256*C) 4 (by norm_num : 0 < (1/4:ℝ)) (by norm_num)
      (by norm_num : (0:ℝ) < 1),
    log_power_decay_eventually (C := B*A) 1 (by norm_num : 0 < (3/4:ℝ)) (by norm_num)
      (show 0 < ε/3 by positivity),
    log_power_decay_eventually (C := 137*L*C) 4 (by norm_num : 0 < (1/4:ℝ)) (by norm_num)
      (show 0 < ε/3 by positivity),
    log_power_decay_eventually (C := 6) 0 (by norm_num : 0 < (1:ℝ)) (by norm_num)
      (show 0 < ε/3 by positivity),eventually_ge_atTop (1:ℕ)] with n hSmall hTeach hNoise hTail hn₁
  have hn₀ : 0 < n := hn₁
  have hnP : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  let l := (n:ℝ)^(-(3/4):ℝ)
  let b := gaussianMonotoneSquareScale d n K δ
  let s := rawSampleLog n
  have hs : 1 ≤ s := raw_sample_log_ge_one n
  have hl : 0 < l := Real.rpow_pos_of_pos hnP _
  have hbL := hScale hn₀
  have hR : gaussianBoundedCloneResource n w L ≤ A*s := by
    have hBase : gaussianBoundedCloneBase n w L = v*((n:ℝ)+1) := by
      unfold gaussianBoundedCloneBase v
      ring
    have hLog : Real.log ((n:ℝ)+1) ≤ s := by
      have h := Real.log_le_log (by positivity : 0 < (n:ℝ)+1) (by linarith : (n:ℝ)+1 ≤ (n:ℝ)+2)
      unfold s rawSampleLog
      linarith only [h]
    unfold gaussianBoundedCloneResource
    rw [hBase,Real.log_mul (ne_of_gt (zero_lt_one.trans_le hv)) (by positivity)]
    have h := le_mul_of_one_le_right he hs
    unfold A
    change _ ≤ (e+((d:ℝ)+2))*s
    dsimp [e] at h ⊢
    have hd : 0 ≤ (d:ℝ)+2 := by positivity
    nlinarith only [h,mul_le_mul_of_nonneg_left hLog hd]
  have hRatio : ∀ c : ℝ, c*(C*s^4/(n:ℝ))/l = c*C*s^4*(n:ℝ)^(-(1/4):ℝ) := by
    intro c
    unfold l
    rw [Real.rpow_neg hnP.le,div_inv_eq_mul,div_eq_mul_inv]
    rw [← Real.rpow_neg_one]
    calc
      _ = c*C*s^4*((n:ℝ)^(-1:ℝ)*(n:ℝ)^(3/4:ℝ)) := by ring
      _ = _ := by
        rw [← Real.rpow_add hnP, show (-1:ℝ)+3/4 = -(1/4) by norm_num]
  have hLo : 256*b ≤ l := by
    apply (div_le_one hl).mp
    calc
      256*b/l ≤ 256*(C*s^4/(n:ℝ))/l :=
        div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hbL (by norm_num)) hl.le
      _ = _ := hRatio 256
      _ ≤ 1 := hSmall.le
  have hT : B*l*gaussianBoundedCloneResource n w L < ε/3 := by
    calc
      _ ≤ B*l*(A*s) := mul_le_mul_of_nonneg_left hR (mul_nonneg hB hl.le)
      _ = B*A*s^1*(n:ℝ)^(-(3/4):ℝ) := by unfold l; ring
      _ < ε/3 := hTeach
  have hN : 137*L*b/l < ε/3 := by
    calc
      _ ≤ 137*L*(C*s^4/(n:ℝ))/l :=
        div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hbL (by positivity)) hl.le
      _ = _ := hRatio (137*L)
      _ < ε/3 := hNoise
  have ht : 6/((n:ℝ)+1)^30 < ε/3 := by
    have hnR : 1 ≤ (n:ℝ) := by exact_mod_cast hn₁
    have hPow : (n:ℝ) ≤ ((n:ℝ)+1)^30 :=
      (by linarith : (n:ℝ) ≤ (n:ℝ)+1).trans (le_self_pow₀ (by linarith) (by decide))
    have h := div_le_div_of_nonneg_left (by norm_num : (0:ℝ) ≤ 6) hnP hPow
    have heq : 6/(n:ℝ) = 6*s^0*(n:ℝ)^(-(1:ℝ)) := by rw [Real.rpow_neg_one,pow_zero,mul_one,div_eq_mul_inv]
    exact h.trans_lt (heq ▸ hTail)
  change 256*b ≤ l ∧ B*l*gaussianBoundedCloneResource n w L+137*L*b/l+6/((n:ℝ)+1)^30 < ε
  exact ⟨hLo,by linarith only [hT,hN,ht]⟩

end
end NeuralGeneralization.Agnostic
