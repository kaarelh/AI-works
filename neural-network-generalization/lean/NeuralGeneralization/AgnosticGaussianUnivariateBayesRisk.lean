import NeuralGeneralization.AgnosticGaussianUnivariateLocalizedWidth

/-! A measurable conditional-mean version on input space and its
lower bound on every finite-width ReLU comparison risk. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7000000

theorem exists_raw_conditional_mean {X : Type*} [MeasurableSpace X] (D : Measure (X × ℝ)) :
    ∃ f₀ : X → ℝ, Measurable f₀ ∧ RawConditionalMean D f₀ := by
  let m := MeasurableSpace.comap (Prod.fst : X × ℝ → X) inferInstance
  let F : X × ℝ → ℝ := D[Prod.snd | m]
  let H (x : X) : X × ℝ := (x,0)
  have hF : Measurable[m] F := stronglyMeasurable_condExp.measurable
  have hH : @Measurable X (X × ℝ) _ m H := by
    exact measurable_comap_iff.mpr measurable_id
  refine ⟨F ∘ H,hF.comp hH,?_⟩
  apply ae_of_all
  intro z
  obtain ⟨A,hA,hPre⟩ := MeasurableSpace.measurableSet_comap.1 (hF (measurableSet_singleton (F z)))
  have hz : z ∈ F ⁻¹' {F z} := mem_singleton _
  have hA' : z.1 ∈ A := by
    rw [← hPre] at hz
    exact hz
  have hZ : H z.1 ∈ F ⁻¹' {F z} := by
    rw [← hPre]
    exact hA'
  exact (mem_singleton_iff.mp hZ).symm

theorem univariate_gaussian_width_risk_ge_conditional_mean
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) (C : ℕ) {f₀ : RealInput 1 → ℝ}
    (hf₀ : Measurable f₀) (hMean : RawConditionalMean D f₀) :
    risk D f₀ ≤ gaussianUnivariateWidthRisk D C := by
  have hYI : Integrable (fun z => z.2^2) D := by
    apply (integrable_const (1:ℝ)).mono' (measurable_snd.pow_const 2).aestronglyMeasurable
    filter_upwards [hY] with z hz
    rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs z.2]
    exact (pow_le_pow_left₀ (abs_nonneg _) hz 2).trans_eq (by norm_num)
  have hx : ∀ᵐ z ∂D, ∀ i, |z.1 i| ≤ 1 := by
    have hh := (ae_map_iff univariate_design_projection_measurable.aemeasurable measurableSet_Ioc).1 hρ.support
    filter_upwards [hh] with z hz i
    have hi : i = 0 := Subsingleton.elim _ _
    subst i
    exact abs_le.mpr ⟨hz.1.le,hz.2⟩
  unfold gaussianUnivariateWidthRisk
  apply le_csInf ⟨_,mem_range_self 0⟩
  rintro _ ⟨w,rfl⟩
  let g := output BatchTwoActivation.relu w
  have hg : Measurable g := (continuous_output_input (continuous_const.max continuous_id) w).measurable
  have hL : Integrable (fun z => (g z.1-z.2)^2) D := by
    simpa only [g,one_mul] using shallow_relu_fixed_teacher_loss_integrable (by decide) D hx hYI w 1
  have h := (raw_conditional_mean_risk D hYI hf₀ hMean g hg hL).2.2
  change risk D g = risk D f₀+(∫ x,(g x-f₀ x)^2 ∂D.map Prod.fst) at h
  change risk D f₀ ≤ risk D g
  rw [h]
  exact le_add_of_nonneg_right (integral_nonneg fun _ => sq_nonneg _)

end
end NeuralGeneralization.Agnostic
