import NeuralGeneralization.AgnosticGaussianWidthNormalization

/-! The population loss is transferred from clipped labels to the
original joint distribution. The same bound applies to the raw mean. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6000000

theorem gaussian_width_original_risk_transfer {d N r : ℕ} (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (π : Measure (Weights d N r)) [IsProbabilityMeasure π] {M u : ℝ} (hM : 0 < M)
    (hu : 0 ≤ u) (hTail : Integrable (fun z => (z.2-clip M z.2)^2) D)
    (hU : (∫ z,(z.2-clip M z.2)^2 ∂D) ≤ u^2)
    (hRI : Integrable (fun w => risk (D.map (gaussianWidthNormalizeLabel M))
      (gaussianWidthPrediction M⁻¹ w)) π) :
    let f := output (d := d) (N := N) (r := r) Real.tanh
    let R := ∫ w,risk (D.map (gaussianWidthNormalizeLabel M)) (gaussianWidthPrediction M⁻¹ w) ∂π
    let B := (Real.sqrt (M^2*R)+u)^2
    (∫ w,risk D (f w) ∂π) ≤ B ∧ risk D (rawMean π f) ≤ B := by
  intro f R B
  let C (z : RealInput d × ℝ) := clip M z.2
  have hC : Measurable C := measurable_const.max (measurable_const.min measurable_snd)
  have hf : Measurable (fun p : Weights d N r × RealInput d => f p.1 p.2) :=
    (continuous_output_joint tanh_lipschitzWith.continuous).measurable
  let j (p : Weights d N r × (RealInput d × ℝ)) := f p.1 p.2.1
  let C' (p : Weights d N r × (RealInput d × ℝ)) := C p.2
  let Y (p : Weights d N r × (RealInput d × ℝ)) := p.2.2
  have hj : Measurable j := hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))
  have hC' : Measurable C' := hC.comp measurable_snd
  have hY : Measurable Y := measurable_snd.comp measurable_snd
  let J (p : Weights d N r × (RealInput d × ℝ)) := (j p-C' p)^2
  have hJ : Measurable J := (hj.sub hC').pow_const 2
  have hJi (w : Weights d N r) : Integrable (fun z => J (w,z)) D := by
    let Q := Real.sqrt (allScaleOperatorNormSq w)
    have hm : Measurable (fun z : RealInput d × ℝ => J (w,z)) :=
      hJ.comp (measurable_const.prodMk measurable_id)
    apply (integrable_const ((Q+M)^2)).mono' hm.aestronglyMeasurable
    refine ae_of_all _ fun z => ?_
    have hb : |C z| ≤ M := by
      unfold C clip
      exact abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM]) (min_le_left _ _)⟩
    have h := pow_le_pow_left₀ (abs_nonneg (f w z.1-C z))
      ((abs_sub (f w z.1) (C z)).trans (add_le_add (gaussian_native_readout_bound hN w le_rfl z.1) hb)) 2
    rw [sq_abs] at h
    change ‖(f w z.1-C z)^2‖ ≤ _
    rwa [Real.norm_of_nonneg (sq_nonneg _)]
  have hNum (w : Weights d N r) :
      (∫ z,J (w,z) ∂D) = M^2*risk (D.map (gaussianWidthNormalizeLabel M))
        (gaussianWidthPrediction M⁻¹ w) :=
    (gaussian_width_normalized_risk D (f w) (continuous_output_input tanh_lipschitzWith.continuous w).measurable hM).symm
  have hJI : Integrable J (π.prod D) := by
    apply (integrable_prod_iff hJ.aestronglyMeasurable).mpr
    refine ⟨ae_of_all _ hJi,?_⟩
    have he : (fun w => ∫ z,‖J (w,z)‖ ∂D) =
        fun w => M^2*risk (D.map (gaussianWidthNormalizeLabel M)) (gaussianWidthPrediction M⁻¹ w) := by
      funext w
      have he' (z : RealInput d × ℝ) : ‖J (w,z)‖ = J (w,z) := Real.norm_of_nonneg (sq_nonneg _)
      simp only [he',hNum]
    rw [he]
    exact hRI.const_mul _
  have hJR : (∫ p,J p ∂π.prod D) = M^2*R := by
    rw [integral_prod J hJI]
    simp only [hNum,integral_const_mul]
    rfl
  have heTail : (fun p => (C' p-Y p)^2) = (fun z : RealInput d × ℝ => (z.2-clip M z.2)^2) ∘ Prod.snd := by
    funext p
    change (clip M p.2.2-p.2.2)^2 = (p.2.2-clip M p.2.2)^2
    ring
  have hTI : Integrable (fun p => (C' p-Y p)^2) (π.prod D) :=
    heTail.symm ▸ measurePreserving_snd.integrable_comp_of_integrable hTail
  have hTU : (∫ p,(C' p-Y p)^2 ∂π.prod D) ≤ u^2 := by
    rw [heTail]
    have hP : MeasurePreserving (Prod.snd : Weights d N r × (RealInput d × ℝ) → RealInput d × ℝ)
        (π.prod D) D := measurePreserving_snd
    have hMe : AEStronglyMeasurable (fun z : RealInput d × ℝ => (z.2-clip M z.2)^2) D :=
      ((measurable_snd.sub hC).pow_const 2).aestronglyMeasurable
    have h := integral_map hP.measurable.aemeasurable
      (f := fun z : RealInput d × ℝ => (z.2-clip M z.2)^2) (hP.map_eq.symm ▸ hMe)
    rw [hP.map_eq] at h
    exact h.symm.trans_le hU
  obtain ⟨hI,hTrans⟩ := gaussian_width_risk_change_labels (π.prod D) j C' Y hj hC' hY hJI hTI hu hTU
  change (∫ p,(j p-Y p)^2 ∂π.prod D) ≤ (Real.sqrt (∫ p,J p ∂π.prod D)+u)^2 at hTrans
  rw [hJR] at hTrans
  have hRisk : (∫ w,risk D (f w) ∂π) ≤ B := by
    have hInt := integral_prod (fun p => (j p-Y p)^2) hI
    change (∫ p,(j p-Y p)^2 ∂π.prod D) = ∫ w,risk D (f w) ∂π at hInt
    exact hInt.symm.trans_le hTrans
  exact ⟨hRisk,(rawMean_le_expected_risk_joint π D f hf hI).2.trans hRisk⟩

end
end NeuralGeneralization.Agnostic
