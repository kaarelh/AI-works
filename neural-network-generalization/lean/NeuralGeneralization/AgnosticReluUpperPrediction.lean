import NeuralGeneralization.AgnosticReluOracleReduction
import NeuralGeneralization.AgnosticReluConditionalSeparation

/-! Transfer upper bounds from integrated ReLU risk to the raw mean
and to both clipping conventions. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 1800000

private theorem rawMean_le_expected_risk_joint {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (π : Measure W) [IsProbabilityMeasure π] (D : Measure (X × ℝ)) [IsFiniteMeasure D]
    (f : W → X → ℝ) (hF : Measurable (fun w : W × X => f w.1 w.2))
    (hI : Integrable (fun p : W × (X × ℝ) => (f p.1 p.2.1-p.2.2)^2) (π.prod D)) :
    Integrable (fun z : X × ℝ => (rawMean π f z.1-z.2)^2) D ∧
      risk D (rawMean π f) ≤ ∫ w, risk D (f w) ∂π := by
  have hf : Measurable (rawMean π f) := hF.stronglyMeasurable.integral_prod_left'.measurable
  let g := fun z : X × ℝ => (rawMean π f z.1-z.2)^2
  let B := fun z : X × ℝ => ∫ w, (f w z.1-z.2)^2 ∂π
  have hMeas : Measurable g := ((hf.comp measurable_fst).sub measurable_snd).pow_const _
  have hJ : Integrable B D := hI.integral_prod_right
  have hP : g ≤ᵐ[D] B := by
    filter_upwards [hI.prod_left_ae] with z hz
    let u := fun w => f w z.1-z.2
    have hu : Measurable u := (hF.comp (measurable_id.prodMk measurable_const)).sub_const _
    have hUI : Integrable u π := by
      apply (hz.add (integrable_const (1:ℝ))).mono' hu.aestronglyMeasurable
      refine ae_of_all _ (fun w => ?_)
      change ‖u w‖ ≤ (u w)^2+1
      rw [Real.norm_eq_abs,← sq_abs]
      nlinarith only [sq_nonneg (|u w|-1)]
    have hFI : Integrable (fun w => f w z.1) π := by
      have hAux : Integrable (fun w => u w+z.2) π := hUI.add (integrable_const z.2)
      have hEq (w : W) : u w+z.2 = f w z.1 := sub_add_cancel _ _
      simpa only [hEq] using hAux
    have h := sq_integral_le_integral_sq π u hUI hz
    change (∫ w, f w z.1-z.2 ∂π)^2 ≤ B z at h
    rw [integral_sub hFI (integrable_const _),integral_const,probReal_univ,one_smul] at h
    exact h
  have hgi : Integrable g D := hJ.mono' hMeas.aestronglyMeasurable
    (hP.mono (fun z hz => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hz))
  refine ⟨hgi,?_⟩
  unfold risk
  rw [integral_integral_swap hI]
  exact integral_mono_ae hgi hJ hP

/-- For bounded inputs and labels, integrating the physical ReLU
network's risk bounds the risk of its mean and of both clipped means. -/
theorem relu_gibbs_prediction_risk_le {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {σ l : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (within after : Bool) :
    let F := fun w => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior d N r σ) F (2*l*σ^2)
    let f := fun w x => maybeClipped within (output BatchTwoActivation.relu w x)
    risk D (fun x => maybeClipped after (rawMean π f x)) ≤
      ∫ w, risk D (output BatchTwoActivation.relu w) ∂π := by
  intro F π f
  let z := output (N := N) (r := r) (d := d) BatchTwoActivation.relu
  let L (p : Weights d N r × (RealInput d × ℝ)) := (z p.1 p.2.1-p.2.2)^2
  let J (p : Weights d N r × (RealInput d × ℝ)) := (f p.1 p.2.1-p.2.2)^2
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF0 (w) : 0 ≤ F w := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  letI : IsProbabilityMeasure π := gibbs_probability _ hF hF0 (by positivity)
  have hZ : Measurable (fun p : Weights d N r × RealInput d => z p.1 p.2) :=
    (continuous_output_joint hφ).measurable
  have hClip (c : Bool) : Measurable (maybeClipped c) := by
    cases c
    · exact measurable_id
    · exact (continuous_const.max (continuous_const.min continuous_id)).measurable
  have hFN : Measurable (fun p : Weights d N r × RealInput d => f p.1 p.2) := (hClip within).comp hZ
  have hInput : Measurable (fun p : Weights d N r × (RealInput d × ℝ) => (p.1,p.2.1)) :=
    measurable_fst.prodMk (measurable_fst.comp measurable_snd)
  have hLM : Measurable L := ((hZ.comp hInput).sub (measurable_snd.comp measurable_snd)).pow_const 2
  have hJM : Measurable J := ((hFN.comp hInput).sub (measurable_snd.comp measurable_snd)).pow_const 2
  have hData := (Measure.quasiMeasurePreserving_snd (μ := π) (ν := D)).ae hD
  have hLI : Integrable L (π.prod D) := by
    have h := (relu_gibbs_energy_envelope_integrable (r := r) hd hN hσ hscale hl S hx).2.2.const_mul 2
    have hI := (measurePreserving_fst (μ := π) (ν := D)).integrable_comp_of_integrable h
    apply hI.mono' hLM.aestronglyMeasurable
    filter_upwards [hData] with p hp
    change ‖L p‖ ≤ 2*(1+(weightedSquaredNorm p.1)^(r+2))
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    exact relu_loss_energy_envelope hd hN p.1 p.2.1 hp.1 hp.2
  have hCmp : J ≤ᵐ[π.prod D] L := hData.mono (fun p hp => maybeClipped_loss within _ _ hp.2)
  have hJI : Integrable J (π.prod D) := hLI.mono' hJM.aestronglyMeasurable
    (hCmp.mono (fun p hp => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hp))
  obtain ⟨hMeanI,hMean⟩ := rawMean_le_expected_risk_joint π D f hFN hJI
  have hBound : (∫ w, risk D (f w) ∂π) ≤ ∫ w, risk D (z w) ∂π := by
    unfold risk
    rw [← integral_prod _ hJI,← integral_prod _ hLI]
    exact integral_mono_ae hJI hLI hCmp
  apply le_trans _ (hMean.trans hBound)
  have hM : Measurable (rawMean π f) := hFN.stronglyMeasurable.integral_prod_left'.measurable
  let C := fun z : RealInput d × ℝ => (maybeClipped after (rawMean π f z.1)-z.2)^2
  have hC : Measurable C := (((hClip after).comp hM).comp measurable_fst |>.sub measurable_snd).pow_const 2
  have hLe : C ≤ᵐ[D] fun z => (rawMean π f z.1-z.2)^2 := hD.mono fun z hz => maybeClipped_loss after _ _ hz.2
  have hCI : Integrable C D := hMeanI.mono' hC.aestronglyMeasurable
    (hLe.mono (fun z hz => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hz))
  exact integral_mono_ae hCI hMeanI hLe

end
end NeuralGeneralization.Agnostic
