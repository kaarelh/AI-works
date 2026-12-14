import NeuralGeneralization.AgnosticIndependentLevyDensity
import NeuralGeneralization.AgnosticGammaLaw
import Mathlib.Analysis.SpecialFunctions.Integrals.Basic

/-! Laplace exponent of the gamma part of the hidden increment.
The density e^{-rx}/x is identified from the actual gamma law. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Real
noncomputable section

theorem gamma_levy_laplace_integral {r s : ℝ} (hr : 0 < r) (hs : 0 ≤ s) :
    (∫ x : ℝ in Ioi 0,(1-Real.exp (-s*x))*Real.exp (-r*x)/x) = Real.log ((r+s)/r) := by
  let A := volume.restrict (Ioc r (r+s))
  let B := volume.restrict (Ioi (0:ℝ))
  have hab : r ≤ r+s := le_add_of_nonneg_right hs
  have hI : Integrable (Function.uncurry (fun u x : ℝ => Real.exp (-u*x))) (A.prod B) := by
    have hD := (integrableOn_exp_mul_Ioi (neg_lt_zero.mpr hr) 0).comp_snd A
    apply hD.mono' (by fun_prop)
    filter_upwards [Measure.quasiMeasurePreserving_fst.ae (ae_restrict_mem (μ := volume) measurableSet_Ioc),
      Measure.quasiMeasurePreserving_snd.ae (ae_restrict_mem (μ := volume) measurableSet_Ioi)] with z hu hx
    change ‖Real.exp (-z.1*z.2)‖ ≤ Real.exp (-r*z.2)
    rw [Real.norm_of_nonneg (Real.exp_nonneg _)]
    exact Real.exp_le_exp.2 (mul_le_mul_of_nonneg_right (neg_le_neg hu.1.le) hx.le)
  have hSwap := integral_integral_swap hI
  have inner (x : ℝ) (hx : x ∈ Ioi (0:ℝ)) :
      (∫ u, Real.exp (-u*x) ∂A) = (1-Real.exp (-s*x))*Real.exp (-r*x)/x := by
    change (∫ u in Ioc r (r+s), Real.exp (-u*x)) = _
    rw [← intervalIntegral.integral_of_le hab]
    have h := intervalIntegral.mul_integral_comp_mul_right (a := r) (b := r+s) (f := Real.exp) (-x)
    rw [integral_exp] at h
    simp_rw [show ∀ u : ℝ, u * -x = -u*x by intro u; ring] at h
    rw [show -(r+s)*x = -r*x+(-s*x) by ring, Real.exp_add] at h
    apply (eq_div_iff (ne_of_gt hx)).2
    nlinarith only [h]
  have outer (u : ℝ) (hu : u ∈ Ioc r (r+s)) : (∫ x, Real.exp (-u*x) ∂B) = u⁻¹ := by
    unfold B
    rw [integral_exp_mul_Ioi (neg_lt_zero.mpr (hr.trans hu.1))]
    simp
  calc
    _ = ∫ x, ∫ u, Real.exp (-u*x) ∂A ∂B := (setIntegral_congr_fun measurableSet_Ioi inner).symm
    _ = ∫ u, ∫ x, Real.exp (-u*x) ∂B ∂A := hSwap.symm
    _ = ∫ u in Ioc r (r+s), u⁻¹ := setIntegral_congr_fun measurableSet_Ioc outer
    _ = _ := by rw [← intervalIntegral.integral_of_le hab,integral_inv_of_pos hr (hr.trans_le hab)]

theorem gamma_hidden_levy_laplace {α r s : ℝ} (hα : 0 < α) (hr : 0 < r) (hs : 0 ≤ s) :
    (∫ z, Real.exp (-s*z) ∂ProbabilityTheory.gammaMeasure α r) =
      Real.exp (-α*∫ x : ℝ in Ioi 0,(1-Real.exp (-s*x))*Real.exp (-r*x)/x) := by
  rw [(gammaGate_mgf hα hr (show -s < r by linarith only [hr,hs])).2,gamma_levy_laplace_integral hr hs,
    sub_neg_eq_add,Real.rpow_def_of_pos (div_pos hr (by positivity))]
  rw [Real.log_div hr.ne' (by positivity : r+s ≠ 0),Real.log_div (by positivity : r+s ≠ 0) hr.ne']
  congr 1
  ring

end
end NeuralGeneralization.Agnostic
