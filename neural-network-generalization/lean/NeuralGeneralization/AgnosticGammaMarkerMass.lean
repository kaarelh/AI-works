import NeuralGeneralization.AgnosticGammaLaw
import Mathlib.Analysis.SpecialFunctions.Gamma.Deriv

/-! The small-shape gamma gate law charges intervals about selected
positive centers at a rate proportional to the gate shape. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 2300000

theorem gamma_marker_density_lower {A L U : ℝ} (hA : 0 < A) (hL : 0 < L) (hLU : L ≤ U) :
    ∃ c : ℝ, 0 < c ∧ ∀ a ∈ Ioc (0:ℝ) A, ∀ x ∈ Icc L U, c*a ≤ gammaPDFReal a 1 x := by
  have hcont := Real.differentiableOn_Gamma_Ioi.continuousOn
  obtain ⟨M,hM,hMax⟩ := (isCompact_Icc (a := (1:ℝ)) (b := A+1)).exists_isMaxOn
    (nonempty_Icc.mpr (by linarith only [hA]))
    (hcont.mono (fun x hx => zero_lt_one.trans_le hx.1))
  have hG : 0 < Real.Gamma M := Real.Gamma_pos_of_pos (zero_lt_one.trans_le hM.1)
  have hU := hL.trans_le hLU
  let R := min 1 (L^A)
  let c := R*Real.exp (-U)/(U*Real.Gamma M)
  have hR : 0 < R := lt_min zero_lt_one (Real.rpow_pos_of_pos hL _)
  refine ⟨c,by unfold c; positivity,?_⟩
  intro a ha x hx
  have hx₀ := hL.trans_le hx.1
  have hGa := Real.Gamma_pos_of_pos ha.1
  have hGa₁ := Real.Gamma_pos_of_pos (by linarith only [ha.1] : 0 < a+1)
  have hG' : Real.Gamma (a+1) ≤ Real.Gamma M :=
    hMax ⟨by linarith only [ha.1],by linarith only [ha.2]⟩
  have hXa : R ≤ x^a := by
    by_cases h : 1 ≤ x
    · exact (min_le_left _ _).trans (Real.one_le_rpow h ha.1.le)
    exact (min_le_right _ _).trans ((Real.rpow_le_rpow hL.le hx.1 hA.le).trans
      (Real.rpow_le_rpow_of_exponent_ge hx₀ (le_of_not_ge h) ha.2))
  have hExp : Real.exp (-U) ≤ Real.exp (-x) := Real.exp_le_exp.mpr (neg_le_neg hx.2)
  have hDen : x*Real.Gamma (a+1) ≤ U*Real.Gamma M := mul_le_mul hx.2 hG' hGa₁.le hU.le
  have hB : c ≤ x^a*Real.exp (-x)/(x*Real.Gamma (a+1)) := by
    unfold c
    exact div_le_div₀ (by positivity) (mul_le_mul hXa hExp (by positivity) (by positivity))
      (mul_pos hx₀ hGa₁) hDen
  have hd : gammaPDFReal a 1 x = (x^a*Real.exp (-x)/(x*Real.Gamma (a+1)))*a := by
    rw [gammaPDFReal,if_pos hx₀.le,Real.one_rpow,one_mul,Real.rpow_sub hx₀,Real.rpow_one,Real.Gamma_add_one ha.1.ne']
    field_simp [ha.1.ne',hx₀.ne',hGa.ne']
  exact hd ▸ mul_le_mul_of_nonneg_right hB ha.1.le

theorem gamma_marker_interval_lower {A L U : ℝ} (hA : 0 < A) (hL : 0 < L) (hLU : L ≤ U) :
    ∃ c : ℝ, 0 < c ∧ ∀ a ∈ Ioc (0:ℝ) A, ∀ l u : ℝ, L ≤ l → l ≤ u → u ≤ U →
      c*a*(u-l) ≤ (gammaMeasure a 1).real (Icc l u) := by
  obtain ⟨c,hc,hDen⟩ := gamma_marker_density_lower hA hL hLU
  refine ⟨c,hc,?_⟩
  intro a ha l u hl hlu hu
  letI : IsProbabilityMeasure (gammaMeasure a 1) :=
    isProbabilityMeasure_gammaMeasure ha.1 (by norm_num)
  have hMass : ENNReal.ofReal (c*a)*ENNReal.ofReal (u-l) ≤ gammaMeasure a 1 (Icc l u) := by
    rw [gammaMeasure,withDensity_apply _ measurableSet_Icc,← Real.volume_Icc,← setLIntegral_const]
    apply setLIntegral_mono (measurable_gammaPDFReal a 1).ennreal_ofReal
    intro x hx
    exact ENNReal.ofReal_le_ofReal (hDen a ha x ⟨hl.trans hx.1,hx.2.trans hu⟩)
  have h := ENNReal.toReal_mono (measure_ne_top (gammaMeasure a 1) _) hMass
  rwa [ENNReal.toReal_mul,ENNReal.toReal_ofReal (mul_nonneg hc.le ha.1.le),
    ENNReal.toReal_ofReal (sub_nonneg.mpr hlu)] at h

theorem gamma_marker_near_one {A : ℝ} (hA : 0 < A) :
    ∃ c : ℝ, 0 < c ∧ ∀ (N : ℕ), 0 < N → ∀ ε ∈ Ioc (0:ℝ) (1/2),
      c*ε/(N:ℝ) ≤ (gammaMeasure (A/(N:ℝ)) 1).real (Icc (1-ε) (1+ε)) := by
  obtain ⟨k,hk,hMass⟩ := gamma_marker_interval_lower hA (show (0:ℝ) < 1/2 by norm_num)
    (show (1:ℝ)/2 ≤ 3/2 by norm_num)
  refine ⟨2*k*A,by positivity,?_⟩
  intro N hN ε hε
  have hN₁ : (1:ℝ) ≤ N := by exact_mod_cast hN
  have h := hMass (A/(N:ℝ)) ⟨by positivity,div_le_self hA.le hN₁⟩ (1-ε) (1+ε)
    (by linarith only [hε.2]) (by linarith only [hε.1]) (by linarith only [hε.2])
  exact (le_of_eq (by ring)).trans h

end
end NeuralGeneralization.Agnostic
