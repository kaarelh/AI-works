import NeuralGeneralization.AgnosticGammaMarkerMass

/-! Gamma mass for intervals whose radii scale with their positive
centers. The constant is uniform down to arbitrarily small shapes. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 2300000

theorem gamma_relative_interval_lower {A r : ℝ} (hA : 0 < A) (hr : 0 < r) :
    ∃ c : ℝ, 0 < c ∧ ∀ a ∈ Ioc (0:ℝ) A, ∀ b ∈ Ioc (0:ℝ) 1,
      c*a*b^a ≤ (gammaMeasure a r).real (Icc b (2*b)) := by
  have hcont := Real.differentiableOn_Gamma_Ioi.continuousOn
  obtain ⟨M,hM,hMax⟩ := (isCompact_Icc (a := (1:ℝ)) (b := A+1)).exists_isMaxOn
    (nonempty_Icc.mpr (by linarith only [hA])) (hcont.mono (fun x hx => zero_lt_one.trans_le hx.1))
  have hG : 0 < Real.Gamma M := Real.Gamma_pos_of_pos (zero_lt_one.trans_le hM.1)
  let R := min 1 (r^A)
  let c := R*Real.exp (-2*r)/(2*Real.Gamma M)
  have hR : 0 < R := lt_min zero_lt_one (Real.rpow_pos_of_pos hr _)
  have hc : 0 < c := by unfold c; positivity
  refine ⟨c,hc,?_⟩
  intro a ha b hb
  letI := isProbabilityMeasure_gammaMeasure ha.1 hr
  let B := c*a*b^a/b
  have hB : 0 ≤ B := by unfold B; positivity [ha.1,hb.1]
  have hGa := Real.Gamma_pos_of_pos ha.1
  have hGa₁ := Real.Gamma_pos_of_pos (by linarith only [ha.1] : 0 < a+1)
  have hG' : Real.Gamma (a+1) ≤ Real.Gamma M := hMax ⟨by linarith only [ha.1],by linarith only [ha.2]⟩
  have hRpow : R ≤ r^a := by
    by_cases h : 1 ≤ r
    · exact (min_le_left _ _).trans (Real.one_le_rpow h ha.1.le)
    exact (min_le_right _ _).trans (Real.rpow_le_rpow_of_exponent_ge hr (le_of_not_ge h) ha.2)
  have hDen (x : ℝ) (hx : x ∈ Icc b (2*b)) : B ≤ gammaPDFReal a r x := by
    have hx₀ := hb.1.trans_le hx.1
    have hExp : Real.exp (-2*r) ≤ Real.exp (-(r*x)) := by
      apply Real.exp_le_exp.mpr
      nlinarith only [mul_le_mul_of_nonneg_left hx.2 hr.le,mul_le_mul_of_nonneg_left hb.2 hr.le]
    have hXa := Real.rpow_le_rpow hb.1.le hx.1 ha.1.le
    have hD : x*Real.Gamma (a+1) ≤ (2*b)*Real.Gamma M :=
      mul_le_mul hx.2 hG' hGa₁.le (by positivity [hb.1])
    have hp := mul_le_mul (mul_le_mul hRpow hXa (Real.rpow_nonneg hb.1.le _) (Real.rpow_nonneg hr.le _)) hExp
      (Real.exp_nonneg _) (by positivity)
    have hrat := div_le_div₀ (by positivity [hx₀] : 0 ≤ r^a*x^a*Real.exp (-(r*x))) hp (mul_pos hx₀ hGa₁) hD
    have hf : B = (R*b^a*Real.exp (-2*r)/(2*b*Real.Gamma M))*a := by
      unfold B c
      ring
    have he : gammaPDFReal a r x = (r^a*x^a*Real.exp (-(r*x))/(x*Real.Gamma (a+1)))*a := by
      rw [gammaPDFReal,if_pos hx₀.le,Real.rpow_sub hx₀,Real.rpow_one,Real.Gamma_add_one ha.1.ne']
      field_simp [ha.1.ne',hx₀.ne',hGa.ne']
    rw [hf,he]
    exact mul_le_mul_of_nonneg_right hrat ha.1.le
  have hMass : ENNReal.ofReal B*ENNReal.ofReal (2*b-b) ≤ gammaMeasure a r (Icc b (2*b)) := by
    rw [gammaMeasure,withDensity_apply _ measurableSet_Icc,← Real.volume_Icc,← setLIntegral_const]
    apply setLIntegral_mono (measurable_gammaPDFReal a r).ennreal_ofReal
    intro x hx
    exact ENNReal.ofReal_le_ofReal (hDen x hx)
  have h := ENNReal.toReal_mono (measure_ne_top (gammaMeasure a r) _) hMass
  rw [ENNReal.toReal_mul,ENNReal.toReal_ofReal hB,
    ENNReal.toReal_ofReal (by linarith only [hb.1] : 0 ≤ 2*b-b),show 2*b-b = b by ring] at h
  unfold B at h
  rwa [div_mul_cancel₀ _ hb.1.ne'] at h

end
end NeuralGeneralization.Agnostic
