import NeuralGeneralization.AgnosticGammaSumLaw
import Mathlib.Analysis.SpecialFunctions.Gamma.Deriv

/-! Fractional gate moments for the power-readout family. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set

noncomputable section
set_option maxHeartbeats 2400000

def positivePartPower (α x : ℝ) : ℝ := (max 0 x)^α

theorem positivePartPower_measurable {α : ℝ} (hα : 0 ≤ α) : Measurable (positivePartPower α) :=
  (Real.continuous_rpow_const hα).measurable.comp (measurable_const.max measurable_id)

theorem positivePartPower_nonneg (α x : ℝ) : 0 ≤ positivePartPower α x :=
  Real.rpow_nonneg (le_max_left _ _) _

theorem gamma_positivePartPower_moment {a r α : ℝ} (ha : 0 < a) (hr : 0 < r)
    (hα : 0 < α) :
    Integrable (positivePartPower α) (gammaMeasure a r) ∧
      (∫ x, positivePartPower α x ∂gammaMeasure a r) =
        Real.Gamma (a+α)/(Real.Gamma a*r^α) := by
  obtain ⟨hI,hM⟩ := gammaGate_rpow_moment ha hr (show 0 < a+α by positivity)
  have he : (fun x : ℝ => x^α) =ᵐ[gammaMeasure a r] positivePartPower α := by
    filter_upwards [gamma_gate_nonnegative_ae a r] with x hx
    simp only [positivePartPower,max_eq_right hx]
  exact ⟨hI.congr he,(integral_congr_ae he).symm.trans hM⟩

/-- The moment is linear in the shape on the whole small-shape range. -/
theorem gamma_positivePartPower_linear {α : ℝ} (hα : 0 < α) :
    ∃ C : ℝ, 0 < C ∧ ∀ a ∈ Ioc (0:ℝ) 1,
      (∫ x, positivePartPower α x ∂gammaMeasure a 1) ≤ C*a := by
  have hc : ContinuousOn Real.Gamma (Ioi 0) := Real.differentiableOn_Gamma_Ioi.continuousOn
  obtain ⟨m,hm,hmin⟩ := (isCompact_Icc (a := (1:ℝ)) (b := 2)).exists_isMinOn
    (nonempty_Icc.mpr (by norm_num)) (hc.mono fun _ hx => zero_lt_one.trans_le hx.1)
  obtain ⟨M,hM,hmax⟩ := (isCompact_Icc (a := α) (b := α+1)).exists_isMaxOn
    (nonempty_Icc.mpr (by linarith)) (hc.mono fun _ hx => hα.trans_le hx.1)
  have hm' : 0 < Real.Gamma m := Real.Gamma_pos_of_pos (zero_lt_one.trans_le hm.1)
  have hM' : 0 < Real.Gamma M := Real.Gamma_pos_of_pos (hα.trans_le hM.1)
  refine ⟨Real.Gamma M/Real.Gamma m,div_pos hM' hm',?_⟩
  intro a ha
  rw [(gamma_positivePartPower_moment ha.1 (by norm_num : (0:ℝ)<1) hα).2,Real.one_rpow,mul_one]
  have h₁ : a+1 ∈ Icc (1:ℝ) 2 := ⟨by linarith only [ha.1],by linarith only [ha.2]⟩
  have h₂ : a+α ∈ Icc α (α+1) := ⟨by linarith only [ha.1],by linarith only [ha.2]⟩
  have h := Real.Gamma_pos_of_pos (show 0 < a+α by positivity [ha.1])
  have he : Real.Gamma a = Real.Gamma (a+1)/a := by
    rw [Real.Gamma_add_one ha.1.ne',mul_div_cancel_left₀ _ ha.1.ne']
  rw [he,div_div_eq_mul_div]
  calc
    _ = Real.Gamma (a+α)/Real.Gamma (a+1)*a := by ring
    _ ≤ _ := mul_le_mul_of_nonneg_right
      ((div_le_div_of_nonneg_left h.le hm' (hmin h₁)).trans
        (div_le_div_of_nonneg_right (hmax h₂) hm'.le)) ha.1.le

end
end NeuralGeneralization.Agnostic
