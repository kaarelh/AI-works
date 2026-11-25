import NeuralGeneralization.AgnosticCompilerRisk
import NeuralGeneralization.AgnosticGibbsTail

/-! Deterministic comparison steps in the raw width-only oracle. The
supported-comparison bound and the existence of the compilation law are
the two distinct inputs from the paper. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set

noncomputable section

def rawPosterior {X W : Type*} [MeasurableSpace W] {n : ℕ} (μ : Measure W)
    (z : W → X → ℝ) (s : Fin n → X × ℝ) (T : ℝ) : Measure W :=
  gibbs μ (fun w => empiricalRisk s (z w)) (T/n)

def rawPrediction {X W : Type*} [MeasurableSpace W] {n : ℕ} (μ : Measure W)
    (z : W → X → ℝ) (s : Fin n → X × ℝ) (T : ℝ) : X → ℝ :=
  rawMean (rawPosterior μ z s T) z

/-- This posterior uses the residual sum of squares divided by (T), as in
the Student-hidden/Dirichlet-readout paper. -/
theorem rawPosterior_likelihood_exponent {X W : Type*} {n : ℕ}
    (hn : 0 < n) (z : W → X → ℝ) (s : Fin n → X × ℝ) (T : ℝ) (w : W) :
    lossWeight (fun w => empiricalRisk s (z w)) (T/n) w =
      Real.exp (-(∑ i, (z w (s i).1 - (s i).2)^2)/T) := by
  unfold lossWeight empiricalRisk
  congr 1
  have hnR : (n : ℝ) ≠ 0 := by exact_mod_cast hn.ne'
  by_cases hT : T = 0
  · simp [hT]
  · field_simp

/-- Dividing both observations and outputs by a common proof scale and
dividing the temperature by its square leaves the raw likelihood unchanged. -/
theorem lossWeight_normalization {X W : Type*} {n : ℕ}
    (z : W → X → ℝ) (s : Fin n → X × ℝ) (M t : ℝ) (hM : M ≠ 0) (w : W) :
    lossWeight
        (fun u => empiricalRisk (fun i => ((s i).1,(s i).2/M)) (fun x => z u x/M))
        (t/M^2) w =
      lossWeight (fun u => empiricalRisk s (z u)) t w := by
  unfold lossWeight empiricalRisk
  congr 1
  simp_rw [← sub_div, div_pow, ← Finset.sum_div]
  by_cases ht : t = 0
  · simp [ht]
  · by_cases hn : (n : ℝ) = 0
    · simp [hn]
    · field_simp [hM, ht, hn]

/-- The coefficient-one, coefficient-free reduction for the actual
prediction. The hypotheses expose precisely the supported-comparison
oracle and the compiler's risk and cost certificates. -/
theorem raw_width_comparison {X W ι : Type*} [MeasurableSpace X] [MeasurableSpace W]
    [Nonempty ι] {n : ℕ} (μ : Measure W) (D : Measure (X × ℝ))
    (samples : Measure (Fin n → X × ℝ)) (z : W → X → ℝ) (g : ι → X → ℝ)
    (T cutoff resource approximation transfer : ℝ) (complexity : Measure W → ℝ)
    (hT : 0 ≤ T)
    (hsupported : ∀ (ρ : Measure W), IsProbabilityMeasure ρ →
      (∀ᵐ w ∂ρ, ∀ x, |z w x| ≤ cutoff) →
      (∫ s, risk D (rawPrediction μ z s T) ∂samples) ≤
        (∫ w, risk D (z w) ∂ρ) + T * complexity ρ / (n+1) + transfer)
    (hcompiler : ∀ i, ∃ ρ : Measure W, IsProbabilityMeasure ρ ∧
      (∀ᵐ w ∂ρ, ∀ x, |z w x| ≤ cutoff) ∧
      (∫ w, risk D (z w) ∂ρ) ≤ risk D (g i) + approximation ∧ complexity ρ ≤ resource) :
    (∫ s, risk D (rawPrediction μ z s T) ∂samples) ≤
      sInf (range (fun i => risk D (g i))) + (approximation + T*resource/(n+1)+transfer) := by
  apply le_comparator_inf (fun i => risk D (g i))
  intro i
  obtain ⟨ρ, hp, hcap, hcomp, hcost⟩ := hcompiler i
  have h := hsupported ρ hp hcap
  have hN : 0 ≤ (n : ℝ) + 1 := by positivity
  have he := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hcost hT) hN
  linarith

end
end NeuralGeneralization.Agnostic
