import NeuralGeneralization.AgnosticGammaPlacement

/-! Gamma coordinates near an arbitrary positive target. The lower
bound charges the target magnitude linearly after taking logarithms. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal BigOperators
noncomputable section

theorem gamma_designated_interval {c : ℝ} (hc : 0 < c) :
    ∃ k : ℝ, 0 < k ∧ ∀ {α : ℝ}, 0 < α → α ≤ c → ∀ {ε : ℝ}, 0 < ε → ε ≤ 1 → ∀ b ≥ 0,
      k*α*ε^(c+1)*Real.exp (-2*b) ≤ (gammaMeasure α 1).real (Icc (b+ε) (b+2*ε)) := by
  obtain ⟨M,hM,hMax⟩ := (isCompact_Icc (a := (1:ℝ)) (b := c+1)).exists_isMaxOn
    (nonempty_Icc.mpr (by linarith only [hc]))
    (Real.differentiableOn_Gamma_Ioi.continuousOn.mono (fun v hv => zero_lt_one.trans_le hv.1))
  have hΓ := Real.Gamma_pos_of_pos (zero_lt_one.trans_le hM.1)
  let k := Real.exp (-4)/Real.Gamma M
  have hk : 0 < k := div_pos (Real.exp_pos _) hΓ
  refine ⟨k,hk,?_⟩
  intro α hα hαc ε hε hε₁ b hb
  let B := k*α*ε^c*Real.exp (-2*b)
  letI := isProbabilityMeasure_gammaMeasure hα one_pos
  have hpdf (x : ℝ) (hx : x ∈ Icc (b+ε) (b+2*ε)) : B ≤ gammaPDFReal α 1 x := by
    have hxε : ε ≤ x := by linarith only [hx.1,hb]
    have hx₀ := hε.trans_le hxε
    have hΓα := Real.Gamma_pos_of_pos (by linarith only [hα] : 0 < α+1)
    have hΓb : Real.Gamma (α+1) ≤ Real.Gamma M := hMax ⟨by linarith only [hα],by linarith only [hαc]⟩
    have hp : ε^c ≤ x^α := (Real.rpow_le_rpow_of_exponent_ge hε hε₁ hαc).trans
      (Real.rpow_le_rpow hε.le hxε hα.le)
    have he : Real.exp (-2*(b+2)) ≤ Real.exp (-2*x) :=
      Real.exp_le_exp.2 (by linarith only [hx.2,hε₁])
    have hxe : x ≤ Real.exp x := (le_add_of_nonneg_right zero_le_one).trans (Real.add_one_le_exp x)
    have h' : Real.exp (-2*(b+2))*x ≤ Real.exp (-x) :=
      (mul_le_mul he hxe hx₀.le (Real.exp_nonneg _)).trans_eq (by rw [← Real.exp_add]; congr 1; ring)
    have hD : Real.exp (-2*(b+2))/Real.Gamma M ≤ Real.exp (-x)/(x*Real.Gamma (α+1)) := by
      apply (div_le_div_iff₀ hΓ (mul_pos hx₀ hΓα)).2
      rw [← mul_assoc]
      exact mul_le_mul h' hΓb hΓα.le (Real.exp_nonneg _)
    have hPDF : gammaPDFReal α 1 x = α*x^α*(Real.exp (-x)/(x*Real.Gamma (α+1))) := by
      rw [gammaPDFReal,if_pos hx₀.le,Real.one_rpow,one_mul,Real.rpow_sub_one hx₀.ne',Real.Gamma_add_one hα.ne']
      field_simp [Real.Gamma_pos_of_pos hα |>.ne']
    rw [hPDF]
    have hh := mul_le_mul (mul_le_mul_of_nonneg_left hp hα.le) hD (div_nonneg (Real.exp_nonneg _) hΓ.le)
      (mul_nonneg hα.le (Real.rpow_nonneg hx₀.le _))
    apply le_trans _ hh
    unfold B k
    rw [show -2*(b+2) = -4+(-2*b) by ring,Real.exp_add]
    exact le_of_eq (by ring)
  have hMass : ENNReal.ofReal B*ENNReal.ofReal ((b+2*ε)-(b+ε)) ≤
      gammaMeasure α 1 (Icc (b+ε) (b+2*ε)) := by
    rw [gammaMeasure,withDensity_apply _ measurableSet_Icc,← Real.volume_Icc,← setLIntegral_const]
    exact setLIntegral_mono (measurable_gammaPDFReal α 1).ennreal_ofReal (fun x hx => ENNReal.ofReal_le_ofReal (hpdf x hx))
  have hh := ENNReal.toReal_mono (measure_ne_top _ _) hMass
  rw [ENNReal.toReal_mul,ENNReal.toReal_ofReal (by unfold B; positivity),show (b+2*ε)-(b+ε)=ε by ring,
    ENNReal.toReal_ofReal hε.le] at hh
  rw [Real.rpow_add_one hε.ne']
  apply le_trans _ hh
  unfold B
  exact le_of_eq (by ring)

end
end NeuralGeneralization.Agnostic
