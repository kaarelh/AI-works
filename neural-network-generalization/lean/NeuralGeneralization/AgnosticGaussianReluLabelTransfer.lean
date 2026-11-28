import NeuralGeneralization.AgnosticGaussianReluLabelScaling
import NeuralGeneralization.AgnosticGaussianWidthRiskTransfer
import NeuralGeneralization.AgnosticGaussianFiniteVarianceLoss
import NeuralGeneralization.AgnosticReluOracleReduction

/-! Transport bounded-label ReLU estimates to the original observations
and the ordinary raw posterior under a marginal label-tail bound. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8200000

theorem shallow_gaussian_relu_transfer_normalized_risk {d n N : ℕ} (hd : 0 < d) (hN : 0 < N)
    (S : Fin n → RealInput d × ℝ) (hX : ∀ i j, |(S i).1 j| ≤ 1)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    {ν M l u : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) (hM : 1 ≤ M) (hl : 0 < l) (hu : 0 ≤ u)
    (hY : ∀ i, |(S i).2| ≤ M)
    (hTail : Integrable (fun z => (z.2-clip M z.2)^2) D)
    (hU : (∫ z,(z.2-clip M z.2)^2 ∂D) ≤ u^2) :
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let S' (i : Fin n) := gaussianWidthNormalizeLabel M (S i)
    let D' := D.map (gaussianWidthNormalizeLabel M)
    let π' := gibbs (smallPrior d N 0 (Real.sqrt ((ν/M)/N))) (fun w => empiricalRisk S' (f w)) (2*l*(ν/M)/N)
    let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M*l)*ν/N)
    let R' := ∫ w,risk D' (f w) ∂π'
    let B := (M*Real.sqrt R'+u)^2
    risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧ (∫ w,risk D (f w) ∂π) ≤ B := by
  intro f S' D' π' π R' B
  let a := Real.sqrt M
  let T (w : Weights d N 0) := a • w
  let σ := Real.sqrt (ν/N)
  let σ' := Real.sqrt ((ν/M)/N)
  let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
  let τ := 2*(M*l)*ν/N
  let τ' := 2*l*(ν/M)/N
  have hMp : 0 < M := zero_lt_one.trans_le hM
  have ha : 0 < a := Real.sqrt_pos.2 hMp
  have ha₂ : a^2 = M := Real.sq_sqrt hMp.le
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hσ' : 0 < σ' := by unfold σ'; positivity
  have hσ₂ : (σ')^2 = (ν/M)/N := Real.sq_sqrt (by positivity)
  have hScl : (N:ℝ)*(σ')^2 ≤ 1 := by
    rw [hσ₂,mul_div_cancel₀ _ hN'.ne']
    exact (div_le_self hν.le hM).trans hν₁
  have ht : 0 < τ := by unfold τ; positivity
  have ht' : 0 < τ' := by unfold τ'; positivity
  have hτ' : 2*l*(σ')^2 = τ' := by rw [hσ₂]; unfold τ'; ring
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hf : Measurable (fun p : Weights d N 0 × RealInput d => f p.1 p.2) :=
    (continuous_output_joint hφ).measurable
  have hLoss (V : Fin n → RealInput d × ℝ) :
      Measurable (fun w : Weights d N 0 => empiricalRisk V (f w)) :=
    (Finset.measurable_sum _ (fun i _ =>
      (((continuous_output_weights hφ (V i).1).measurable.sub_const (V i).2).pow_const 2))).div_const _
  have hNonneg (V : Fin n → RealInput d × ℝ) (w : Weights d N 0) : 0 ≤ empiricalRisk V (f w) :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  letI : IsProbabilityMeasure π := gibbs_probability (smallPrior d N 0 σ) (hLoss S) (hNonneg S) ht
  letI : IsProbabilityMeasure π' := gibbs_probability
    (smallPrior d N 0 σ') (hLoss S') (hNonneg S') ht'
  letI : IsProbabilityMeasure D' :=
    Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hUnit := gaussian_width_normalized_unitData D hD hMp
  have hX' : ∀ i j, |(S' i).1 j| ≤ 1 := hX
  have hYI : Integrable (fun z : RealInput d × ℝ => z.2^2) D' := by
    apply (integrable_const (1:ℝ)).mono' (measurable_snd.pow_const 2).aestronglyMeasurable
    exact hUnit.mono fun z hz => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hz.2 2
  obtain ⟨_,_,hQI⟩ := relu_gibbs_energy_envelope_integrable (r := 0) hd hN hσ' hScl hl S' hX'
  rw [hτ'] at hQI
  have hR' : Integrable (fun w => risk D' (f w)) π' :=
    (shallow_gaussian_joint_population_loss hd hN D' (hUnit.mono fun _ h => h.1) hYI π' hQI).1
  have hPost : MeasurePreserving T π' π := shallow_gaussian_relu_label_normalization hd hN S hν hMp hY
  let C (w : Weights d N 0) := risk D' (fun x => M⁻¹*f w x)
  let G (p : Weights d N 0 × (RealInput d × ℝ)) := (M⁻¹*f p.1 p.2.1-p.2.2)^2
  have hG : Measurable G :=
    (((hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).const_mul _).sub
      (measurable_snd.comp measurable_snd)).pow_const 2
  have hC : Measurable C := hG.stronglyMeasurable.integral_prod_right'.measurable
  have hEq (w : Weights d N 0) : (fun x => M⁻¹*f (T w) x) = f w := by
    funext x
    change M⁻¹*f (a • w) x = f w x
    rw [show f (a • w) x = a^2*f w x from shallow_relu_output_smul w x ha.le,ha₂,
      ← mul_assoc,inv_mul_cancel₀ hMp.ne',one_mul]
  have hEqC : C ∘ T = fun w => risk D' (f w) := funext fun w => by
    change risk D' (fun x => M⁻¹*f (T w) x) = _
    rw [hEq]
  have hRI : Integrable C π := by
    rw [← hPost.map_eq]
    apply (integrable_map_measure hC.aestronglyMeasurable hPost.aemeasurable).2
    rwa [hEqC]
  have hCR : (∫ w,C w ∂π) = R' := by
    rw [← hPost.map_eq,integral_map hPost.aemeasurable hC.aestronglyMeasurable]
    change (∫ w,(C ∘ T) w ∂π') = _
    rw [hEqC]
  have hClip (w : Weights d N 0) : Integrable (fun z => (f w z.1-clip M z.2)^2) D := by
    have hMeas : Measurable (fun z : RealInput d × ℝ => (f w z.1-clip M z.2)^2) :=
      ((((continuous_output_input hφ w).measurable.comp measurable_fst).sub
        (measurable_const.max (measurable_const.min measurable_snd))).pow_const 2)
    apply (integrable_const ((Q w+M)^2)).mono' hMeas.aestronglyMeasurable
    exact hD.mono fun z hz => by
      have hF := (shallow_relu_abs_le_path hd w z.1 hz).trans (shallowPathMass_le_energy hd hN w)
      have hc : |clip M z.2| ≤ M := by
        unfold clip
        exact abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM]) (min_le_left _ _)⟩
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      have h := pow_le_pow_left₀ (abs_nonneg _) ((abs_sub _ _).trans (add_le_add hF hc)) 2
      rwa [sq_abs] at h
  have h := gaussian_normalized_original_risk_transfer D π f hf hMp hClip hu hTail hU hRI
  change risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
    (∫ w,risk D (f w) ∂π) ≤ (Real.sqrt (M^2*(∫ w,C w ∂π))+u)^2 at h
  rw [hCR,Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq hMp.le] at h
  exact h

end
end NeuralGeneralization.Agnostic
