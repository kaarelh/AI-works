import NeuralGeneralization.AgnosticEntropyProducts
import NeuralGeneralization.BatchTwoOnlineIIDMeasure
import Mathlib.Probability.Kernel.Composition.IntegralCompProd

/-! Dropping the finite component index preserves averaged moments and
can only decrease the relative entropy against a common reference. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory
open scoped BigOperators ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

variable {I X : Type*} [Fintype I] [Nonempty I] [MeasurableSpace I]
  [MeasurableSingletonClass I] [MeasurableSpace X]

/-- The component selector for a finite family of probability measures. -/
def finiteLawKernel (q : I → Measure X) : Kernel I X :=
  ⟨q,measurable_of_finite q⟩

instance finiteLawKernel_markov (q : I → Measure X) [∀ i, IsProbabilityMeasure (q i)] :
    IsMarkovKernel (finiteLawKernel q) := ⟨fun i => inferInstanceAs (IsProbabilityMeasure (q i))⟩

/-- The uniform mixture of the component laws. -/
def finiteLawMixture (q : I → Measure X) [∀ i, IsProbabilityMeasure (q i)] : Measure X :=
  ((BatchTwoOnline.uniformLaw I) ⊗ₘ finiteLawKernel q).snd

instance finiteLawMixture_probability (q : I → Measure X) [∀ i, IsProbabilityMeasure (q i)] :
    IsProbabilityMeasure (finiteLawMixture q) := by
  unfold finiteLawMixture
  infer_instance

theorem finite_law_mixture_integral (q : I → Measure X) [∀ i, IsProbabilityMeasure (q i)]
    {f : X → ℝ} (hf : Measurable f) (hI : ∀ i, Integrable f (q i)) :
    Integrable f (finiteLawMixture q) ∧
      (∫ x,f x ∂finiteLawMixture q) = SquaredSampling.finiteMean (fun i => ∫ x,f x ∂q i) := by
  let U := BatchTwoOnline.uniformLaw I
  let κ := finiteLawKernel q
  let m := U ⊗ₘ κ
  have hI' : Integrable (fun z : I × X => f z.2) m := by
    apply (Measure.integrable_compProd_iff ((hf.comp measurable_snd).aestronglyMeasurable)).mpr
    refine ⟨ae_of_all _ hI,?_⟩
    exact Integrable.of_finite
  have hMeas : AEStronglyMeasurable f (finiteLawMixture q) := hf.aestronglyMeasurable
  have hEq := integral_map (μ := m) measurable_snd.aemeasurable hMeas
  have hIf := (integrable_map_measure (μ := m) hMeas measurable_snd.aemeasurable).mpr hI'
  change (∫ x,f x ∂finiteLawMixture q) = ∫ z,f z.2 ∂m at hEq
  rw [hEq,Measure.integral_compProd hI']
  exact ⟨hIf,BatchTwoOnline.uniformLaw_integral _⟩

theorem finite_law_mixture_entropy [StandardBorelSpace X] [Nonempty X]
    (q : I → Measure X) [∀ i, IsProbabilityMeasure (q i)]
    (μ : Measure X) [IsProbabilityMeasure μ] {B : ℝ≥0∞}
    (hB : ∀ i, klDiv (q i) μ ≤ B) : klDiv (finiteLawMixture q) μ ≤ B := by
  let U := BatchTwoOnline.uniformLaw I
  let κ := finiteLawKernel q
  let m := U ⊗ₘ κ
  have hS : (U ⊗ₘ Kernel.const I μ).snd = μ := by
    rw [Measure.compProd_const,Measure.snd_prod]
  have h := RobustEntropy.klDiv_map_le m (U ⊗ₘ Kernel.const I μ) measurable_snd
  change klDiv (finiteLawMixture q) (U ⊗ₘ Kernel.const I μ).snd ≤ _ at h
  rw [hS,RobustEntropy.klDiv_compProd_same_left_eq_lintegral] at h
  apply h.trans
  have h' : (∫⁻ i,klDiv (q i) μ ∂U) ≤ ∫⁻ _ : I,B ∂U :=
    lintegral_mono hB
  simp only [lintegral_const,measure_univ,mul_one] at h'
  simpa only [κ,finiteLawKernel,Kernel.coe_mk,Kernel.const_apply] using h'

end
end NeuralGeneralization.Agnostic
