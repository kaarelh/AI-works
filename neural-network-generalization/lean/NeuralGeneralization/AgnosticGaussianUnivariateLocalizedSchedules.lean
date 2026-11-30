import NeuralGeneralization.AgnosticGaussianUnivariateLocalizedRates

/-! Declared-budget and coefficient-one universal likelihood schedules
for the localized Gaussian ReLU comparison. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 12000000

theorem shallow_gaussian_relu_univariate_localized_budget
    {n C : ℕ} (hn : 16 ≤ n) (hC : C ≤ n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ)
    let e := gaussianLocalizedReluBudgetRate n ((C:ℝ)+1)
    let r := e/((C:ℝ)+1)
    let l := r^2
    let A := e
    let η := gaussianLocalizedReluTolerance p q*e
    e ≤ 1 → 2 ≤ (n:ℝ)*η^2/t →
    16*univariateMultiplierConstant p q*t ≤ (n:ℝ)^(1/2:ℝ) →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ gaussianUnivariateWidthRisk D C+
            (gaussianLocalizedReluRateConstant p q+1)*t^5*A := by
  intro t e r l A η he₁ hDesign hSample
  have hn₀ : 0 < n := by omega
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hc : 1 ≤ (C:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) C]
  obtain ⟨he,hr,hr₁,hFloor,heA,hComp,hPostE,hTeacher,hNoise,hParam⟩ := gaussian_localized_relu_budget_balance hn₁ hc he₁
  have hR := (gaussian_univariate_width_risk_bounds D C).1
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_relu_univariate_localized_rate_from_balances hn hC D hρ hY hδ hδ₁
    (Or.inl rfl) hR he he₁ hr hr₁ hDesign hFloor hSample hComp hPostE hTeacher hNoise hParam
  have ht : 1 ≤ t := (interval_failure_parameter hn₀ hδ hδ₁).1
  have hA : 0 ≤ A := he.le.trans heA
  have hE' : (e/2)*(gaussianUnivariateWidthRisk D C) ≤ t^5*A := by
    have h := mul_le_mul_of_nonneg_left (gaussian_width_risk_le_one_for_unit_labels D hY C)
      (show 0 ≤ e/2 by positivity)
    have h' : (e/2)*1 ≤ e := by linarith only [he.le]
    exact ((h.trans h').trans heA).trans (le_mul_of_one_le_left hA (one_le_pow₀ ht))
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N hN ν hν hν₁ f π
  obtain ⟨hRaw,hPost⟩ := hGood S hS hN hν hν₁
  refine ⟨hRaw,hPost.trans ?_⟩
  change gaussianUnivariateWidthRisk D C+(e/2)*(gaussianUnivariateWidthRisk D C-0)+
    gaussianLocalizedReluRateConstant p q*t^5*A ≤ _
  rw [sub_zero,show (gaussianLocalizedReluRateConstant p q+1)*t^5*A =
    gaussianLocalizedReluRateConstant p q*t^5*A+t^5*A by ring]
  linarith only [hE']

theorem shallow_gaussian_relu_univariate_localized_universal
    {n C : ℕ} (hn : 16 ≤ n) (hC : C ≤ n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ)
    let e := (n:ℝ)^(-3/10:ℝ)
    let r := e
    let l := r^2
    let A := gaussianLocalizedReluUniversalRate n ((C:ℝ)+1)
    let η := gaussianLocalizedReluTolerance p q*e
    2 ≤ (n:ℝ)*η^2/t →
    16*univariateMultiplierConstant p q*t ≤ (n:ℝ)^(1/2:ℝ) →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ gaussianUnivariateWidthRisk D C+
            (gaussianLocalizedReluRateConstant p q+1)*t^5*A := by
  intro t e r l A η hDesign hSample
  have hn₀ : 0 < n := by omega
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hc : 1 ≤ (C:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) C]
  obtain ⟨he,hr,hr₁,hFloor,heA,hComp,hPostE,hTeacher,hNoise,hParam⟩ := gaussian_localized_relu_universal_balance hn₁ hc
  change 0 < e at he
  have he₁ : e ≤ 1 := hr₁
  have hR := (gaussian_univariate_width_risk_bounds D C).1
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_relu_univariate_localized_rate_from_balances hn hC D hρ hY hδ hδ₁
    (Or.inl rfl) hR he he₁ hr hr₁ hDesign hFloor hSample hComp hPostE hTeacher hNoise hParam
  have ht : 1 ≤ t := (interval_failure_parameter hn₀ hδ hδ₁).1
  have hA : 0 ≤ A := he.le.trans heA
  have hE' : (e/2)*(gaussianUnivariateWidthRisk D C) ≤ t^5*A := by
    have h := mul_le_mul_of_nonneg_left (gaussian_width_risk_le_one_for_unit_labels D hY C)
      (show 0 ≤ e/2 by positivity)
    have h' : (e/2)*1 ≤ e := by linarith only [he.le]
    exact ((h.trans h').trans heA).trans (le_mul_of_one_le_left hA (one_le_pow₀ ht))
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N hN ν hν hν₁ f π
  obtain ⟨hRaw,hPost⟩ := hGood S hS hN hν hν₁
  refine ⟨hRaw,hPost.trans ?_⟩
  change gaussianUnivariateWidthRisk D C+(e/2)*(gaussianUnivariateWidthRisk D C-0)+
    gaussianLocalizedReluRateConstant p q*t^5*A ≤ _
  rw [sub_zero,show (gaussianLocalizedReluRateConstant p q+1)*t^5*A =
    gaussianLocalizedReluRateConstant p q*t^5*A+t^5*A by ring]
  linarith only [hE']

end
end NeuralGeneralization.Agnostic
