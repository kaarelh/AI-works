import NeuralGeneralization.AgnosticEmpiricalSetConcentration
import Mathlib.MeasureTheory.Integral.Bochner.ContinuousLinearMap

/-! Pushforward of bounded, nonnegative observation weights. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling
open scoped NNReal ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6200000

variable {Ω : Type*} [MeasurableSpace Ω]

def weightedInputMeasure (D : Measure Ω) (X : Ω → ℝ) (w : Ω → ℝ≥0) : Measure ℝ :=
  (D.withDensity fun z => (w z : ℝ≥0∞)).map X

theorem weighted_input_measure_le (D : Measure Ω) (X : Ω → ℝ) (hX : Measurable X)
    (w : Ω → ℝ≥0) (hB : ∀ᵐ z ∂D, w z ≤ 1) :
    weightedInputMeasure D X w ≤ D.map X := by
  have hD := withDensity_mono (μ := D) (g := fun _ => 1)
    (hB.mono fun z hz => (show (w z : ℝ≥0∞) ≤ (1 : ℝ≥0∞) by exact_mod_cast hz))
  rw [show (fun _ : Ω => (1:ℝ≥0∞)) = 1 from rfl,withDensity_one] at hD
  exact Measure.map_mono hD hX

theorem weighted_input_measure_finite (D : Measure Ω) [IsFiniteMeasure D]
    (X : Ω → ℝ) (hX : Measurable X) (w : Ω → ℝ≥0) (hB : ∀ᵐ z ∂D, w z ≤ 1) :
    IsFiniteMeasure (weightedInputMeasure D X w) :=
  isFiniteMeasure_of_le (D.map X) (weighted_input_measure_le D X hX w hB)

theorem weighted_input_integral (D : Measure Ω) (X : Ω → ℝ) (hX : Measurable X)
    (w : Ω → ℝ≥0) (hw : Measurable w) (f : ℝ → ℝ) (hf : Measurable f) :
    (∫ x,f x ∂weightedInputMeasure D X w) = ∫ z,(w z : ℝ)*f (X z) ∂D := by
  unfold weightedInputMeasure
  rw [integral_map hX.aemeasurable hf.aestronglyMeasurable]
  exact integral_withDensity_eq_integral_smul hw (f ∘ X)

theorem weighted_input_real (D : Measure Ω) (X : Ω → ℝ) (hX : Measurable X)
    (w : Ω → ℝ≥0) (hw : Measurable w) (B : Set ℝ) (hB : MeasurableSet B) :
    (weightedInputMeasure D X w).real B = ∫ z,(X ⁻¹' B).indicator (fun z => (w z : ℝ)) z ∂D := by
  have h := weighted_input_integral D X hX w hw (B.indicator fun _ => (1:ℝ))
    (measurable_const.indicator hB)
  rw [integral_indicator hB,setIntegral_const,smul_eq_mul,mul_one] at h
  rw [h]
  apply integral_congr_ae
  exact ae_of_all _ fun z => by by_cases hz : X z ∈ B <;> simp [Set.indicator,hz]

end
end NeuralGeneralization.Agnostic
