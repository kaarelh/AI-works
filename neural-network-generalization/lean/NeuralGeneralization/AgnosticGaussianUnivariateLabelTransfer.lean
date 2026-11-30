import NeuralGeneralization.AgnosticGaussianUnivariateWidth
import NeuralGeneralization.AgnosticGaussianUnitIntervalCompiler

/-! Label normalization preserves the univariate design law. The
width infimum and the original risk transfer without coefficient caps. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 11000000

theorem univariate_design_bound_ae (D : Measure (RealInput 1 × ℝ))
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q) :
    ∀ᵐ z ∂D, ∀ i, |z.1 i| ≤ 1 := by
  have hh := (ae_map_iff univariate_design_projection_measurable.aemeasurable measurableSet_Ioc).1 hρ.support
  filter_upwards [hh] with z hz i
  have hi : i = 0 := Subsingleton.elim _ _
  subst i
  exact abs_le.mpr ⟨hz.1.le,hz.2⟩

theorem gaussian_normalized_univariate_density (D : Measure (RealInput 1 × ℝ))
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q) (M : ℝ) :
    UnitIntervalDensityBounds ((D.map (gaussianWidthNormalizeLabel M)).map univariateDesignProjection) p q := by
  rw [Measure.map_map univariate_design_projection_measurable (gaussian_width_normalize_label_measurable M)]
  exact hρ

theorem gaussian_normalized_univariate_width_risk (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    (hx : ∀ᵐ z ∂D, ∀ i, |z.1 i| ≤ 1)
    (hY : Integrable (fun z => z.2^2) D) (C : ℕ) {M u : ℝ} (hM : 0 < M) (hu : 0 ≤ u)
    (hTail : Integrable (fun z => (z.2-clip M z.2)^2) D)
    (hU : (∫ z,(z.2-clip M z.2)^2 ∂D) ≤ u^2) :
    let R := gaussianUnivariateWidthRisk D C
    let R' := gaussianUnivariateWidthRisk (D.map (gaussianWidthNormalizeLabel M)) C
    M^2*R' ≤ (Real.sqrt R+u)^2 := by
  intro R R'
  let D' := D.map (gaussianWidthNormalizeLabel M)
  let b := M*Real.sqrt R'
  have hR₀ : 0 ≤ R := (gaussian_univariate_width_risk_bounds D C).1
  have hR'₀ : 0 ≤ R' := (gaussian_univariate_width_risk_bounds D' C).1
  have hb : 0 ≤ b := by unfold b; positivity
  have hb₂ : b^2=M^2*R' := by unfold b; rw [mul_pow,Real.sq_sqrt hR'₀]
  let c := max 0 (b-u)
  have hc : 0 ≤ c := le_max_left _ _
  have hLower : c^2 ≤ R := by
    unfold R gaussianUnivariateWidthRisk
    apply le_csInf ⟨_,mem_range_self 0⟩
    rintro _ ⟨w,rfl⟩
    let f := output BatchTwoActivation.relu w
    let a := (Real.sqrt M)⁻¹
    let v := a • w
    have ha : 0 < a := inv_pos.mpr (Real.sqrt_pos.2 hM)
    have ha₂ : a^2 = M⁻¹ := by unfold a; rw [inv_pow,Real.sq_sqrt hM.le]
    have hf : Measurable f := (continuous_output_input (continuous_const.max continuous_id) w).measurable
    have hFI : Integrable (fun z => (f z.1-z.2)^2) D := by
      simpa only [one_mul,f] using shallow_relu_fixed_teacher_loss_integrable (by decide) D hx hY w 1
    have hG := gaussian_normalized_comparator_risk D f hf hFI hM hu hTail hU
    have hv : output BatchTwoActivation.relu v = fun x => M⁻¹*f x := by
      funext x
      rw [shallow_relu_output_smul w x ha.le,ha₂]
    rw [← hv] at hG
    have hInf : R' ≤ risk D' (output BatchTwoActivation.relu v) := by
      unfold R' gaussianUnivariateWidthRisk
      exact csInf_le ⟨0,fun x hx => by obtain ⟨g,rfl⟩ := hx; exact integral_nonneg (fun _ => sq_nonneg _)⟩
        (mem_range_self v)
    have hFt := (mul_le_mul_of_nonneg_left hInf (sq_nonneg M)).trans hG
    rw [← hb₂] at hFt
    have hb' := (sq_le_sq₀ hb (show 0 ≤ Real.sqrt (risk D f)+u by positivity)).1 hFt
    have hc' : c ≤ Real.sqrt (risk D f) :=
      max_le (Real.sqrt_nonneg _) (by linarith only [hb'])
    have hF₀ : 0 ≤ risk D f := integral_nonneg fun _ => sq_nonneg _
    exact (pow_le_pow_left₀ hc hc' 2).trans_eq (Real.sq_sqrt hF₀)
  have h := (sq_le_sq₀ hc (Real.sqrt_nonneg R)).1 (hLower.trans_eq (Real.sq_sqrt hR₀).symm)
  have hb' : b ≤ Real.sqrt R+u := by linarith only [h,le_max_right (0:ℝ) (b-u)]
  rw [← hb₂]
  exact pow_le_pow_left₀ hb hb' 2

theorem normalized_comparison_sqrt_bound {M u a b R R' : ℝ}
    (hM : 0 ≤ M) (hu : 0 ≤ u) (ha : 0 ≤ a) (hb : 0 ≤ b) (hR : 0 ≤ R) (hR' : 0 ≤ R')
    (hWidth : M^2*R' ≤ (Real.sqrt R+u)^2) :
    M*Real.sqrt (a*R'+b) ≤ Real.sqrt (a*R+M^2*b)+Real.sqrt a*u := by
  have h0 : 0 ≤ a*R'+b := by positivity
  have h1 : 0 ≤ a*R+M^2*b := by positivity
  apply (sq_le_sq₀ (by positivity) (by positivity)).1
  rw [mul_pow,Real.sq_sqrt h0]
  have h1' : Real.sqrt (a*R) ≤ Real.sqrt (a*R+M^2*b) :=
    Real.sqrt_le_sqrt (le_add_of_nonneg_right (by positivity))
  rw [Real.sqrt_mul ha] at h1'
  have h2 := mul_le_mul_of_nonneg_right h1' (show 0 ≤ Real.sqrt a*u by positivity)
  have h3 := mul_le_mul_of_nonneg_left hWidth ha
  have heq : (Real.sqrt (a*R+M^2*b)+Real.sqrt a*u)^2 =
      a*R+M^2*b+2*Real.sqrt (a*R+M^2*b)*(Real.sqrt a*u)+a*u^2 := by
    rw [add_sq,Real.sq_sqrt h1,mul_pow,Real.sq_sqrt ha]
  rw [heq]
  nlinarith only [h2,h3,Real.sq_sqrt hR,Real.sq_sqrt ha]

theorem shallow_gaussian_relu_univariate_marginal_from_width_event
    {n C : ℕ} (hn : 0 < n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    {l a b : ℝ} (hl : 0 < l) (ha : 0 ≤ a) (hb : 0 ≤ b) (eligible : ℕ → Prop) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let D' := D.map (gaussianWidthNormalizeLabel M)
    let R' := gaussianUnivariateWidthRisk D' C
    let R := gaussianUnivariateWidthRisk D C
    (∃ E' : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E' ∧ (iid D' n).real E' ≤ 3*δ/4 ∧
      ∀ S' ∉ E', ∀ {N : ℕ}, 0 < N → eligible N → ∀ {ν' : ℝ}, 0 < ν' → ν' ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π' := gibbs (smallPrior 1 N 0 (Real.sqrt (ν'/N))) (fun w => empiricalRisk S' (f w)) (2*l*ν'/N)
        (∫ w,risk D' (f w) ∂π') ≤ a*R'+b) →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 0 < N → eligible N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ (Real.sqrt (a*R+M^2*b)+(Real.sqrt a+1)*u)^2 := by
  intro M u D' R' R hE
  have hM : 1 ≤ M := le_max_left _ _
  have hMp : 0 < M := zero_lt_one.trans_le hM
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  have hx := univariate_design_bound_ae D hρ
  have hY := marginal_gaussian_second_moment D hs hTail
  have hTI := (marginal_gaussian_clip_moment D hs hMp.le hTail).1
  have hTU := (gaussian_width_label_cap_tail D hs hTail hn hδ hδ₁).1
  have hWidth : M^2*R' ≤ (Real.sqrt R+u)^2 :=
    gaussian_normalized_univariate_width_risk D hx hY C hMp hu hTI hTU
  have hR : 0 ≤ R := (gaussian_univariate_width_risk_bounds D C).1
  have hR' : 0 ≤ R' := (gaussian_univariate_width_risk_bounds D' C).1
  obtain ⟨E,hE',hProb,hGood⟩ := shallow_gaussian_relu_marginal_from_normalized_event
    (by decide : 0 < (1:ℕ)) hn D hx hs hδ hδ₁ hTail hl eligible hE
  refine ⟨E,hE',hProb,?_⟩
  intro S hS N hN hElig ν hν hν₁ f π
  obtain ⟨hRaw,hPost⟩ := hGood S hS hN hElig hν hν₁
  refine ⟨hRaw,hPost.trans ?_⟩
  have hSqrt := normalized_comparison_sqrt_bound hMp.le hu ha hb hR hR' hWidth
  have hS' := add_le_add_left hSqrt u
  have hS'' : M*Real.sqrt (a*R'+b)+u ≤ Real.sqrt (a*R+M^2*b)+(Real.sqrt a+1)*u :=
    hS'.trans_eq (by ring)
  exact pow_le_pow_left₀ (by positivity) hS'' 2

end
end NeuralGeneralization.Agnostic
