import NeuralGeneralization.AgnosticGaussianFiniteVarianceLoss
import NeuralGeneralization.AgnosticRawConditionalMean

/-! Squared distance controlled by risk above a common baseline. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8200000

theorem gaussian_relative_square_from_baseline {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun z => z.2^2) D) (f g : X → ℝ) (hf : Measurable f) (hg : Measurable g)
    (hF : Integrable (fun z => (f z.1-z.2)^2) D) (hG : Integrable (fun z => (g z.1-z.2)^2) D)
    {R₀ : ℝ} (hR₀ : R₀=0 ∨ ∃ f₀ : X → ℝ, Measurable f₀ ∧ RawConditionalMean D f₀ ∧ R₀=risk D f₀) :
    gaussianPopulationSquare D (fun x => f x-g x) ≤ 2*(risk D f-R₀)+2*(risk D g-R₀) := by
  let H (z : X × ℝ) := (f z.1-g z.1)^2
  have hH : Measurable H := ((hf.sub hg).comp measurable_fst).pow_const 2
  rcases hR₀ with rfl | ⟨f₀,hf₀,hMean,rfl⟩
  · have hPt (z : X × ℝ) : H z ≤ 2*(f z.1-z.2)^2+2*(g z.1-z.2)^2 := by
      unfold H
      nlinarith only [sq_nonneg (f z.1+g z.1-2*z.2)]
    have hB : Integrable (fun z => 2*(f z.1-z.2)^2+2*(g z.1-z.2)^2) D :=
      (hF.const_mul 2).add (hG.const_mul 2)
    have hI := hB.mono' hH.aestronglyMeasurable (ae_of_all _ fun z => by
      change ‖H z‖ ≤ _
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      exact hPt z)
    have h := integral_mono hI hB hPt
    rw [integral_add (f := fun z : X × ℝ => 2*(f z.1-z.2)^2) (g := fun z : X × ℝ => 2*(g z.1-z.2)^2)
      (hF.const_mul 2) (hG.const_mul 2),integral_const_mul,integral_const_mul] at h
    simpa only [H,gaussianPopulationSquare,risk,sub_zero] using h
  · obtain ⟨_,hI,hRf⟩ := raw_conditional_mean_risk D hY hf₀ hMean f hf hF
    obtain ⟨_,hJ,hRg⟩ := raw_conditional_mean_risk D hY hf₀ hMean g hg hG
    let μ := D.map Prod.fst
    let A (x : X) := (f x-f₀ x)^2
    let B (x : X) := (g x-f₀ x)^2
    let C (x : X) := (f x-g x)^2
    have hA : Integrable A μ := hI
    have hB : Integrable B μ := hJ
    have hC : Measurable C := (hf.sub hg).pow_const 2
    have hPt (x : X) : C x ≤ 2*A x+2*B x := by
      unfold A B C
      nlinarith only [sq_nonneg (f x+g x-2*f₀ x)]
    have hD : Integrable (fun x => 2*A x+2*B x) μ := (hA.const_mul 2).add (hB.const_mul 2)
    have hCI := hD.mono' hC.aestronglyMeasurable (ae_of_all _ fun x => by
      change ‖C x‖ ≤ _
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      exact hPt x)
    have h := integral_mono hCI hD hPt
    rw [integral_add (f := fun x => 2*A x) (g := fun x => 2*B x)
      (hA.const_mul 2) (hB.const_mul 2),integral_const_mul,integral_const_mul] at h
    have hMap : (∫ z,H z ∂D) = ∫ x,C x ∂μ :=
      (integral_map measurable_fst.aemeasurable hC.aestronglyMeasurable).symm
    change gaussianPopulationSquare D (fun x => f x-g x) = _ at hMap
    rw [hMap]
    apply h.trans_eq
    change risk D f = risk D f₀ + ∫ x,A x ∂μ at hRf
    change risk D g = risk D f₀ + ∫ x,B x ∂μ at hRg
    linarith only [hRf,hRg]

end
end NeuralGeneralization.Agnostic
