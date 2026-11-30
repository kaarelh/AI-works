import NeuralGeneralization.AgnosticAdaptiveBallMain

/-! Explicit polynomial and logarithmic factors in the shallow
path-variation bound, and its sufficient sample inequality. -/

namespace NeuralGeneralization.Agnostic
open scoped NNReal
noncomputable section

theorem ball_path_degrees_additive {d : ℕ} (hd : 0 < d) :
    ballPathDegreesBudget d ≤ Real.sqrt d+1 := by
  have h : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hs : 1 ≤ Real.sqrt d := by simpa using Real.sqrt_le_sqrt h
  have ht : 0 < Real.sqrt d := zero_lt_one.trans_le hs
  unfold ballPathDegreesBudget
  apply (div_le_iff₀ ht).2
  rw [add_mul,← pow_two,Real.sq_sqrt (Nat.cast_nonneg d),one_mul]
  linarith only [hs]

def ballPathCapacityLogFactor (d n : ℕ) (δ : ℝ) : ℝ :=
  let J := adaptiveStatShellCount 2 n (ballPathPriorRiskBudget d) 1 (ballPathDegreesBudget d)
  max 1 (32768*((Nat.clog 2 (n+n):ℝ)+1)^2+
    2048*Real.sqrt (squareLossShellConfidence n J δ)+4*Real.sqrt (8*Real.log 2))

theorem ball_path_capacity_factor {d n : ℕ} (hn : 0 < n) (δ : ℝ) :
    adaptiveStatCoefficient 2 n (ballPathPriorRiskBudget d) 1 (ballPathDegreesBudget d) 1 δ =
      ballPathCapacityLogFactor d n δ / Real.sqrt n := by
  unfold adaptiveStatCoefficient adaptiveStatDeviation squareLossDeviation squareLossComplexityRadius
    ballPathCapacityLogFactor
  norm_num
  rw [← one_div,← max_div_div_right (Real.sqrt_pos.2 (Nat.cast_pos.mpr hn)).le]
  congr 1
  ring

def ballPathBudgetLogFactor (d n : ℕ) (P δ : ℝ) : ℝ :=
  let D₀ := ballPathDegreesBudget d
  let V := ballPathShrinkDenominator n P D₀
  let Z := adaptiveRiskBudget 2 1*adaptiveMomentBudget 2 D₀*(n:ℝ)^4
  (9+4*Real.log V+3*Real.log 2+4*Real.log Z)*max 1 (Real.log (2/δ))

theorem ball_path_budget_factor {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    {P : ℝ} (hP : 0 ≤ P) (δ : ℝ) :
    ballPathPopulationResource d n P δ ≤ (P+Real.sqrt d+1)*ballPathBudgetLogFactor d n P δ := by
  let D₀ := ballPathDegreesBudget d
  let V := ballPathShrinkDenominator n P D₀
  let Z := adaptiveRiskBudget 2 1*adaptiveMomentBudget 2 D₀*(n:ℝ)^4
  let T := P+Real.sqrt (d:ℝ)+1
  have hT : 1 ≤ T := by unfold T; linarith only [hP,Real.sqrt_nonneg (d:ℝ)]
  have hT₀ : 0 ≤ T := zero_le_one.trans hT
  have hD₀ : 0 ≤ D₀ := by unfold D₀ ballPathDegreesBudget; positivity
  have hD : D₀ ≤ T := (ball_path_degrees_additive hd).trans (by unfold T; linarith only [hP])
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hV : 1 ≤ V := by
    unfold V ballPathShrinkDenominator
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (by norm_num) (one_le_pow₀ (by linarith only [hP])))
        (by linarith only [hD₀])) hn₁
  have hZ : 1 ≤ Z := by
    unfold Z adaptiveRiskBudget adaptiveMomentBudget
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num)
      (by linarith only [sq_nonneg (2*D₀+4*((2:ℕ):ℝ))])) (one_le_pow₀ hn₁)
  have h₂ := Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)
  have ht : 0 ≤ max 1 (Real.log (2/δ)) := zero_le_one.trans (le_max_left _ _)
  change (2*(1+2*P+2*D₀*Real.log V)+(2*D₀*Real.log 2+4*Real.log Z+1)+1+
    (1/8+D₀*Real.log 2/4))*max 1 (Real.log (2/δ)) ≤
      T*((9+4*Real.log V+3*Real.log 2+4*Real.log Z)*max 1 (Real.log (2/δ)))
  rw [← mul_assoc]
  apply mul_le_mul_of_nonneg_right _ ht
  have hBase : 4*P+33/8 ≤ 9*T := by
    unfold T
    linarith only [hP,Real.sqrt_nonneg (d:ℝ)]
  have hTV := mul_le_mul_of_nonneg_right hD (Real.log_nonneg hV)
  have hTZ := mul_le_mul_of_nonneg_right hT (Real.log_nonneg hZ)
  have hT₂ := mul_le_mul_of_nonneg_right hD h₂
  nlinarith only [hBase,hTV,hTZ,hT₂,mul_nonneg hT₀ h₂]

/-- A sufficient sample inequality with the logarithmic factors evaluated
at the sample size. The quadratic resource enters both risk terms. -/
theorem ball_path_oracle_excess_bound {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    {P R ε : ℝ} (hP : 0 ≤ P) (hR : 0 ≤ R) (hε : 0 < ε) (δ : ℝ) :
    let C := 8+17*adaptiveDeepConstant 2
    let F := ballPathBudgetLogFactor d n P δ*ballPathCapacityLogFactor d n (δ/2)
    let T := P+Real.sqrt d+1
    let B := ballPathPopulationResource d n P δ
    let a := adaptiveStatCoefficient 2 n (ballPathPriorRiskBudget d) 1 (ballPathDegreesBudget d) 1 (δ/2)
    (T*F)^2*(9*C^2*R/ε^2+3*C/ε)+3/ε ≤ (n:ℝ) →
      C*(B*Real.sqrt R*a+B^2*a^2)+((n:ℝ)^4)⁻¹ ≤ ε := by
  intro C F T B a hN
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hC : 0 ≤ C := by unfold C adaptiveDeepConstant; positivity
  have hB : 0 ≤ B := by
    have hP' := ball_path_comparison_cost_lower (d := d) hn hP
    have hD : 0 ≤ ballPathDegreesBudget d := by unfold ballPathDegreesBudget; positivity
    have hK := adaptive_cutoff_pos (r := 2) (V := 1) hn hD
    have hc : 0 ≤ adaptiveCertificateCost (ballPathDegreesBudget d) := by
      unfold adaptiveCertificateCost
      positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
    unfold B ballPathPopulationResource
    exact mul_nonneg (by linarith only [hP',hP,hK,hc]) (zero_le_one.trans (le_max_left _ _))
  have hA : 0 ≤ a := (inv_nonneg.mpr (Real.sqrt_nonneg _)).trans (le_max_left _ _)
  let X := T*F
  let Y := X/Real.sqrt n
  have hM : B*a ≤ Y := by
    have h := ball_path_capacity_factor (d := d) hn (δ/2)
    change a = _ at h
    have hh := mul_le_mul_of_nonneg_right (ball_path_budget_factor hd hn hP δ) hA
    change B*a ≤ T*ballPathBudgetLogFactor d n P δ*a at hh
    apply hh.trans_eq
    rw [h]
    unfold Y X F
    ring
  have hY : 0 ≤ Y := (mul_nonneg hB hA).trans hM
  have hLin := mul_le_mul_of_nonneg_left hM (Real.sqrt_nonneg R)
  have hSq := pow_le_pow_left₀ (mul_nonneg hB hA) hM 2
  have hErr : C*(B*Real.sqrt R*a+B^2*a^2) ≤ C*Y*Real.sqrt R+C*Y^2 := by
    rw [mul_pow] at hSq
    have h := mul_le_mul_of_nonneg_left (add_le_add hLin hSq) hC
    nlinarith only [h]
  have h1 : X^2*(9*C^2*R/ε^2) ≤ (n:ℝ) := by
    unfold X
    have hx : 0 ≤ (T*F)^2*(3*C/ε) := by positivity
    nlinarith only [hN,hx,show 0 ≤ 3/ε by positivity]
  have h2 : X^2*(3*C/ε) ≤ (n:ℝ) := by
    unfold X
    have hx : 0 ≤ (T*F)^2*(9*C^2*R/ε^2) := by positivity
    nlinarith only [hN,hx,show 0 ≤ 3/ε by positivity]
  have h3 : 3/ε ≤ (n:ℝ) := by
    have hx : 0 ≤ (T*F)^2*(9*C^2*R/ε^2+3*C/ε) := by positivity
    linarith only [hN,hx]
  have hFirst : C*Y*Real.sqrt R ≤ ε/3 := by
    apply (sq_le_sq₀ (by positivity) (by positivity)).mp
    rw [mul_pow,mul_pow,Real.sq_sqrt hR,show Y^2 = X^2/(n:ℝ) by
      unfold Y; rw [div_pow,Real.sq_sqrt hnR.le]]
    rw [show C^2*(X^2/(n:ℝ))*R = (C^2*X^2*R)/(n:ℝ) by ring]
    apply (div_le_iff₀ hnR).2
    have hb := (div_le_iff₀ (sq_pos_of_pos hε)).mp (show (X^2*(9*C^2*R))/ε^2 ≤ n by simpa [mul_div_assoc] using h1)
    rw [div_pow]
    nlinarith only [hb]
  have hSecond : C*Y^2 ≤ ε/3 := by
    unfold Y
    rw [div_pow,Real.sq_sqrt hnR.le,← mul_div_assoc]
    apply (div_le_iff₀ hnR).2
    have hb := (div_le_iff₀ hε).mp (show (X^2*(3*C))/ε ≤ n by simpa [mul_div_assoc] using h2)
    nlinarith only [hb]
  have hThird : ((n:ℝ)^4)⁻¹ ≤ ε/3 := by
    have hN₁ : (n:ℝ) ≤ (n:ℝ)^4 := by
      simpa only [pow_one] using (pow_le_pow_right₀ hn₁ (show 1 ≤ (4:ℕ) by decide))
    apply (inv_anti₀ hnR hN₁).trans
    have ht := (div_le_iff₀ hε).mp h3
    rw [← one_div]
    exact (div_le_div_iff₀ hnR (show 0 < (3:ℝ) by norm_num)).2 (by nlinarith only [ht])
  linarith only [hFirst,hSecond,hThird,hErr]

end
end NeuralGeneralization.Agnostic
