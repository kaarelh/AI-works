import NeuralGeneralization.AgnosticGammaMarkerMass

/-! Marker intervals for the normalized readout may approach zero.
Shapes at most one give a common density bound throughout that range. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 2400000
set_option backward.isDefEq.respectTransparency false

theorem gamma_readout_marker_interval :
    ∃ c : ℝ, 0 < c ∧ ∀ a ∈ Ioc (0:ℝ) 1, ∀ l u : ℝ, 0 < l → l ≤ u → u ≤ 2 →
      c*a*(u-l) ≤ (gammaMeasure a 1).real (Icc l u) := by
  have hcont := Real.differentiableOn_Gamma_Ioi.continuousOn
  obtain ⟨M,hM,hMax⟩ := (isCompact_Icc (a := (1:ℝ)) (b := 2)).exists_isMaxOn
    (nonempty_Icc.mpr (by norm_num))
    (hcont.mono (fun x hx => zero_lt_one.trans_le hx.1))
  have hG := Real.Gamma_pos_of_pos (zero_lt_one.trans_le hM.1)
  let c := Real.exp (-2)/(2*Real.Gamma M)
  have hc : 0 < c := by unfold c; positivity
  refine ⟨c,hc,?_⟩
  intro a ha l u hl hlu hu
  have hGa := Real.Gamma_pos_of_pos ha.1
  have hGa₁ := Real.Gamma_pos_of_pos (by linarith only [ha.1] : 0 < a+1)
  have hG' : Real.Gamma (a+1) ≤ Real.Gamma M := hMax ⟨by linarith only [ha.1],by linarith only [ha.2]⟩
  have hDen (x : ℝ) (hx : x ∈ Icc l u) : c*a ≤ gammaPDFReal a 1 x := by
    have hx₀ := hl.trans_le hx.1
    have hx₂ := hx.2.trans hu
    have hp : (1/2:ℝ) ≤ x^(a-1) := by
      by_cases hx₁ : 1 ≤ x
      · have h := Real.rpow_le_rpow_of_exponent_le hx₁ (show (-1:ℝ) ≤ a-1 by linarith only [ha.1])
        rw [Real.rpow_neg_one] at h
        exact (by simpa only [one_div] using inv_anti₀ hx₀ hx₂ : 1/2 ≤ x⁻¹).trans h
      · have h := Real.rpow_le_rpow_of_exponent_ge hx₀ (le_of_not_ge hx₁) (show a-1 ≤ 0 by linarith only [ha.2])
        rw [Real.rpow_zero] at h
        exact (by norm_num : (1/2:ℝ) ≤ 1).trans h
    have hExp : Real.exp (-2) ≤ Real.exp (-x) := Real.exp_le_exp.mpr (neg_le_neg hx₂)
    have hγ : c ≤ (x^(a-1)*Real.exp (-x))/Real.Gamma (a+1) := by
      have h := mul_le_mul hp hExp (Real.exp_nonneg _) (by positivity)
      unfold c
      rw [show Real.exp (-2)/(2*Real.Gamma M) = ((1/2:ℝ)*Real.exp (-2))/Real.Gamma M by ring]
      exact div_le_div₀ (by positivity) h hGa₁ hG'
    have he : gammaPDFReal a 1 x = (x^(a-1)*Real.exp (-x)/Real.Gamma (a+1))*a := by
      rw [gammaPDFReal,if_pos hx₀.le,Real.one_rpow,one_div,one_mul,
        Real.Gamma_add_one ha.1.ne']
      field_simp [ha.1.ne',hGa.ne']
    rw [he]
    exact mul_le_mul_of_nonneg_right hγ ha.1.le
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha.1 (by norm_num)
  have hMass : ENNReal.ofReal (c*a)*ENNReal.ofReal (u-l) ≤ gammaMeasure a 1 (Icc l u) := by
    rw [gammaMeasure,withDensity_apply _ measurableSet_Icc,← Real.volume_Icc,← setLIntegral_const]
    exact setLIntegral_mono (measurable_gammaPDFReal a 1).ennreal_ofReal fun x hx =>
      ENNReal.ofReal_le_ofReal (hDen x hx)
  have h := ENNReal.toReal_mono (measure_ne_top (gammaMeasure a 1) _) hMass
  rwa [ENNReal.toReal_mul,ENNReal.toReal_ofReal (mul_nonneg hc.le ha.1.le),
    ENNReal.toReal_ofReal (sub_nonneg.mpr hlu)] at h

theorem gamma_readout_marker_near_center {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ c : ℝ, 0 < c ∧ ∀ {N : ℕ}, 0 < N → ∀ ω ∈ Ioc (0:ℝ) 1, ∀ ε ∈ Ioc (0:ℝ) (ω/2),
      c*ε/(N:ℝ) ≤ (gammaMeasure (θ/(N:ℝ)) 1).real (Icc (ω-ε) (ω+ε)) := by
  obtain ⟨k,hk,hMass⟩ := gamma_readout_marker_interval
  refine ⟨2*k*θ,by positivity,?_⟩
  intro N hN ω hω ε hε
  have hN₁ : (1:ℝ) ≤ N := by exact_mod_cast hN
  have ha : θ/(N:ℝ) ∈ Ioc (0:ℝ) 1 :=
    ⟨by positivity,(div_le_self hθ.le hN₁).trans hθ₁⟩
  exact (le_of_eq (by ring)).trans (hMass _ ha _ _ (by linarith only [hω.1,hε.2])
    (by linarith only [hε.1]) (by linarith only [hω.2,hε.2]))

end
end NeuralGeneralization.Agnostic
