import NeuralGeneralization.AgnosticGaussianLocalizedLocal
import NeuralGeneralization.AgnosticAllScaleTail

/-! The displayed logarithmic calibration dominates the size of every
dictionary and the weighted prior tail, with constants depending only
on the depth. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6100000

def gaussianWidthTailCoefficient (c : ℝ) (n : ℕ) (δ : ℝ) : ℝ :=
  c*Real.log (c*(n:ℝ)/δ)

def gaussianWidthCalibrationCoefficient (c : ℝ) (d r n : ℕ) (δ : ℝ) : ℝ :=
  c*((d:ℝ)+1)^2*(Real.log (c*(n:ℝ)*((d:ℝ)+1)/δ))^(12*(r+1)+30)/(n:ℝ)

def gaussianWidthMinimumConstant (r : ℕ) : ℝ :=
  max 16 (max (Real.exp 1) (max (allScaleTailConstant (3*r+1) 2 32)
    (4*(gaussianLocalizedGridLogFactor 0 r 5+gaussianProgramEntropyConstant r/Real.log 2)*
      gaussianLocalizedAccuracyDenominator r 5^gaussianLocalizedQ r*32^gaussianLocalizedE r*1024^2)))

theorem gaussian_width_grid_log_growth (d r : ℕ) :
    gaussianLocalizedGridLogFactor d r 5 ≤
      (gaussianLocalizedGridLogFactor 0 r 5+gaussianProgramEntropyConstant r/Real.log 2)*((d:ℝ)+1)^2 := by
  let D := (d:ℝ)+1
  let G := gaussianLocalizedGridLogArgument 0 r 5
  let C := gaussianProgramEntropyConstant r
  let J := Real.log (32*5*allScaleFinestIndexMultiplier 5)/Real.log 2+3
  let L := Real.log 2
  have hD : 1 ≤ D := by unfold D; exact le_add_of_nonneg_left (Nat.cast_nonneg _)
  have hC : 0 ≤ C := by unfold C gaussianProgramEntropyConstant; positivity
  have hG : 1 ≤ G := (gaussian_localized_grid_factors 0 r (by norm_num)).1
  have hL : 0 < L := Real.log_pos (by norm_num)
  have hJ : 0 ≤ J := by
    have h : 1 ≤ 32*5*allScaleFinestIndexMultiplier 5 := by
      have hA := allScaleFinestIndexMultiplier_lower 5
      linarith only [hA]
    unfold J
    positivity [Real.log_nonneg h,Real.log_pos (by norm_num : (1:ℝ) < 2)]
  have hG' : gaussianLocalizedGridLogArgument d r 5 = D*G := by
    unfold D G gaussianLocalizedGridLogArgument
    push_cast
    ring
  have hEq₀ : gaussianLocalizedGridLogFactor 0 r 5 = C*(Real.log G/L+4)+J := by
    unfold gaussianLocalizedGridLogFactor
    norm_num [C,G,L,J]
  have hEq : gaussianLocalizedGridLogFactor d r 5 =
      C*D*(Real.log G/L+4)+C*D*(Real.log D/L)+J := by
    unfold gaussianLocalizedGridLogFactor
    change C*D*(Real.log (gaussianLocalizedGridLogArgument d r 5)/L+4)+J = _
    rw [hG',Real.log_mul (zero_lt_one.trans_le hD).ne' (zero_lt_one.trans_le hG).ne',add_div]
    ring
  have hD₂ : D ≤ D^2 := by rw [pow_two]; exact le_mul_of_one_le_left (by positivity) hD
  have hLogD : Real.log D ≤ D :=
    (Real.log_le_sub_one_of_pos (zero_lt_one.trans_le hD)).trans (sub_le_self _ zero_le_one)
  have hLogG : 0 ≤ Real.log G/L+4 := by positivity [Real.log_nonneg hG]
  rw [hEq,hEq₀]
  calc
    _ ≤ C*(Real.log G/L+4)*D^2+C*D*(D/L)+J*D^2 := by
      apply add_le_add
      · apply add_le_add
        · rw [mul_right_comm C]
          exact mul_le_mul_of_nonneg_left hD₂ (mul_nonneg hC hLogG)
        · exact mul_le_mul_of_nonneg_left (div_le_div_of_nonneg_right hLogD hL.le) (by positivity)
      · exact le_mul_of_one_le_right hJ (one_le_pow₀ hD)
    _ = _ := by ring

theorem gaussian_width_calibration_constants {c δ : ℝ} {d r n : ℕ}
    (hc : gaussianWidthMinimumConstant r ≤ c) (hn : 0 < n) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    (n:ℝ)⁻¹ ≤ gaussianWidthCalibrationCoefficient c d r n δ ∧
    gaussianLocalizedStatisticalCoefficient d r n 5 δ ≤ gaussianWidthCalibrationCoefficient c d r n δ ∧
    allScaleTailCutoff (3*r+1) n 2 32 ≤ gaussianWidthTailCoefficient c n δ := by
  let D := (d:ℝ)+1
  let N := (n:ℝ)
  let C₀ := allScaleTailConstant (3*r+1) 2 32
  let B := Real.log (c*N/δ)
  let A := Real.log (c*N*D/δ)
  let β := 12*(r+1)+30
  let F := gaussianLocalizedGridLogFactor 0 r 5+gaussianProgramEntropyConstant r/Real.log 2
  let T := gaussianLocalizedAccuracyDenominator r 5^gaussianLocalizedQ r*32^gaussianLocalizedE r*1024^2
  have hD : 1 ≤ D := by unfold D; exact le_add_of_nonneg_left (Nat.cast_nonneg _)
  have hN : 1 ≤ N := by change (1:ℝ) ≤ (n:ℝ); exact_mod_cast hn
  have hN₀ : 0 < N := zero_lt_one.trans_le hN
  have hc₁ : 16 ≤ c := (le_max_left _ _).trans hc
  have hc₀ : 0 < c := (by norm_num : (0:ℝ) < 16).trans_le hc₁
  have hExp : Real.exp 1 ≤ c := (le_max_left _ _).trans ((le_max_right _ _).trans hc)
  have hC₀ : C₀ ≤ c := (le_max_left _ _).trans ((le_max_right _ _).trans ((le_max_right _ _).trans hc))
  have hCpos : 0 < C₀ := by unfold C₀ allScaleTailConstant; positivity
  have hCoef : 4*F*T ≤ c := by
    have hEq : 4*F*T = 4*F*gaussianLocalizedAccuracyDenominator r 5^gaussianLocalizedQ r*
      32^gaussianLocalizedE r*1024^2 := by unfold T; ring
    rw [hEq]
    exact (le_max_right _ _).trans ((le_max_right _ _).trans ((le_max_right _ _).trans hc))
  have hLogc : 1 ≤ Real.log c := (Real.le_log_iff_exp_le hc₀).2 hExp
  have hArg : c ≤ c*N/δ := (le_div_iff₀ hδ).2
    ((mul_le_of_le_one_right hc₀.le hδ₁).trans (le_mul_of_one_le_right hc₀.le hN))
  have hB : 1 ≤ B := hLogc.trans (Real.log_le_log hc₀ hArg)
  have hBA : B ≤ A := Real.log_le_log (by positivity)
    (div_le_div_of_nonneg_right (le_mul_of_one_le_right (by positivity) hD) hδ.le)
  have hA : 1 ≤ A := hB.trans hBA
  have hP : A ≤ A^β := by
    nth_rw 1 [← pow_one A]
    exact pow_le_pow_right₀ hA (by unfold β; omega)
  have hNpow : 1 ≤ c*D^2*A^β :=
    one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by linarith only [hc₁])
      (one_le_pow₀ hD)) (one_le_pow₀ hA)
  refine ⟨?_,?_,?_⟩
  · change N⁻¹ ≤ c*D^2*A^β/N
    rw [inv_eq_one_div]
    exact div_le_div_of_nonneg_right hNpow hN₀.le
  · let L := Real.log (2*N/δ)
    have hL : 0 ≤ L := (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)).trans (sample_log_lower hN hδ hδ₁)
    have hLA : L ≤ A := (Real.log_le_log (by positivity)
      (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right (show (2:ℝ) ≤ c by linarith only [hc₁]) hN₀.le) hδ.le)).trans hBA
    have hT : 0 ≤ T := by
      unfold T gaussianLocalizedAccuracyDenominator
      have hD₀ := allScaleAccuracyDenominator_lower 5
      have hA₀ := gaussian_localized_accuracy_scale_lower r
      positivity
    have hGrowth := gaussian_width_grid_log_growth d r
    have hLeft : 4*gaussianLocalizedGridLogFactor d r 5*T ≤ c*D^2 := by
      have h := mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right hGrowth hT)
        (by norm_num : (0:ℝ) ≤ 4)
      change 4*(gaussianLocalizedGridLogFactor d r 5*T) ≤ 4*((F*D^2)*T) at h
      rw [← mul_assoc] at h
      exact (h.trans_eq (by ring)).trans (mul_le_mul_of_nonneg_right hCoef (sq_nonneg _))
    have h := mul_le_mul hLeft (hLA.trans hP) hL (show 0 ≤ c*D^2 by positivity)
    unfold gaussianLocalizedStatisticalCoefficient gaussianLocalizedGridBudget
    change 4*gaussianLocalizedGridLogFactor d r 5*L/N*
      gaussianLocalizedAccuracyDenominator r 5^gaussianLocalizedQ r*32^gaussianLocalizedE r*1024^2 ≤ c*D^2*A^β/N
    calc
      _ = (4*gaussianLocalizedGridLogFactor d r 5*T*L)/N := by unfold T; ring
      _ ≤ _ := div_le_div_of_nonneg_right h hN₀.le
  · have hLogN : Real.log N ≤ B := Real.log_le_log hN₀ ((le_div_iff₀ hδ).2
      ((mul_le_of_le_one_right hN₀.le hδ₁).trans
        (le_mul_of_one_le_left hN₀.le (by linarith only [hc₁]))))
    have hLogC : Real.log C₀ ≤ B := (Real.log_le_log hCpos hC₀).trans (Real.log_le_log hc₀ hArg)
    change max 16 (4*Real.log (C₀*N^3)) ≤ c*B
    apply max_le
    · exact hc₁.trans (le_mul_of_one_le_right hc₀.le hB)
    · rw [Real.log_mul hCpos.ne' (pow_ne_zero _ hN₀.ne'),Real.log_pow]
      have h := mul_le_mul_of_nonneg_right hc₁ (zero_le_one.trans hB)
      norm_num at *
      linarith only [h,hLogN,hLogC]

end
end NeuralGeneralization.Agnostic
