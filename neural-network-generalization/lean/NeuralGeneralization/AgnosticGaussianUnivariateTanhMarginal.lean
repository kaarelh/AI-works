import NeuralGeneralization.AgnosticGaussianUnivariateTanhPolynomial
import NeuralGeneralization.AgnosticGaussianBoundedLabelTransfer

/-! The tanh polynomial under a marginal Gaussian label tail. The
prediction is normalized only in the comparison and the physical
network posterior has temperature (2M^2\lambda\nu/N). -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel BatchTwoActivation
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 15500000

theorem shallow_gaussian_tanh_univariate_marginal_polynomial
    {n k : ℕ} (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (v : Weights 1 k 0) {b : ℝ} (hb : 1 ≤ b) (hv : ∀ j, |v j| ≤ b)
    (hB : ∀ x ∈ Icc (-1:ℝ) 1, |output Real.tanh v (univariateInput x)| ≤ 1) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let A := gaussianTanhTeacherBudget n k b
    let δ' := δ/2
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ')
    let l := gaussianTanhPolynomialScale n A t
    let η := fixedIntervalTolerance p q
    let E₀ := gaussianTanhRateConstant p q*t^3*gaussianTanhPolynomialRate n A
    A ≤ (n:ℝ)^(3/2:ℝ) → l ≤ 1 → 2 ≤ (n:ℝ)*η^2/t →
    32*univariateMultiplierConstant p q ≤ (n:ℝ)^(1/2:ℝ) →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 4 ≤ (N:ℝ)*l → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) Real.tanh
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M^2*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ (Real.sqrt (risk D (output Real.tanh v)+M^2*E₀)+2*u)^2 := by
  intro M u A δ' t l η E₀ hRange hl₁ hDesign hSample
  let a := M⁻¹
  let φ := fun z => a*Real.tanh z
  let D' := D.map (gaussianWidthNormalizeLabel M)
  let g' := output φ v
  have hM : 1 ≤ M := le_max_left _ _
  have hMp : 0 < M := zero_lt_one.trans_le hM
  have ha : 0 < a := inv_pos.mpr hMp
  have ha₁ : a ≤ 1 := inv_le_one_of_one_le₀ hM
  have hδ' : 0 < δ' := by unfold δ'; positivity
  have hδ'₁ : δ' ≤ 1 := by unfold δ'; linarith only [hδ₁]
  have hx := univariate_design_bound_ae D hρ
  letI : IsProbabilityMeasure D' := Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hρ' : UnitIntervalDensityBounds (D'.map univariateDesignProjection) p q :=
    gaussian_normalized_univariate_density D hρ M
  have hY' := (gaussian_width_normalized_unitData D hx hMp).mono fun _ hz => hz.2
  have hg' (w : Weights 1 k 0) (x : RealInput 1) : output φ w x = a*output Real.tanh w x :=
    shallow_scaled_activation_output a Real.tanh w x
  have hB' (x : ℝ) (hx : x ∈ Icc (-1:ℝ) 1) : |g' (univariateInput x)| ≤ 1 := by
    change |output φ v (univariateInput x)| ≤ 1
    rw [hg',abs_mul,abs_of_nonneg ha.le]
    exact (mul_le_of_le_one_left (abs_nonneg _) ha₁).trans (hB x hx)
  obtain ⟨E',hE',hPr,hGood⟩ := shallow_gaussian_scaled_tanh_univariate_polynomial ha ha₁ hn hk D' hρ' hY'
    v hb hv hδ' hδ'₁ hB' hRange hl₁ hDesign hSample
  have hA₁ : 1 ≤ A := by
    unfold A gaussianTanhTeacherBudget
    have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
    have hd : 1 ≤ (n:ℝ)*((k:ℝ)*b+1) :=
      one_le_mul_of_one_le_of_one_le hn₁ (le_add_of_nonneg_left (by positivity [zero_le_one.trans hb]))
    linarith only [Real.log_nonneg hd,sq_nonneg ((k:ℝ)*b)]
  have ht : 1 ≤ t := (interval_failure_parameter hn hδ' hδ'₁).1
  have hl : 0 < l := by
    have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
    exact (gaussian_tanh_polynomial_balance hn₁ hA₁ hRange ht).1
  have hE₀ : 0 ≤ E₀ := by
    have hp := hρ.lower_pos
    have hq := hρ.upper_nonneg
    have hL : 0 ≤ univariateDesignConstant p q := by unfold univariateDesignConstant; positivity
    have hU := univariate_multiplier_constant_pos (p := p) hq
    have hη := (fixed_interval_tolerance hp hq).1
    have hK : 0 ≤ gaussianTanhRateConstant p q := by
      unfold gaussianTanhRateConstant
      positivity
    have hA : 0 < A := zero_lt_one.trans_le hA₁
    change 0 ≤ gaussianTanhRateConstant p q*t^3*gaussianTanhPolynomialRate n A
    unfold gaussianTanhPolynomialRate
    positivity
  have hEv :
      ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D' n).real E ≤ 3*δ/4 ∧
        ∀ S ∉ E, ∀ {N : ℕ}, 0 < N → 4 ≤ (N:ℝ)*l → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let f' := output (d := 1) (N := N) (r := 0) φ
          let π' := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f' w)) (2*l*ν/N)
          (∫ w,risk D' (f' w) ∂π') ≤ risk D' g'+E₀ := by
    refine ⟨E',hE',hPr.trans (by unfold δ'; linarith only [hδ]),?_⟩
    intro S hS N _ hN ν hν hν₁
    exact (hGood S hS hN hν hν₁).2
  obtain ⟨E,hE,hProb,hFin⟩ := shallow_gaussian_bounded_marginal_from_normalized_event
    (by decide : 0 < (1:ℕ)) hn D hx hs hδ hδ₁ hTail tanh_lipschitzWith.continuous zero_le_one
    (fun z => (Real.abs_tanh_lt_one z).le) v hl hE₀ (fun N => 4 ≤ (N:ℝ)*l) hEv
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν hν hν₁
  have hN₀ : 0 < N := by
    by_contra! h
    have he : N=0 := Nat.eq_zero_of_le_zero h
    norm_num [he] at hN
  exact hFin S hS hN₀ hN hν hν₁

end
end NeuralGeneralization.Agnostic
