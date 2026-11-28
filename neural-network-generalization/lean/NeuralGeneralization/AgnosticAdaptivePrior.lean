import Mathlib.Probability.IdentDistrib
import NeuralGeneralization.AgnosticReluObjectiveTail

/-! Gaussian energy moments for an abstract learner. The energy may
describe a Gaussian block of a larger parameter space. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open scoped NNReal

noncomputable section
set_option maxHeartbeats 1200000

/-- The adaptive oracle uses only the distribution of the energy
under the prior. Equality of its pushforward law with a scaled
chi-square law supplies the tilted polynomial moment and entropy bound. -/
theorem adaptive_prior_energy_moments {W : Type*} [MeasurableSpace W]
    (μ : Measure W) (Q : W → ℝ) (hQ : Measurable Q) (D r : ℕ)
    {s : ℝ≥0} (hs : 0 < (s:ℝ)) (hs1 : (s:ℝ) ≤ 1) {D₀ : ℝ}
    (hD₀ : (s:ℝ)*(D:ℝ) ≤ D₀) (hr : 0 < r)
    (hLaw : μ.map Q = (isotropic s).map (squareEnergy (I := Fin D))) :
    let H := fun w => Real.exp (Q w/(4*(s:ℝ)))
    let F := fun w => H w*(1+(Q w)^r)
    Integrable H μ ∧ Real.log (∫ w, H w ∂μ) = (D:ℝ)*Real.log 2/2 ∧
      Integrable F μ ∧ (∫ w, F w ∂μ) ≤
        Real.exp ((D:ℝ)*Real.log 2/2)*(1+(2*D₀+4*(r:ℝ))^r) := by
  intro H F
  have hId : IdentDistrib Q (squareEnergy (I := Fin D)) μ (isotropic s) :=
    ⟨hQ.aemeasurable,squareEnergy_continuous.measurable.aemeasurable,hLaw⟩
  let h (q : ℝ) := Real.exp (q/(4*(s:ℝ)))
  let f (q : ℝ) := h q*(1+q^r)
  have hM : Measurable h := Real.measurable_exp.comp (measurable_id.div_const _)
  have hf : Measurable f := hM.mul (measurable_const.add (measurable_id.pow_const _))
  obtain ⟨hHi,hHlog⟩ := isotropic_quarter_log_mgf (I := Fin D) s hs
  obtain ⟨hFi,hFb⟩ := isotropic_quarter_weighted_power (I := Fin D) s hs hr
  have hH := hId.comp hM
  have hF := hId.comp hf
  refine ⟨hH.integrable_iff.mpr hHi,?_,hF.integrable_iff.mpr hFi,?_⟩
  · change Real.log (∫ w, (h ∘ Q) w ∂μ) = _
    rw [hH.integral_eq]
    simpa only [Function.comp_apply,h,Fintype.card_fin] using hHlog
  change (∫ w, (f ∘ Q) w ∂μ) ≤ _
  rw [hF.integral_eq]
  have hb : 2*(s:ℝ)*((D:ℝ)+2*(r:ℝ)) ≤ 2*D₀+4*(r:ℝ) := by
    nlinarith only [hD₀,mul_le_mul_of_nonneg_right hs1 (Nat.cast_nonneg (α := ℝ) r)]
  apply (show (∫ w, (f ∘ squareEnergy) w ∂isotropic s) ≤
      Real.exp ((D:ℝ)*Real.log 2/2)*(1+(2*(s:ℝ)*((D:ℝ)+2*(r:ℝ)))^r) from
    by simpa only [Function.comp_apply,f,h,Fintype.card_fin] using hFb).trans
  gcongr

end
end NeuralGeneralization.Agnostic
