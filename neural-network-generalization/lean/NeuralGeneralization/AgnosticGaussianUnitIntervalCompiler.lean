import NeuralGeneralization.AgnosticUnivariateRelativeLoss
import NeuralGeneralization.AgnosticGaussianUnivariate

/-! The bounded spline comparison under the two-sided density assumptions. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel BatchTwoActivation
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9200000

theorem unit_interval_density_no_atoms (μ : Measure ℝ) [IsFiniteMeasure μ]
    {p q : ℝ} (hμ : UnitIntervalDensityBounds μ p q) {x : ℝ} (hx : x ∈ Icc (-1:ℝ) 1) :
    μ.real {x} = 0 := by
  by_cases h : x = -1
  · subst x
    have hNull : μ {(-1:ℝ)} = 0 := by
      apply measure_mono_null (t := (Ioc (-1:ℝ) 1)ᶜ) _ (ae_iff.mp hμ.support)
      intro y hy
      have hy' : y = -1 := mem_singleton_iff.mp hy
      subst y
      exact fun h => (lt_irrefl _) h.1
    rw [measureReal_def,hNull,ENNReal.toReal_zero]
  have hx' : -1 < x := lt_of_le_of_ne hx.1 (Ne.symm h)
  apply le_antisymm _ measureReal_nonneg
  by_contra! hPos
  let a := μ.real {x}
  let ε := min ((x+1)/2) (a/(2*(q+1)))
  have hq := hμ.upper_nonneg
  have hε : 0 < ε := lt_min (by linarith only [hx']) (by change 0 < a at hPos; positivity)
  have hE₁ : ε ≤ (x+1)/2 := min_le_left _ _
  have hE₂ : ε ≤ a/(2*(q+1)) := min_le_right _ _
  have hMass := hμ.upper (u := x-ε) (v := x)
    (by linarith only [hx',hE₁]) (by linarith only [hε]) hx.2
  have hIncl : ({x} : Set ℝ) ⊆ Ioc (x-ε) x := by
    intro y hy
    obtain rfl := mem_singleton_iff.mp hy
    exact ⟨sub_lt_self _ hε,le_rfl⟩
  have h₀ : a ≤ q*ε := by
    have h := (measureReal_mono (μ := μ) hIncl).trans hMass
    change a ≤ q*(x-(x-ε)) at h
    simpa only [sub_sub_cancel] using h
  have h₁ : q*ε ≤ a/2 := by
    apply (mul_le_mul_of_nonneg_left hE₂ hq).trans
    have ha : 0 ≤ a := measureReal_nonneg
    have hQ : q/(q+1) ≤ 1 := (div_le_one (by positivity)).2 (by linarith)
    calc
      _ = a/2*(q/(q+1)) := by
        have h : q+1 ≠ 0 := by positivity
        field_simp
      _ ≤ a/2*1 := mul_le_mul_of_nonneg_left hQ (by positivity)
      _ = _ := mul_one _
  change 0 < a at hPos
  linarith only [h₀,h₁,hPos]

theorem unit_interval_density_mass_bound (μ : Measure ℝ) [IsFiniteMeasure μ]
    {p q : ℝ} (hμ : UnitIntervalDensityBounds μ p q) :
    UnivariateIntervalMassBound μ q 1 := by
  intro u v hu huv hv
  have hEq : Icc u v = {u} ∪ Ioc u v := by
    ext x
    simp only [mem_Icc,mem_union,mem_singleton_iff,mem_Ioc]
    constructor
    · intro hx
      rcases eq_or_lt_of_le hx.1 with h | h
      · exact Or.inl h.symm
      · exact Or.inr ⟨h,hx.2⟩
    · rintro (rfl | h)
      · exact ⟨le_rfl,huv⟩
      · exact ⟨h.1.le,h.2⟩
  have h := measureReal_union_le (μ := μ) {u} (Ioc u v)
  rw [unit_interval_density_no_atoms μ hμ ⟨hu,huv.trans hv⟩,zero_add,← hEq] at h
  exact h.trans (by simpa only [Real.rpow_one] using hμ.upper hu huv hv)

theorem shallow_relu_unit_interval_compiler {C : ℕ} (v : Weights 1 C 0)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hμ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) {r : ℝ} (hr : 0 < r) (hr₁ : r ≤ 1) :
    ∃ k : ℕ, 0 < k ∧ k ≤ 6*C+6 ∧ ∃ w : Weights 1 k 0,
      (∀ x ∈ Icc (-1:ℝ) 1, |output BatchTwoActivation.relu w (univariateInput x)| ≤ 1) ∧
      risk D (output BatchTwoActivation.relu w) ≤ risk D (output BatchTwoActivation.relu v)+48*q*((C:ℝ)+1)*r ∧
      shallowPathMass w ≤ 50*((C:ℝ)+1)/r := by
  let X := univariateDesignProjection
  let μ := D.map X
  have hX := univariate_design_projection_measurable
  letI : IsProbabilityMeasure μ := Measure.isProbabilityMeasure_map hX.aemeasurable
  have hμ' : ∀ᵐ x ∂μ, x ∈ Icc (-1:ℝ) 1 := hμ.support.mono fun _ hx => ⟨hx.1.le,hx.2⟩
  obtain ⟨k,hk,hkC,w,hB,hDist,hP⟩ := clipped_shallow_relu_spline_compiler v 1 μ hμ'
    hμ.upper_nonneg (by norm_num : (0:ℝ) < 1) (le_rfl : (1:ℝ) ≤ 1)
    (unit_interval_density_mass_bound μ hμ) hr hr₁
  refine ⟨k,hk,hkC,w,hB,?_,?_⟩
  · let g := output BatchTwoActivation.relu v
    let f := output BatchTwoActivation.relu w
    let Δ := 4*q*(3*(C:ℝ)+2)*r
    have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
    have hf : Measurable f := (continuous_output_input hφ w).measurable
    have hg : Measurable g := (continuous_output_input hφ v).measurable
    have hInv (x : RealInput 1) : univariateInput (x 0) = x := by
      funext i
      have hi : i = 0 := Subsingleton.elim _ _
      subst i
      rfl
    have hXd : ∀ᵐ z ∂D, X z ∈ Icc (-1:ℝ) 1 := (ae_map_iff hX.aemeasurable measurableSet_Icc).1 hμ'
    have hXB : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1 := hXd.mono fun z hz j => by
      have hj : j = 0 := Subsingleton.elim _ _
      rw [hj]
      exact abs_le.mpr hz
    have hYI : Integrable (fun z => z.2^2) D := by
      apply (integrable_const (1:ℝ)).mono' (measurable_snd.pow_const 2).aestronglyMeasurable
      filter_upwards [hY] with z hz
      rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs z.2]
      exact (pow_le_pow_left₀ (abs_nonneg _) hz 2).trans_eq (by norm_num)
    have hLoss : Integrable (fun z => (g z.1-z.2)^2) D := by
      simpa only [g,one_mul] using shallow_relu_fixed_teacher_loss_integrable
        (by decide : 0 < (1:ℕ)) D hXB hYI v 1
    have hFB : ∀ᵐ z ∂D, |f z.1| ≤ 1 := hXd.mono fun z hz => by simpa only [f,X,univariateDesignProjection,hInv] using hB (X z) hz
    let A (x : ℝ) := |f (univariateInput x)-clip 1 (g (univariateInput x))|
    have hA : Measurable A := by
      have hU := continuous_univariateInput.measurable
      exact ((hf.comp hU).sub (measurable_const.max (measurable_const.min (hg.comp hU)))).abs
    have hA₁ : (∫ z, |f z.1-clip 1 ((1:ℝ)⁻¹*g z.1)| ∂D) ≤ Δ := by
      have h := integral_map hX.aemeasurable hA.aestronglyMeasurable (μ := D)
      change (∫ x,A x ∂μ) = ∫ z,A (X z) ∂D at h
      simp only [inv_one,one_mul]
      have h' : (∫ x,A x ∂μ) ≤ Δ := by simpa only [A,f,g,Δ,Real.rpow_one,one_mul] using hDist
      rw [h] at h'
      simpa only [A,X,univariateDesignProjection,hInv] using h'
    have hMap : D.map (gaussianWidthNormalizeLabel 1) = D := by
      have hEq : gaussianWidthNormalizeLabel (X := RealInput 1) 1 =ᵐ[D] id := hY.mono fun z hz => by
        have hz' := abs_le.mp hz
        unfold gaussianWidthNormalizeLabel clip
        rw [inv_one,one_mul,min_eq_right hz'.2,max_eq_right hz'.1]
        rfl
      rw [Measure.map_congr hEq,Measure.map_id]
    have h := gaussian_normalized_compiler_risk D g f hg hf hLoss (by norm_num : (0:ℝ) < 1) hFB hA₁
    rw [hMap,one_pow,one_mul,mul_one] at h
    have hQ := mul_nonneg hμ.upper_nonneg hr.le
    change risk D f ≤ risk D g+48*q*((C:ℝ)+1)*r
    unfold Δ at h
    nlinarith only [h,hQ]
  · apply hP.trans
    apply (le_div_iff₀ hr).2
    rw [add_mul,div_mul_cancel₀ _ hr.ne']
    linarith only [hr₁,Nat.cast_nonneg (α := ℝ) C]

end
end NeuralGeneralization.Agnostic
