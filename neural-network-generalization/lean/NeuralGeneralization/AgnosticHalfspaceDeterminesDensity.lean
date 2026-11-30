import Mathlib.MeasureTheory.Measure.CharacteristicFunction.Basic
import Mathlib.MeasureTheory.Measure.Decomposition.RadonNikodym

/-! Vanishing integrals over halfspaces force a real integrable
density to vanish. This works for arbitrary finite-dimensional input laws. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7500000

theorem ae_zero_of_halfspace_integrals {X : Type*}
    [NormedAddCommGroup X] [NormedSpace ℝ X] [CompleteSpace X] [SecondCountableTopology X]
    [MeasurableSpace X] [BorelSpace X]
    (μ : Measure X) [SigmaFinite μ] (f : X → ℝ) (hf : Measurable f) (hI : Integrable f μ)
    (h : ∀ (L : StrongDual ℝ X) a, (∫ x in {x | L x ≤ a},f x ∂μ) = 0) :
    f =ᵐ[μ] 0 := by
  let p (x : X) := max (f x) 0
  let q (x : X) := max (-f x) 0
  have hp₀ (x) : 0 ≤ p x := le_max_right _ _
  have hq₀ (x) : 0 ≤ q x := le_max_right _ _
  have hp : Measurable p := hf.max measurable_const
  have hq : Measurable q := hf.neg.max measurable_const
  have hpI : Integrable p μ := hI.norm.mono' hp.aestronglyMeasurable (ae_of_all _ fun x => by
    rw [Real.norm_of_nonneg (hp₀ x),Real.norm_eq_abs]
    exact max_le (le_abs_self _) (abs_nonneg _))
  have hqI : Integrable q μ := hI.norm.mono' hq.aestronglyMeasurable (ae_of_all _ fun x => by
    rw [Real.norm_of_nonneg (hq₀ x),Real.norm_eq_abs]
    exact max_le (neg_le_abs _) (abs_nonneg _))
  let ν := μ.withDensity (fun x => ENNReal.ofReal (p x))
  let ξ := μ.withDensity (fun x => ENNReal.ofReal (q x))
  letI : IsFiniteMeasure ν := isFiniteMeasure_withDensity_ofReal hpI.2
  letI : IsFiniteMeasure ξ := isFiniteMeasure_withDensity_ofReal hqI.2
  have hPt (x : X) : f x = p x-q x := by
    unfold p q
    rcases le_total 0 (f x) with hx | hx
    · rw [max_eq_left hx,max_eq_right (neg_nonpos.mpr hx),sub_zero]
    · rw [max_eq_right hx,max_eq_left (neg_nonneg.mpr hx),zero_sub,neg_neg]
  have hMap (L : StrongDual ℝ X) : ν.map L = ξ.map L := by
    apply Measure.ext_of_Iic
    intro a
    let S := {x | L x ≤ a}
    have hS : MeasurableSet S := measurableSet_le L.continuous.measurable measurable_const
    rw [Measure.map_apply L.continuous.measurable measurableSet_Iic,
      Measure.map_apply L.continuous.measurable measurableSet_Iic]
    change ν S=ξ S
    have he : (∫ x in S,p x ∂μ) = ∫ x in S,q x ∂μ := by
      have hh := h L a
      change (∫ x in S,f x ∂μ) = 0 at hh
      simp_rw [hPt] at hh
      rw [integral_sub (f := p) (g := q) hpI.integrableOn hqI.integrableOn] at hh
      exact sub_eq_zero.mp hh
    unfold ν ξ
    rw [withDensity_apply _ hS,withDensity_apply _ hS,
      ← ofReal_integral_eq_lintegral_ofReal hpI.integrableOn (ae_of_all _ hp₀),
      ← ofReal_integral_eq_lintegral_ofReal hqI.integrableOn (ae_of_all _ hq₀),he]
  have hν : ν = ξ := by
    apply Measure.ext_of_charFunDual
    funext L
    rw [charFunDual_eq_charFun_map_one,charFunDual_eq_charFun_map_one,hMap L]
  have hpq := (withDensity_eq_iff_of_sigmaFinite
    (ENNReal.measurable_ofReal.comp hp).aemeasurable (ENNReal.measurable_ofReal.comp hq).aemeasurable).mp hν
  filter_upwards [hpq] with x hx
  have he := congrArg ENNReal.toReal hx
  change (ENNReal.ofReal (p x)).toReal = (ENNReal.ofReal (q x)).toReal at he
  rw [ENNReal.toReal_ofReal (hp₀ x),ENNReal.toReal_ofReal (hq₀ x)] at he
  rw [hPt x,he,sub_self,Pi.zero_apply]

end
end NeuralGeneralization.Agnostic
