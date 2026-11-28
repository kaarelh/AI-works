import NeuralGeneralization.AgnosticGammaGaussian
import NeuralGeneralization.AgnosticGammaSumLaw
import Mathlib.Analysis.SpecialFunctions.Integrals.Basic

/-! Small deleted-gate moments and width-uniform retained-gate
probabilities for the Student-hidden prior's gamma gates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6300000

theorem gamma_reciprocal_small_shape :
    ∃ C > (0:ℝ), ∀ a ∈ Ioc (0:ℝ) 1, (Real.Gamma a)⁻¹ ≤ C*a := by
  have hc := Real.differentiableOn_Gamma_Ioi.continuousOn
  obtain ⟨u,hu,hMin⟩ := (isCompact_Icc (a := (1:ℝ)) (b := 2)).exists_isMinOn
    (nonempty_Icc.mpr (by norm_num)) (hc.mono (fun _ hx => zero_lt_one.trans_le hx.1))
  have hG := Real.Gamma_pos_of_pos (zero_lt_one.trans_le hu.1)
  refine ⟨(Real.Gamma u)⁻¹,inv_pos.mpr hG,?_⟩
  intro a ha
  have hMid : a+1 ∈ Icc (1:ℝ) 2 := ⟨by linarith only [ha.1],by linarith only [ha.2]⟩
  have h := inv_anti₀ hG (hMin hMid)
  rw [Real.Gamma_add_one ha.1.ne',mul_inv] at h
  have hh := mul_le_mul_of_nonneg_right h ha.1.le
  rwa [mul_comm (a⁻¹),mul_assoc,inv_mul_cancel₀ ha.1.ne',mul_one] at hh

theorem gamma_small_power_setIntegral {a p b : ℝ} (ha : 0 < a) (hp : 0 ≤ p) (hb : 0 < b) :
    (∫ x in Ioc (0:ℝ) b,x^p ∂gammaMeasure a 1) ≤ b^(a+p)/(Real.Gamma a*(a+p)) := by
  let G := (Real.Gamma a)⁻¹
  let r := a+p-1
  have hA : 0 < a+p := add_pos_of_pos_of_nonneg ha hp
  have hr : -1 < r := by unfold r; linarith only [hA]
  have hG : 0 < G := inv_pos.mpr (Real.Gamma_pos_of_pos ha)
  have hI : IntegrableOn (fun x : ℝ => x^r) (Ioc (0:ℝ) b) :=
    (intervalIntegral.intervalIntegrable_rpow' (a := 0) (b := b) hr).1
  have hDom : IntegrableOn (fun x : ℝ => G*x^r) (Ioc (0:ℝ) b) := hI.const_mul _
  let f (x : ℝ) := (gammaPDF a 1 x).toReal*x^p
  have hf : Measurable f :=
    ((measurable_gammaPDFReal a 1).ennreal_ofReal).ennreal_toReal.mul ((Real.continuous_rpow_const hp).measurable)
  have hP (x : ℝ) (hx : x ∈ Ioc (0:ℝ) b) : 0 ≤ f x ∧ f x ≤ G*x^r := by
    refine ⟨mul_nonneg ENNReal.toReal_nonneg (Real.rpow_nonneg hx.1.le _),?_⟩
    unfold f gammaPDF
    rw [ENNReal.toReal_ofReal (gammaPDFReal_nonneg ha (by norm_num) _), gammaPDFReal,if_pos hx.1.le,
      Real.one_rpow,one_div,one_mul]
    have h := Real.exp_le_one_iff.mpr (neg_nonpos.mpr hx.1.le)
    have hh := mul_le_mul_of_nonneg_right (mul_le_of_le_one_right
      (show 0 ≤ G*x^(a-1) by positivity [Real.rpow_nonneg hx.1.le (a-1)]) (by simpa only [one_mul] using h))
      (Real.rpow_nonneg hx.1.le p)
    apply hh.trans_eq
    rw [mul_assoc,← Real.rpow_add hx.1]
    congr 2
    unfold r
    ring
  have hFI : IntegrableOn f (Ioc (0:ℝ) b) :=
    hDom.mono' hf.aestronglyMeasurable (by
      filter_upwards [ae_restrict_mem measurableSet_Ioc] with x hx
      rw [Real.norm_of_nonneg (hP x hx).1]
      exact (hP x hx).2)
  rw [gammaMeasure,restrict_withDensity measurableSet_Ioc]
  change (∫ x : ℝ,x^p ∂(volume.restrict (Ioc (0:ℝ) b)).withDensity
    (fun x => ENNReal.ofReal (gammaPDFReal a 1 x))) ≤ _
  rw [integral_withDensity_eq_integral_toReal_smul ((measurable_gammaPDFReal a 1).ennreal_ofReal)
    (ae_of_all _ (fun _ => ENNReal.ofReal_lt_top))]
  change (∫ x in Ioc (0:ℝ) b,f x) ≤ _
  apply (setIntegral_mono_on hFI hDom measurableSet_Ioc (fun x hx => (hP x hx).2)).trans_eq
  rw [integral_const_mul,← intervalIntegral.integral_of_le hb.le,integral_rpow (Or.inl hr),
    show r+1 = a+p by unfold r; ring,Real.zero_rpow hA.ne',sub_zero]
  unfold G
  simp only [div_eq_mul_inv,mul_inv]
  ring

theorem gamma_small_gate_moments :
    ∃ C > (0:ℝ), ∀ a ∈ Ioc (0:ℝ) 1, ∀ {p b : ℝ}, 0 < p → 0 < b → b ≤ 1 →
      Integrable ((Ioc (0:ℝ) b).indicator (fun x => x^p)) (gammaMeasure a 1) ∧
      (∫ x in Ioc (0:ℝ) b,x^p ∂gammaMeasure a 1) ≤ C*a*b^p/p := by
  obtain ⟨C,hC,hBound⟩ := gamma_reciprocal_small_shape
  refine ⟨C,hC,fun a ha p b hp hb hb₁ => ?_⟩
  have hInt := (gammaGate_rpow_moment (k := p) ha.1 (by norm_num : (0:ℝ) < 1)
    (add_pos ha.1 hp)).1
  refine ⟨hInt.indicator measurableSet_Ioc,?_⟩
  apply (gamma_small_power_setIntegral ha.1 hp.le hb).trans
  have hG := hBound a ha
  have hP : b^a*b^p ≤ b^p := mul_le_of_le_one_left (Real.rpow_nonneg hb.le p)
    (Real.rpow_le_one hb.le hb₁ ha.1.le)
  have hh := mul_le_mul hG hP (show 0 ≤ b^a*b^p by positivity) (mul_nonneg hC.le ha.1.le)
  calc
    b^(a+p)/(Real.Gamma a*(a+p)) = ((Real.Gamma a)⁻¹*(b^a*b^p))/(a+p) := by
      simp only [Real.rpow_add hb,div_eq_mul_inv,mul_inv]
      ring
    _ ≤ C*a*b^p/(a+p) := div_le_div_of_nonneg_right hh (by positivity [ha.1])
    _ ≤ _ := div_le_div_of_nonneg_left (by positivity [ha.1]) hp (by linarith only [ha.1])

theorem gamma_small_total_mass {a b : ℝ} (ha : 0 < a) (hb : 0 < b) :
    (gammaMeasure a 1).real (Ioc (0:ℝ) b) ≤ b^a/Real.Gamma (a+1) := by
  have h := gamma_small_power_setIntegral (a := a) (p := 0) (b := b) ha le_rfl hb
  rw [Real.Gamma_add_one ha.ne',mul_comm a]
  simpa [measureReal_def] using h

private theorem gamma_mass_le_density_integral {a : ℝ} (ha : 0 < a) {S : Set ℝ} (hS : MeasurableSet S)
    (F : ℝ → ℝ) (hFI : IntegrableOn F S) (hB : ∀ x ∈ S,gammaPDFReal a 1 x ≤ F x) :
    (gammaMeasure a 1).real S ≤ ∫ x in S,F x := by
  letI := isProbabilityMeasure_gammaMeasure ha (by norm_num : (0:ℝ) < 1)
  have h0 : 0 ≤ᵐ[volume.restrict S] F := by
    filter_upwards [ae_restrict_mem hS] with x hx
    exact (gammaPDFReal_nonneg ha (by norm_num) x).trans (hB x hx)
  have hL : gammaMeasure a 1 S ≤ ENNReal.ofReal (∫ x in S,F x) := by
    rw [gammaMeasure,withDensity_apply _ hS,ofReal_integral_eq_lintegral_ofReal hFI h0]
    exact setLIntegral_mono' hS (fun x hx => ENNReal.ofReal_le_ofReal (hB x hx))
  have hI : 0 ≤ (∫ x in S,F x) := integral_nonneg_of_ae h0
  exact (ENNReal.toReal_mono ENNReal.ofReal_ne_top hL).trans_eq (ENNReal.toReal_ofReal hI)

theorem gamma_small_shape_retention :
    ∃ C > (0:ℝ), ∀ a ∈ Ioc (0:ℝ) 1,
      (∀ b > 0, b ≤ 1 →
        (gammaMeasure a 1).real (Ioi b) ≤ C*a*(1+Real.log (1/b))) ∧
      ∀ b ≥ 1, (gammaMeasure a 1).real (Ioi b) ≤ C*a*Real.exp (-b) := by
  obtain ⟨C,hC,hRecip⟩ := gamma_reciprocal_small_shape
  refine ⟨C,hC,?_⟩
  intro a ha
  have ha₀ : 0 < a := ha.1
  have ha₁ : a ≤ 1 := ha.2
  let G := (Real.Gamma a)⁻¹
  have hG : 0 ≤ G := inv_nonneg.mpr (Real.Gamma_pos_of_pos ha₀).le
  letI := isProbabilityMeasure_gammaMeasure ha₀ (by norm_num : (0:ℝ) < 1)
  have hLarge (b : ℝ) (hb : 1 ≤ b) :
      (gammaMeasure a 1).real (Ioi b) ≤ G*Real.exp (-b) := by
    have hBound (x : ℝ) (hx : x ∈ Ioi b) : gammaPDFReal a 1 x ≤ G*Real.exp (-x) := by
      have hx₁ : 1 ≤ x := hb.trans hx.le
      have hx₀ : 0 ≤ x := zero_le_one.trans hx₁
      rw [gammaPDFReal,if_pos hx₀,Real.one_rpow,one_div,one_mul]
      have hh : x^(a-1) ≤ 1 := Real.rpow_le_one_of_one_le_of_nonpos hx₁ (sub_nonpos.mpr ha₁)
      exact mul_le_mul_of_nonneg_right (mul_le_of_le_one_right hG hh) (Real.exp_nonneg _)
    have h := gamma_mass_le_density_integral ha₀ measurableSet_Ioi (fun x => G*Real.exp (-x))
      ((integrableOn_exp_neg_Ioi b).const_mul G) hBound
    rwa [integral_const_mul,integral_exp_neg_Ioi] at h
  refine ⟨?_,fun b hb => (hLarge b hb).trans (mul_le_mul_of_nonneg_right (hRecip a ha) (Real.exp_nonneg _))⟩
  intro b hb hb₁
  have hSmall : (gammaMeasure a 1).real (Ioc b 1) ≤ G*Real.log (1/b) := by
    have hBound (x : ℝ) (hx : x ∈ Ioc b 1) : gammaPDFReal a 1 x ≤ G*x⁻¹ := by
      have hx₀ := hb.trans hx.1
      rw [gammaPDFReal,if_pos hx₀.le,Real.one_rpow,one_div,one_mul]
      have hh : x^(a-1) ≤ x⁻¹ := by
        rw [← Real.rpow_neg_one]
        exact Real.rpow_le_rpow_of_exponent_ge hx₀ hx.2 (by linarith only [ha₀])
      exact (mul_le_of_le_one_right (mul_nonneg hG (Real.rpow_nonneg hx₀.le _))
        (Real.exp_le_one_iff.mpr (neg_nonpos.mpr hx₀.le))).trans (mul_le_mul_of_nonneg_left hh hG)
    have hc : ContinuousOn (fun x : ℝ => x⁻¹) (uIcc b 1) := by
      apply continuousOn_id.inv₀
      intro x hx
      rw [uIcc_of_le hb₁] at hx
      exact (hb.trans_le hx.1).ne'
    have hi : IntegrableOn (fun x : ℝ => x⁻¹) (Ioc b 1) := hc.intervalIntegrable.1
    have h := gamma_mass_le_density_integral ha₀ measurableSet_Ioc (fun x => G*x⁻¹)
      (hi.const_mul G) hBound
    rwa [integral_const_mul,← intervalIntegral.integral_of_le hb₁,integral_inv_of_pos hb zero_lt_one] at h
  rw [← Ioc_union_Ioi_eq_Ioi hb₁]
  apply (measureReal_union_le _ _).trans
  have hL := hLarge 1 le_rfl
  have hE : Real.exp (-(1:ℝ)) ≤ 1 := Real.exp_le_one_iff.mpr (by norm_num)
  have hX := hL.trans (mul_le_of_le_one_right hG hE)
  have hLog : 0 ≤ Real.log (1/b) := Real.log_nonneg ((le_div_iff₀ hb).2 (by simpa only [one_mul] using hb₁))
  exact (add_le_add hSmall hX).trans ((le_of_eq (by ring)).trans
    (mul_le_mul_of_nonneg_right (hRecip a ha) (by positivity)))

end
end NeuralGeneralization.Agnostic
