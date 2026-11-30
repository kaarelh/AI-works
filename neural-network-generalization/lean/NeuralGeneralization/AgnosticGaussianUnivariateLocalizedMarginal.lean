import NeuralGeneralization.AgnosticGaussianUnivariateLabelTransfer
import NeuralGeneralization.AgnosticGaussianUnivariateLocalizedRates

/-! Sub-Gaussian label transfer for the three localized shallow ReLU schedules. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 16000000

/-- The declared-budget, coefficient-one universal, and near-one
universal likelihood calibrations. -/
inductive LocalizedGaussianReluSchedule
  | budget
  | polynomial
  | logarithmic

theorem shallow_gaussian_relu_univariate_localized_marginal
    {n C : ℕ} (hn : 16 ≤ n) (hC : C ≤ n) (mode : LocalizedGaussianReluSchedule)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let δ' := δ/2
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ')
    let c := (C:ℝ)+1
    let e := match mode with
      | .budget => gaussianLocalizedReluBudgetRate n c
      | .polynomial => (n:ℝ)^(-3/10:ℝ)
      | .logarithmic => t⁻¹
    let r := match mode with
      | .budget => e/c
      | .polynomial => e
      | .logarithmic => gaussianLocalizedReluLogResolution n t
    let l := r^2
    let A := match mode with
      | .budget => e
      | .polynomial => gaussianLocalizedReluUniversalRate n c
      | .logarithmic => gaussianLocalizedReluLogRate n c t
    let a := match mode with
      | .logarithmic => 1+e/2
      | _ => 1
    let η := gaussianLocalizedReluTolerance p q*e
    let B := (gaussianLocalizedReluRateConstant p q+1)*t^5*(M*A)
    (mode = .logarithmic → c*r ≤ 1) → e ≤ 1 → M*l ≤ 1 → 2 ≤ (n:ℝ)*η^2/t →
    16*univariateMultiplierConstant p q*t ≤ (n:ℝ)^(1/2:ℝ) →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M^2*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤
            (Real.sqrt (a*gaussianUnivariateWidthRisk D C+M^2*B)+(Real.sqrt a+1)*u)^2 := by
  intro M u δ' t c e r l A a η B hLog he₁ hl₁ hDesign hSample
  let r' := Real.sqrt M*r
  let l' := r'^2
  let A' := M*A
  let D' := D.map (gaussianWidthNormalizeLabel M)
  have hM : 1 ≤ M := le_max_left _ _
  have hMp : 0 < M := zero_lt_one.trans_le hM
  have hM' : 1 ≤ Real.sqrt M := by simpa only [Real.sqrt_one] using Real.sqrt_le_sqrt hM
  have hn₀ : 0 < n := by omega
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hc : 1 ≤ c := by unfold c; linarith only [Nat.cast_nonneg (α := ℝ) C]
  have hδ' : 0 < δ' := by unfold δ'; positivity
  have hδ'₁ : δ' ≤ 1 := by unfold δ'; linarith only [hδ₁]
  have ht : 1 ≤ t := (interval_failure_parameter hn₀ hδ' hδ'₁).1
  have hb : 0 < e ∧ 0 < r ∧ (n:ℝ)^(-3/2:ℝ) ≤ l ∧ c*r ≤ A ∧
      ((n:ℝ)^3)⁻¹*(l^2)⁻¹/e^5 ≤ A ∧ ((n:ℝ)^3)⁻¹*(c/r)^2/e^5 ≤ A ∧
      (n:ℝ)^(-4/3:ℝ)*l^(-2/3:ℝ)/e ≤ A ∧ (n:ℝ)⁻¹/e ≤ A := by
    cases mode with
    | budget =>
      obtain ⟨he,hr,_,hF,_,hC,hP,hG,hN,h1⟩ := gaussian_localized_relu_budget_balance hn₁ hc he₁
      exact ⟨he,hr,hF,hC,hP,hG,hN,h1⟩
    | polynomial =>
      obtain ⟨he,hr,_,hF,_,hC,hP,hG,hN,h1⟩ := gaussian_localized_relu_universal_balance hn₁ hc
      exact ⟨he,hr,hF,hC,hP,hG,hN,h1⟩
    | logarithmic =>
      obtain ⟨he,_,hr,_,hF,hC,hP,hG,hN,h1⟩ := gaussian_localized_relu_log_balance hn₁ hc ht (hLog rfl)
      exact ⟨he,hr,hF,hC,hP,hG,hN,h1⟩
  obtain ⟨he,hr,hFloor,hComp,hPostE,hTeacher,hNoise,hParam⟩ := hb
  have hR : 0 < r' := by unfold r'; positivity
  have hrle : r ≤ r' := le_mul_of_one_le_left hr.le hM'
  have hrl : l' = M*l := by unfold l' r' l; rw [mul_pow,Real.sq_sqrt hMp.le]
  have hL : 0 < l := by unfold l; positivity
  have hL' : 0 < l' := by unfold l'; positivity
  have hlle : l ≤ l' := hrl ▸ le_mul_of_one_le_left hL.le hM
  have hR₁ : r' ≤ 1 := by
    apply (sq_le_sq₀ hR.le zero_le_one).1
    rw [one_pow,show r'^2 = l' from rfl,hrl]
    exact hl₁
  have hA : 0 ≤ A := (show 0 ≤ c*r by positivity).trans hComp
  have hA' : 0 ≤ A' := mul_nonneg hMp.le hA
  have hAA : A ≤ A' := le_mul_of_one_le_left hA hM
  have hComp' : c*r' ≤ A' := by
    have hS : Real.sqrt M ≤ M := Real.sqrt_le_iff.2 ⟨hMp.le,le_self_pow₀ hM (by norm_num)⟩
    have h := mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right hS hr.le) (zero_le_one.trans hc)
    unfold r' A'
    rw [mul_left_comm c M] at h
    exact h.trans (mul_le_mul_of_nonneg_left hComp hMp.le)
  have hPostE' : ((n:ℝ)^3)⁻¹*(l'^2)⁻¹/e^5 ≤ A' := by
    have h := pow_le_pow_left₀ hL.le hlle 2
    have h' : (l'^2)⁻¹ ≤ (l^2)⁻¹ := by
      simpa only [one_div] using one_div_le_one_div_of_le (by positivity : 0 < l^2) h
    have h'' := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left h' (show 0 ≤ ((n:ℝ)^3)⁻¹ by positivity))
      (show 0 ≤ e^5 by positivity)
    exact (h''.trans hPostE).trans hAA
  have hTeach' : ((n:ℝ)^3)⁻¹*(c/r')^2/e^5 ≤ A' := by
    have h := pow_le_pow_left₀ (show 0 ≤ c/r' by positivity)
      (div_le_div_of_nonneg_left (zero_le_one.trans hc) hr hrle) 2
    have h' := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left h (show 0 ≤ ((n:ℝ)^3)⁻¹ by positivity))
      (show 0 ≤ e^5 by positivity)
    exact (h'.trans hTeacher).trans hAA
  have hNoise' : (n:ℝ)^(-4/3:ℝ)*l'^(-2/3:ℝ)/e ≤ A' := by
    have h := (Real.rpow_le_rpow_iff_of_neg hL' hL (show (-2/3:ℝ) < 0 by norm_num)).2 hlle
    have h' := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left h
      (Real.rpow_nonneg (Nat.cast_nonneg n) (-4/3:ℝ))) he.le
    exact (h'.trans hNoise).trans hAA
  letI : IsProbabilityMeasure D' := Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hρ' : UnitIntervalDensityBounds (D'.map univariateDesignProjection) p q :=
    gaussian_normalized_univariate_density D hρ M
  have hY' := (gaussian_width_normalized_unitData D (univariate_design_bound_ae D hρ) hMp).mono fun _ hz => hz.2
  obtain ⟨E',hE',hPr,hGood⟩ := shallow_gaussian_relu_univariate_localized_rate_from_balances hn hC D' hρ' hY'
    hδ' hδ'₁ (Or.inl rfl) (gaussian_univariate_width_risk_bounds D' C).1 he he₁ hR hR₁ hDesign
    (hFloor.trans hlle) hSample hComp' hPostE' hTeach' hNoise' (hParam.trans hAA)
  have ha : 0 ≤ a := by
    cases mode with
    | logarithmic =>
      change 0 ≤ 1+e/2
      positivity
    | budget | polynomial => exact zero_le_one
  have hp := hρ.lower_pos
  have hq := hρ.upper_nonneg
  have hT₀ : 0 < gaussianLocalizedReluTolerance p q := by
    unfold gaussianLocalizedReluTolerance
    have h := (fixed_interval_tolerance hp hq).1
    positivity
  have hK : 0 ≤ gaussianLocalizedReluRateConstant p q := by
    have hD₀ : 0 ≤ univariateDesignConstant p q := by unfold univariateDesignConstant; positivity
    have hM₀ := univariate_multiplier_constant_pos (p := p) hq
    unfold gaussianLocalizedReluRateConstant
    positivity
  have hB : 0 ≤ B := by
    change 0 ≤ (gaussianLocalizedReluRateConstant p q+1)*t^5*A'
    positivity [zero_le_one.trans ht]
  have hSlack : e/2*gaussianUnivariateWidthRisk D' C ≤ t^5*A' ∨ a = 1+e/2 := by
    cases mode with
    | logarithmic => exact Or.inr rfl
    | budget =>
      apply Or.inl
      have h := mul_le_mul_of_nonneg_left (gaussian_width_risk_le_one_for_unit_labels D' hY' C)
        (show 0 ≤ e/2 by positivity)
      have h' : e/2*1 ≤ e := by linarith only [he.le]
      exact ((h.trans h').trans hAA).trans (le_mul_of_one_le_left hA' (one_le_pow₀ ht))
    | polynomial =>
      apply Or.inl
      have hE : e ≤ A := (gaussian_localized_relu_universal_balance hn₁ hc).2.2.2.2.1
      have h := mul_le_mul_of_nonneg_left (gaussian_width_risk_le_one_for_unit_labels D' hY' C)
        (show 0 ≤ e/2 by positivity)
      have h' : e/2*1 ≤ e := by linarith only [he.le]
      exact (((h.trans h').trans hE).trans hAA).trans (le_mul_of_one_le_left hA' (one_le_pow₀ ht))
  have hBound : gaussianUnivariateWidthRisk D' C+e/2*gaussianUnivariateWidthRisk D' C+
      gaussianLocalizedReluRateConstant p q*t^5*A' ≤ a*gaussianUnivariateWidthRisk D' C+B := by
    have hB' : B = gaussianLocalizedReluRateConstant p q*t^5*A'+t^5*A' := by unfold B A'; ring
    rw [hB']
    cases mode with
    | logarithmic =>
      change _ ≤ (1+e/2)*gaussianUnivariateWidthRisk D' C+_
      linarith only [show 0 ≤ t^5*A' by positivity [zero_le_one.trans ht]]
    | budget | polynomial =>
      change _ ≤ (1:ℝ)*gaussianUnivariateWidthRisk D' C+_
      have hNe : (1:ℝ) ≠ 1+e/2 := by linarith only [he]
      exact (by linarith only [hSlack.resolve_right hNe])
  have hEv :
      ∃ E' : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E' ∧ (iid D' n).real E' ≤ 3*δ/4 ∧
        ∀ S' ∉ E', ∀ {N : ℕ}, 0 < N → 6*C+6 ≤ N → ∀ {ν' : ℝ}, 0 < ν' → ν' ≤ 1 →
          let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
          let π' := gibbs (smallPrior 1 N 0 (Real.sqrt (ν'/N))) (fun w => empiricalRisk S' (f w)) (2*l'*ν'/N)
          (∫ w,risk D' (f w) ∂π') ≤ a*gaussianUnivariateWidthRisk D' C+B := by
    refine ⟨E',hE',hPr.trans (by unfold δ'; linarith only [hδ]),?_⟩
    intro S hS N _ hN ν hν hν₁ f π
    have h := (hGood S hS hN hν hν₁).2
    change _ ≤ gaussianUnivariateWidthRisk D' C+e/2*(gaussianUnivariateWidthRisk D' C-0)+
      gaussianLocalizedReluRateConstant p q*t^5*A' at h
    rw [sub_zero] at h
    exact h.trans hBound
  obtain ⟨E,hE,hProb,hFin⟩ := shallow_gaussian_relu_univariate_marginal_from_width_event (C := C)
    hn₀ D hρ hs hδ hδ₁ hTail hL' ha hB (fun N => 6*C+6 ≤ N) hEv
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν hν hν₁
  have hN' : 0 < N := by omega
  have h := hFin S hS hN' hN hν hν₁
  dsimp only at h
  have hScale : M*l'=M^2*l := by rw [hrl]; ring
  rwa [hScale] at h

end
end NeuralGeneralization.Agnostic
