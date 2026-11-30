import NeuralGeneralization.AgnosticGaussianUnivariateWideRates
import NeuralGeneralization.AgnosticGaussianUnivariateLabelTransfer

/-! Both wide ReLU schedules for marginally sub-Gaussian labels and the
same physical observation variance as in the manuscript. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 11500000

theorem shallow_gaussian_relu_univariate_wide_marginal_rate
    {n C : ℕ} (hn : 16 ≤ n) (hC : C ≤ n) (declared : Bool)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) :
    let M := gaussianWidthLabelCap s δ n
    let e := gaussianWidthLabelError s δ n
    let δ' := δ/2
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ')
    let u := gaussianWideReluScaleFactor p q t
    let l' := if declared then gaussianWideReluPolynomialScale n ((C:ℝ)+1) u
      else gaussianWideReluUniversalScale n u
    let A := if declared then gaussianWideReluPolynomialRate n ((C:ℝ)+1)
      else ((C:ℝ)+1)*(n:ℝ)^(-4/7:ℝ)
    let η := fixedIntervalTolerance p q
    let B := gaussianWideReluRateConstant p q*t^3*u*(M*A)
    M*l' ≤ 1 → 2 ≤ (n:ℝ)*η^2/t →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M^2*l')*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ (Real.sqrt (gaussianUnivariateWidthRisk D C+M^2*B)+2*e)^2 := by
  intro M e δ' t u l' A η B hl₁ hDesign
  let c := (C:ℝ)+1
  let l := M*l'
  let A' := M*A
  let D' := D.map (gaussianWidthNormalizeLabel M)
  have hn₀ : 0 < n := by omega
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hn₂ : 2 ≤ (n:ℝ) := by exact_mod_cast (show 2 ≤ n by omega)
  have hc : 1 ≤ c := by unfold c; linarith only [Nat.cast_nonneg (α := ℝ) C]
  have hC' : c ≤ (n:ℝ)^2 := by
    have h : (C:ℝ) ≤ n := Nat.cast_le.mpr hC
    have hPow : (n:ℝ)+1 ≤ (n:ℝ)^2 := by nlinarith only [hn₂,sq_nonneg ((n:ℝ)-2)]
    exact (add_le_add_left h 1).trans hPow
  have hM : 1 ≤ M := le_max_left _ _
  have hMp : 0 < M := zero_lt_one.trans_le hM
  have hδ' : 0 < δ' := by unfold δ'; positivity
  have hδ'₁ : δ' ≤ 1 := by unfold δ'; linarith only [hδ₁]
  have ht : 1 ≤ t := (interval_failure_parameter hn₀ hδ' hδ'₁).1
  have hu : 1 ≤ u := gaussian_wide_relu_scale_factor_ge_one ht
  have hBasics :
      0 < l' ∧ u*((n:ℝ)^2)⁻¹ ≤ l' ∧ c*Real.sqrt l' ≤ u*A ∧
        (n:ℝ)^(-4/3:ℝ)*l'^(-2/3:ℝ) ≤ A ∧ ((n:ℝ)^3)⁻¹*(l'^2)⁻¹ ≤ A ∧ (n:ℝ)⁻¹ ≤ A := by
    cases declared with
    | false => exact gaussian_wide_relu_universal_balance hn₁ hc hu
    | true => exact gaussian_wide_relu_polynomial_balance hn₁ hc hC' hu
  obtain ⟨hl₀,hFloor,hComp,hNoise,hEnergy,hParam⟩ := hBasics
  have hl : 0 < l := mul_pos hMp hl₀
  have hl' : l' ≤ l := le_mul_of_one_le_left hl₀.le hM
  have hA : 0 ≤ A := (inv_nonneg.mpr (Nat.cast_nonneg _)).trans hParam
  have hAA : A ≤ A' := le_mul_of_one_le_left hA hM
  have hNoise' : (n:ℝ)^(-4/3:ℝ)*l^(-2/3:ℝ) ≤ A' := by
    have h := (Real.rpow_le_rpow_iff_of_neg hl hl₀ (show (-2/3:ℝ) < 0 by norm_num)).2 hl'
    exact ((mul_le_mul_of_nonneg_left h (Real.rpow_nonneg (Nat.cast_nonneg _) (-4/3:ℝ))).trans hNoise).trans hAA
  have hE' : ((n:ℝ)^3)⁻¹*(l^2)⁻¹ ≤ A' := by
    have h := pow_le_pow_left₀ hl₀.le hl' 2
    have h' : (l^2)⁻¹ ≤ (l'^2)⁻¹ := by
      simpa only [one_div] using one_div_le_one_div_of_le (by positivity : 0 < l'^2) h
    exact ((mul_le_mul_of_nonneg_left h' (show 0 ≤ ((n:ℝ)^3)⁻¹ by positivity)).trans hEnergy).trans hAA
  have hComp' : c*Real.sqrt l ≤ u*A' := by
    change c*Real.sqrt (M*l') ≤ u*(M*A)
    rw [Real.sqrt_mul hMp.le]
    have hS : Real.sqrt M ≤ M := Real.sqrt_le_iff.2 ⟨hMp.le,le_self_pow₀ hM (by norm_num)⟩
    have hh := mul_le_mul_of_nonneg_right hS (Real.sqrt_nonneg l')
    have h := mul_le_mul_of_nonneg_left hh (zero_le_one.trans hc)
    rw [mul_left_comm c M] at h
    exact (h.trans (mul_le_mul_of_nonneg_left hComp hMp.le)).trans_eq (by ring)
  letI : IsProbabilityMeasure D' := Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hρ' : UnitIntervalDensityBounds (D'.map univariateDesignProjection) p q :=
    gaussian_normalized_univariate_density D hρ M
  have hY' := (gaussian_width_normalized_unitData D (univariate_design_bound_ae D hρ) hMp).mono fun _ hz => hz.2
  obtain ⟨E',hE',hPr,hGood⟩ := shallow_gaussian_relu_univariate_wide_from_balances hn hC D' hρ' hY'
    hδ' hδ'₁ hl hl₁ hDesign (hFloor.trans hl') hComp' hNoise' hE' (hParam.trans hAA)
  have hp := hρ.lower_pos
  have hq := hρ.upper_nonneg
  have hA' : 0 ≤ A' := mul_nonneg hMp.le hA
  have hB : 0 ≤ B := by
    have hD₀ : 0 ≤ univariateDesignConstant p q := by unfold univariateDesignConstant; positivity
    have hT₀ : 0 < fixedIntervalTolerance p q := (fixed_interval_tolerance hp hq).1
    have hM₀ := univariate_multiplier_constant_pos (p := p) hq
    have hK : 0 ≤ gaussianWideReluRateConstant p q := by
      unfold gaussianWideReluRateConstant
      positivity
    change 0 ≤ gaussianWideReluRateConstant p q*t^3*u*A'
    exact mul_nonneg (mul_nonneg (mul_nonneg hK (pow_nonneg (zero_le_one.trans ht) _))
      (zero_le_one.trans hu)) hA'
  have hEv :
      ∃ E' : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E' ∧ (iid D' n).real E' ≤ 3*δ/4 ∧
        ∀ S' ∉ E', ∀ {N : ℕ}, 0 < N → n ≤ N → ∀ {ν' : ℝ}, 0 < ν' → ν' ≤ 1 →
          let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
          let π' := gibbs (smallPrior 1 N 0 (Real.sqrt (ν'/N))) (fun w => empiricalRisk S' (f w)) (2*l*ν'/N)
          (∫ w,risk D' (f w) ∂π') ≤ 1*gaussianUnivariateWidthRisk D' C+B := by
    refine ⟨E',hE',hPr.trans (by unfold δ'; linarith only [hδ]),?_⟩
    intro S hS N _ hN ν hν hν₁
    simpa only [one_mul] using (hGood S hS hN hν hν₁).2
  obtain ⟨E,hE,hProb,hFin⟩ := shallow_gaussian_relu_univariate_marginal_from_width_event (C := C)
    hn₀ D hρ hs hδ hδ₁ hTail hl zero_le_one hB (fun N => n ≤ N) hEv
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν hν hν₁
  have hh := hFin S hS (hn₀.trans_le hN) hN hν hν₁
  dsimp only at hh
  have he : M*l = M^2*l' := by unfold l; ring
  rw [he,one_mul,Real.sqrt_one,show (1:ℝ)+1=2 by norm_num] at hh
  exact hh

end
end NeuralGeneralization.Agnostic
