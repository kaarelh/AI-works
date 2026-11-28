import NeuralGeneralization.AgnosticAsinhRawMoments
import NeuralGeneralization.AgnosticReluPriorMoments

/-! Symmetry of the untransformed Gaussian factors centers the native
sinh-normal readout at every input. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set BatchTwoContinuous
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3000000

def rawAsinhVarianceBound : ℝ := (96*(1+Real.log 2))^2

theorem shared_asinh_raw_output_centered {d N H : ℕ} (hN : 0 < N) {ν a θ : ℝ}
    (hν : 0 < ν) (hθ : 0 < θ) :
    let μ := sharedRawPrior d N H ν a θ
    let U := sharedAsinhRawEnvelope (d := d) (N := N) (H := H)
    let f := sharedAsinhRawOutput (d := d) (N := N) (H := H)
    Integrable U μ ∧ ∀ x, Integrable (fun w => (f w x)^2) μ ∧
      (∫ w,f w x ∂μ) = 0 ∧ (∫ w,(f w x)^2 ∂μ) ≤ rawAsinhVarianceBound := by
  intro μ U f
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  have hMom : Integrable (fun w => (U w)^2) μ ∧
      (∫ w,(U w)^2 ∂μ) ≤ rawAsinhVarianceBound := by
    simpa only [Nat.mul_one,Nat.cast_one,show (1:ℝ)+1=2 by norm_num,rawAsinhVarianceBound] using
      (shared_asinh_envelope_moment (d := d) (H := H) (a := a) hN (k := 1) (by decide) hν hθ)
  have hU : Measurable U := sharedAsinhRawEnvelope_measurable
  have hUI : Integrable U μ := by
    apply (hMom.1.add (integrable_const (1:ℝ))).mono' hU.aestronglyMeasurable
    apply ae_of_all
    intro w
    rw [Real.norm_of_nonneg (sharedAsinhRawEnvelope_nonneg w)]
    change U w ≤ (U w)^2+1
    nlinarith only [sq_nonneg (U w-1)]
  refine ⟨hUI,?_⟩
  intro x
  have hf : Measurable (fun w => f w x) := by
    let F (w : SharedRawLatents d N H) := (w,x)
    have hF : Measurable F := measurable_id.prodMk measurable_const
    change Measurable (Function.uncurry f ∘ F)
    exact (sharedAsinhRawOutput_measurable (d := d) (N := N) (H := H)).comp hF
  have hBound (w : SharedRawLatents d N H) : |f w x| ≤ U w := sharedAsinhRawOutput_le_envelope w x
  have hF₁ : Integrable (fun w => f w x) μ :=
    hUI.mono' hf.aestronglyMeasurable (ae_of_all _ fun w => by rw [Real.norm_eq_abs]; exact hBound w)
  have hSq (w : SharedRawLatents d N H) : (f w x)^2 ≤ (U w)^2 := by
    rw [← sq_abs (f w x)]
    exact pow_le_pow_left₀ (abs_nonneg _) (hBound w) _
  have hF₂ : Integrable (fun w => (f w x)^2) μ :=
    hMom.1.mono' (hf.pow_const 2).aestronglyMeasurable
      (ae_of_all _ fun w => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hSq w)
  refine ⟨hF₂,?_,(integral_mono hF₂ hMom.1 hSq).trans hMom.2⟩
  let η (w : SharedRawLatents d N H) := (w.1,-w.2)
  have hη : Measurable η := measurable_fst.prodMk measurable_snd.neg
  let G := Measure.pi (fun _ : Fin (N+1) => gaussianReal 0 1)
  have hG : G.map (fun g : Fin (N+1) → ℝ => -g) = G := by
    have h := Measure.pi_map_pi (μ := fun _ : Fin (N+1) => gaussianReal 0 1)
      (f := fun _ => fun z : ℝ => -z) (fun _ => (measurable_neg : Measurable (fun z : ℝ => -z)).aemeasurable)
    change G.map (fun g : Fin (N+1) → ℝ => fun i => -g i) = G
    simpa only [gaussianReal_map_neg,neg_zero,G] using h
  have hMap : μ.map η = μ := by
    let ξ := μ.map Prod.fst
    letI : IsProbabilityMeasure ξ := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
    have hPart : μ = ξ.prod G := by
      unfold ξ μ G
      rw [sharedRawPrior_eq_parts,Measure.map_fst_prod,measure_univ,one_smul]
    rw [hPart]
    change (ξ.prod G).map (Prod.map id (fun g : Fin (N+1) → ℝ => -g)) = ξ.prod G
    rw [← Measure.map_prod_map ξ G measurable_id measurable_neg,Measure.map_id,hG]
  have hFm : AEStronglyMeasurable (fun w => f w x) (μ.map η) := by
    rw [hMap]
    exact hF₁.aestronglyMeasurable
  have hInt := integral_map hη.aemeasurable hFm
  rw [hMap] at hInt
  have hEq (w : SharedRawLatents d N H) : f (η w) x = -f w x := by
    change sharedAsinhRawOutput (w.1,-w.2) x = -sharedAsinhRawOutput w x
    unfold sharedAsinhRawOutput
    simp only [Pi.neg_apply,Real.arsinh_neg,mul_neg,neg_mul,Finset.sum_neg_distrib,neg_add_rev]
    ring
  change (∫ w,f w x ∂μ) = ∫ w,f (η w) x ∂μ at hInt
  simp_rw [hEq] at hInt
  rw [integral_neg] at hInt
  linarith only [hInt]

end
end NeuralGeneralization.Agnostic
