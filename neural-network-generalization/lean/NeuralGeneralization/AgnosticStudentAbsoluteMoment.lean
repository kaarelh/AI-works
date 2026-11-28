import NeuralGeneralization.AgnosticSharedRawPrior
import NeuralGeneralization.AgnosticGammaSumLaw

/-! The native Student factors have a finite first absolute moment at
every scale when the degrees of freedom exceed one. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory

noncomputable section

theorem centeredStudent_integrable_id {ν : ℝ} (hν : 1 < ν) (a : ℝ) :
    Integrable (fun x : ℝ => x) (centeredStudent ν a) := by
  let μ := gaussianReal 0 1
  let γ := gammaMeasure (ν/2) (ν/2)
  let f := fun p : ℝ × ℝ => a*p.1/Real.sqrt p.2
  have hν₂ : 0 < ν/2 := by linarith only [hν]
  letI : IsProbabilityMeasure γ := isProbabilityMeasure_gammaMeasure hν₂ hν₂
  have hG : Integrable (fun x : ℝ => a*x) μ :=
    ((memLp_id_gaussianReal' (μ := 0) (v := 1) 1 (by norm_num)).integrable (by norm_num)).const_mul a
  have hInv : Integrable (fun g : ℝ => (Real.sqrt g)⁻¹) γ := by
    have h := (gammaGate_rpow_moment (k := -(1/2:ℝ)) hν₂ hν₂ (by linarith only [hν])).1
    apply h.congr
    filter_upwards [gamma_gate_nonnegative_ae (ν/2) (ν/2)] with x hx
    rw [Real.rpow_neg hx,Real.sqrt_eq_rpow]
  have hF : Measurable f := by unfold f; fun_prop
  apply (integrable_map_measure measurable_id.aestronglyMeasurable hF.aemeasurable).mpr
  change Integrable (fun p : ℝ × ℝ => a*p.1/Real.sqrt p.2) (μ.prod γ)
  simpa only [div_eq_mul_inv] using hG.mul_prod hInv

theorem centeredStudent_integrable_abs {ν : ℝ} (hν : 1 < ν) (a : ℝ) :
    Integrable (fun x : ℝ => |x|) (centeredStudent ν a) :=
  (centeredStudent_integrable_id hν a).abs

end
end NeuralGeneralization.Agnostic
