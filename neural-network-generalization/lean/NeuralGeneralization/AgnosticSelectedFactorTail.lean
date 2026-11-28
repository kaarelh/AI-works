import NeuralGeneralization.AgnosticCoordinateSplit
import Mathlib.MeasureTheory.Integral.Bochner.Basic

/-! A gate-dependent selection of at most M coordinates costs only M
factor-tail probabilities, by conditioning on the selector. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4000000

def selectedFactorBad {G F I : Type*} (E : Set G) (A : G → Finset I)
    (b : I → F → ℝ) (K : ℝ) : Set (G × F) :=
  {z | z.1 ∈ E ∧ ∃ i ∈ A z.1, K < |b i z.2|}

theorem selected_factor_bad_measurable {G F I : Type*} [MeasurableSpace G] [MeasurableSpace F]
    [Fintype I] [DecidableEq I] {E : Set G} (hE : MeasurableSet E) {A : G → Finset I}
    [MeasurableSpace (Finset I)] [MeasurableSingletonClass (Finset I)] (hA : Measurable A)
    {b : I → F → ℝ} (hb : ∀ i, Measurable (b i)) (K : ℝ) :
    MeasurableSet (selectedFactorBad E A b K) := by
  have hS : selectedFactorBad E A b K =
      Prod.fst ⁻¹' E ∩ ⋃ i : I, (A ∘ Prod.fst) ⁻¹' {a | i ∈ a} ∩
        (b i ∘ Prod.snd) ⁻¹' {x | K < |x|} := by
    ext z
    simp [selectedFactorBad]
  rw [hS]
  exact (hE.preimage measurable_fst).inter (MeasurableSet.iUnion fun i =>
    ((Set.to_countable _).measurableSet.preimage (hA.comp measurable_fst)).inter
      ((measurableSet_lt measurable_const continuous_abs.measurable).preimage ((hb i).comp measurable_snd)))

theorem selected_factor_bad_tail {G F I : Type*} [MeasurableSpace G] [MeasurableSpace F]
    [Fintype I] [DecidableEq I] (μ : Measure G) (ν : Measure F)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ν] {E : Set G} (hE : MeasurableSet E)
    {A : G → Finset I} [MeasurableSpace (Finset I)] [MeasurableSingletonClass (Finset I)]
    (hA : Measurable A) {b : I → F → ℝ} (hb : ∀ i, Measurable (b i)) {K p : ℝ} (hp : 0 ≤ p)
    {M : ℕ} (hCount : ∀ g ∈ E, (A g).card ≤ M)
    (hTail : ∀ i, ν.real {f | K < |b i f|} ≤ p) :
    (μ.prod ν).real (selectedFactorBad E A b K) ≤ (M:ℝ)*p := by
  let B := selectedFactorBad E A b K
  have hB : MeasurableSet B := selected_factor_bad_measurable hE hA hb K
  have hMp : 0 ≤ (M:ℝ)*p := by positivity
  have hg (g : G) : ν.real (Prod.mk g ⁻¹' B) ≤ (M:ℝ)*p := by
    by_cases hg : g ∈ E
    · have he : Prod.mk g ⁻¹' B = ⋃ i ∈ A g,{f | K < |b i f|} := by
        ext f
        simp [B,selectedFactorBad,hg]
      rw [he]
      apply (measureReal_biUnion_finset_le _ _).trans
      apply (Finset.sum_le_sum (fun i _ => hTail i)).trans
      rw [Finset.sum_const,nsmul_eq_mul]
      exact mul_le_mul_of_nonneg_right (by exact_mod_cast hCount g hg) hp
    · have he : Prod.mk g ⁻¹' B = ∅ := by
        ext f
        simp [B,selectedFactorBad,hg]
      rw [he,measureReal_empty]
      exact hMp
  have hN (g : G) : ν (Prod.mk g ⁻¹' B) ≤ ENNReal.ofReal ((M:ℝ)*p) :=
    (ENNReal.le_ofReal_iff_toReal_le (measure_ne_top _ _) hMp).2 (hg g)
  change ((μ.prod ν) B).toReal ≤ _
  apply ENNReal.toReal_le_of_le_ofReal hMp
  rw [Measure.prod_apply hB]
  exact (lintegral_mono hN).trans_eq (by simp)

theorem abs_tail_le_abs_integral_div {F : Type*} [MeasurableSpace F] (ν : Measure F)
    [IsProbabilityMeasure ν] {b : F → ℝ} (hb : Integrable (fun f => |b f|) ν)
    {K : ℝ} (hK : 0 < K) :
    ν.real {f | K < |b f|} ≤ (∫ f,|b f| ∂ν)/K := by
  have hB := mul_meas_ge_le_integral_of_nonneg (μ := ν) (f := fun f => |b f|)
    (ae_of_all _ (fun _ => abs_nonneg _)) hb K
  apply (le_div_iff₀ hK).mpr
  rw [mul_comm]
  have hSub : {f : F | K < |b f|} ⊆ {f | K ≤ |b f|} := by
    intro f hf
    show K ≤ |b f|
    exact (show K < |b f| from hf).le
  exact (mul_le_mul_of_nonneg_left (measureReal_mono hSub) hK.le).trans hB

end
end NeuralGeneralization.Agnostic
