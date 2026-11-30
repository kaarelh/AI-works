import NeuralGeneralization.AgnosticBoundedUpdateVariance
import NeuralGeneralization.AgnosticRawFixedTemperatureCenteredRisk
import NeuralGeneralization.GaussianTail

/-! A conditional sub-Gaussian label law pays the one-observation
variance penalty for a prediction bounded by two. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped ENNReal NNReal ProbabilityTheory
open GaussianTail

noncomputable section
set_option maxHeartbeats 6900000
set_option backward.isDefEq.respectTransparency false

theorem subgaussian_exp_square_of_mgf (μ : Measure ℝ) [IsProbabilityMeasure μ] {s a : ℝ}
    (_hs : 0 ≤ s) (ha : 0 ≤ a) (hA : 2*a*s ≤ 1/2)
    (h : ∀ t : ℝ, Integrable (fun y => Real.exp (t*y)) μ ∧
      (∫ y,Real.exp (t*y) ∂μ) ≤ Real.exp (s*t^2/2)) :
    Integrable (fun y => Real.exp (a*y^2)) μ ∧ (∫ y,Real.exp (a*y^2) ∂μ) ≤ 2 := by
  let g := gaussianReal 0 1
  let c := Real.sqrt (2*a)
  have hc : c^2 = 2*a := Real.sq_sqrt (by positivity)
  let f (y z : ℝ) := ENNReal.ofReal (Real.exp ((c*z)*y))
  have hMe : Measurable (Function.uncurry f) := by unfold Function.uncurry f; fun_prop
  have hG (y : ℝ) : (∫⁻ z,f y z ∂g) = ENNReal.ofReal (Real.exp (a*y^2)) := by
    have he (z : ℝ) : (c*z)*y = (c*y)*z := by ring
    unfold f
    simp_rw [he]
    rw [← ofReal_integral_eq_lintegral_ofReal (integrable_exp_mul_gaussianReal (c*y))
      (ae_of_all _ (fun _ => Real.exp_nonneg _))]
    change ENNReal.ofReal (mgf id g (c*y)) = _
    rw [show g = gaussianReal 0 1 from rfl,mgf_id_gaussianReal]
    congr 2
    push_cast
    rw [mul_pow,hc]
    ring
  have hF (z : ℝ) : (∫⁻ y,f y z ∂μ) ≤ ENNReal.ofReal (Real.exp ((s*a)*z^2)) := by
    unfold f
    rw [← ofReal_integral_eq_lintegral_ofReal (h (c*z)).1 (ae_of_all _ (fun _ => Real.exp_nonneg _))]
    have he : s*(c*z)^2/2 = (s*a)*z^2 := by rw [mul_pow,hc]; ring
    rw [← he]
    exact ENNReal.ofReal_le_ofReal (h (c*z)).2
  have hGsq : 0 < 1-2*(s*a)*(1:ℝ) := by nlinarith only [hA]
  have hg (z : ℝ) : 0 ≤ Real.exp ((s*a)*z^2) := Real.exp_nonneg _
  have hgI : Integrable (fun z => Real.exp ((s*a)*z^2)) g := by
    apply Integrable.of_integral_ne_zero
    unfold g
    rw [integral_exp_mul_sq_gaussianReal 1 (s*a) (by simpa only [NNReal.coe_one] using hGsq)]
    exact inv_ne_zero (Real.sqrt_pos.mpr (by simpa only [NNReal.coe_one] using hGsq)).ne'
  have hBound : (∫⁻ y,ENNReal.ofReal (Real.exp (a*y^2)) ∂μ) ≤ ENNReal.ofReal 2 := by
    simp_rw [← hG]
    rw [lintegral_lintegral_swap hMe.aemeasurable]
    apply (lintegral_mono hF).trans
    rw [← ofReal_integral_eq_lintegral_ofReal hgI (ae_of_all _ hg)]
    apply ENNReal.ofReal_le_ofReal
    unfold g
    rw [integral_exp_mul_sq_gaussianReal 1 (s*a) (by simpa only [NNReal.coe_one] using hGsq),NNReal.coe_one]
    rw [← one_div]
    apply (div_le_iff₀ (Real.sqrt_pos.mpr hGsq)).2
    have hh : (1/2:ℝ) ≤ Real.sqrt (1-2*(s*a)*1) := (Real.le_sqrt (by norm_num) hGsq.le).2
      (by nlinarith only [hA])
    linarith only [hh]
  have hI : Integrable (fun y => Real.exp (a*y^2)) μ := by
    refine ⟨(Real.measurable_exp.comp ((measurable_id.pow_const 2).const_mul a)).aestronglyMeasurable,?_⟩
    rw [HasFiniteIntegral]
    simpa only [Real.enorm_eq_ofReal_abs,abs_of_nonneg (Real.exp_nonneg _)] using
      hBound.trans_lt ENNReal.ofReal_lt_top
  refine ⟨hI,?_⟩
  rw [← ofReal_integral_eq_lintegral_ofReal hI (ae_of_all _ (fun _ => Real.exp_nonneg _))] at hBound
  exact (ENNReal.ofReal_le_ofReal_iff (by norm_num)).mp hBound

def boundedReadoutUpdatePenalty (T y : ℝ) : ℝ :=
  let x := (2+|y|)^2/T
  5*x*Real.exp x

theorem bounded_readout_update_penalty_noise (μ : Measure ℝ) [IsProbabilityMeasure μ]
    {s T b : ℝ} (hs : 0 ≤ s) (hT : 1024*(1+s) ≤ T) (hb : |b| ≤ 1)
    (h : ∀ t : ℝ, Integrable (fun y => Real.exp (t*y)) μ ∧
      (∫ y,Real.exp (t*y) ∂μ) ≤ Real.exp (s*t^2/2)) :
    Integrable (fun y => boundedReadoutUpdatePenalty T (b+y)) μ ∧
      (∫ y,boundedReadoutUpdatePenalty T (b+y) ∂μ) ≤ 1 := by
  have hT₀ : 0 < T := (by positivity : 0 < 1024*(1+s)).trans_le hT
  have hT₁ : 1024 ≤ T := by linarith only [hs,hT]
  let a := 34/T
  have ha : 0 ≤ a := by unfold a; positivity
  have hA : 2*a*s ≤ 1/2 := by
    have h : 2*a*s = (68*s)/T := by unfold a; ring
    rw [h]
    exact (div_le_iff₀ hT₀).2 (by linarith only [hs,hT])
  obtain ⟨hI,hI₁⟩ := subgaussian_exp_square_of_mgf μ hs ha hA h
  have hExp : Real.exp (306/T) ≤ 3/2 := by
    have hThird : 306/T ≤ 1/3 := (div_le_iff₀ hT₀).2 (by linarith only [hT₁])
    exact (Real.exp_le_exp.mpr hThird).trans (by
      have hh := Real.exp_bound_div_one_sub_of_interval (x := 1/3) (by norm_num) (by norm_num)
      exact hh.trans_eq (by norm_num))
  have hP (y : ℝ) : boundedReadoutUpdatePenalty T (b+y) ≤ (15/32)*Real.exp (a*y^2) := by
    let z := (2+|b+y|)^2/T
    have hz : 0 ≤ z := by unfold z; positivity
    have hZ : 17*z ≤ 306/T+a*y^2 := by
      have hAbs := (abs_add_le b y).trans (add_le_add_left hb _)
      have hb' : 2+|b+y| ≤ 3+|y| := by linarith only [hAbs]
      have hS := pow_le_pow_left₀ (by positivity : 0 ≤ 2+|b+y|) hb' 2
      have hSq : (3+|y|)^2 ≤ 18+2*y^2 := by
        rw [← sq_abs y]
        nlinarith only [sq_nonneg (|y|-3)]
      calc
        _ ≤ 17*((18+2*y^2)/T) := mul_le_mul_of_nonneg_left
          (div_le_div_of_nonneg_right (hS.trans hSq) hT₀.le) (by norm_num)
        _ = _ := by unfold a; ring
    have he : 16*z ≤ Real.exp (16*z) := by linarith only [Real.add_one_le_exp (16*z)]
    change 5*z*Real.exp z ≤ _
    calc
      _ ≤ (5/16:ℝ)*Real.exp (17*z) := by
        rw [show 17*z = 16*z+z by ring,Real.exp_add]
        have h := mul_le_mul_of_nonneg_right he (Real.exp_nonneg z)
        nlinarith only [h]
      _ ≤ (5/16:ℝ)*Real.exp (306/T+a*y^2) :=
        mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr hZ) (by norm_num)
      _ ≤ _ := by
        rw [Real.exp_add]
        have hh := mul_le_mul_of_nonneg_right hExp (Real.exp_nonneg (a*y^2))
        nlinarith only [hh]
  have hMe : Measurable (fun y => boundedReadoutUpdatePenalty T (b+y)) := by unfold boundedReadoutUpdatePenalty; fun_prop
  have hN (y : ℝ) : 0 ≤ boundedReadoutUpdatePenalty T (b+y) := by unfold boundedReadoutUpdatePenalty; positivity
  have hPI : Integrable (fun y => boundedReadoutUpdatePenalty T (b+y)) μ :=
    (hI.const_mul (15/32)).mono' hMe.aestronglyMeasurable
      (ae_of_all _ (fun y => by rw [Real.norm_of_nonneg (hN y)]; exact hP y))
  have hh := integral_mono hPI (hI.const_mul (15/32)) hP
  rw [integral_const_mul] at hh
  exact ⟨hPI,hh.trans (by linarith only [hI₁])⟩

end
end NeuralGeneralization.Agnostic
