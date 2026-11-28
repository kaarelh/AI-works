import NeuralGeneralization.AgnosticGaussianLocalizedConstants
import NeuralGeneralization.AgnosticGaussianLocalizedMoments
import NeuralGeneralization.AgnosticAllScaleNetworkCertificate

/-! The exact positive root and the high-temperature fallback of the
Gaussian width oracle. This theorem applies to the deterministic
normalization used in the marginal sub-Gaussian label transfer. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2400000

def gaussianWidthPrediction {d N r : ℕ} (γ : ℝ) (w : Weights d N r) (x : RealInput d) : ℝ :=
  γ*output Real.tanh w x

theorem gaussian_width_prediction_measurable {d N r : ℕ} (γ : ℝ) :
    Measurable fun p : Weights d N r × RealInput d => gaussianWidthPrediction γ p.1 p.2 :=
  (continuous_output_joint tanh_lipschitzWith.continuous).measurable.const_mul γ

theorem gaussian_width_empirical_loss_measurable {d r n : ℕ} (γ : ℝ) (i : AllScaleGaussianIndex) :
    Measurable (fun p : UnitRegressionSample d n × Weights d i.1.val r =>
      empiricalRisk p.1.val (gaussianWidthPrediction γ p.2)) := by
  let X := UnitRegressionSample d n × Weights d i.1.val r
  have hPoint (j : Fin n) : Continuous (fun z : X => z.1.val j) :=
    (continuous_apply j).comp (continuous_subtype_val.comp continuous_fst)
  have hPred (j : Fin n) : Continuous (fun z : X => gaussianWidthPrediction γ z.2 (z.1.val j).1) := by
    have h : Continuous (fun z : X => output Real.tanh z.2 (z.1.val j).1) :=
      (continuous_output_joint tanh_lipschitzWith.continuous).comp (continuous_snd.prodMk ((hPoint j).fst))
    exact h.const_mul γ
  have h : Continuous (fun z : X => empiricalRisk z.1.val (gaussianWidthPrediction γ z.2)) :=
    (continuous_finsetSum _ (fun j _ => ((hPred j).sub (hPoint j).snd).pow 2)).div_const _
  exact h.measurable

def gaussianWidthFreeEnergy {d r n : ℕ} (γ : ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) (l : ℝ) : ℝ :=
  freeEnergy (smallPrior d i.1.val r (allScaleSigma i))
    (fun w => empiricalRisk S (gaussianWidthPrediction γ w)) (2*l/allScaleOmega i)

def gaussianWidthPosterior {d r n : ℕ} (γ : ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) (l : ℝ) : Measure (Weights d i.1.val r) :=
  gibbs (smallPrior d i.1.val r (allScaleSigma i))
    (fun w => empiricalRisk S (gaussianWidthPrediction γ w)) (2*l/allScaleOmega i)

theorem gaussian_width_fixed_loss_integrable {d N r : ℕ} (hN : 0 < N)
    {γ : ℝ} (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (w : Weights d N r) :
    Integrable (fun z : RealInput d × ℝ => (gaussianWidthPrediction γ w z.1-z.2)^2) D := by
  let M := Real.sqrt (allScaleOperatorNormSq w)
  have hm : Measurable (fun z : RealInput d × ℝ => (gaussianWidthPrediction γ w z.1-z.2)^2) :=
    (((gaussian_width_prediction_measurable γ).comp (measurable_const.prodMk measurable_fst)).sub
      measurable_snd).pow_const 2
  apply (integrable_const ((M+1)^2)).mono' hm.aestronglyMeasurable
  filter_upwards [hD] with z hz
  have hB : |gaussianWidthPrediction γ w z.1| ≤ M := by
    unfold gaussianWidthPrediction
    rw [abs_mul,abs_of_nonneg hγ]
    exact (mul_le_of_le_one_left (abs_nonneg _) hγ₁).trans (gaussian_native_readout_bound hN w le_rfl _)
  have h := pow_le_pow_left₀ (abs_nonneg _)
    ((abs_sub (gaussianWidthPrediction γ w z.1) z.2).trans (add_le_add hB hz)) 2
  rwa [sq_abs,← Real.norm_of_nonneg (sq_nonneg (gaussianWidthPrediction γ w z.1-z.2))] at h

theorem gaussian_width_fallback_bound {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (μ : Measure W) [IsProbabilityMeasure μ] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (L : W → ℝ) (hL : Measurable L) (hL₀ : ∀ w, 0 ≤ L w) (hLI : Integrable L μ)
    (hLM : (∫ w,L w ∂μ) ≤ 2)
    (f : W → X → ℝ) (hf : Measurable (fun p : W × X => f p.1 p.2))
    (hF : ∀ w, Integrable (fun z : X × ℝ => (f w z.1-z.2)^2) D)
    (hR : Integrable (fun w => risk D (f w)) μ) (hRM : (∫ w,risk D (f w) ∂μ) ≤ 2) :
    let π := gibbs μ L 4
    (∫ w,risk D (f w) ∂π) ≤ 2*Real.exp (1/2) ∧ risk D (rawMean π f) ≤ 2*Real.exp (1/2) := by
  intro π
  let R (w : W) := risk D (f w)
  have ht : (0:ℝ) < 4 := by norm_num
  have hZ := partition_pos μ hL hL₀ ht
  have hPrior := (freeEnergy_le_prior μ hL hL₀ hLI ht).trans hLM
  have hZlo : Real.exp (-(1/2)) ≤ partition μ L 4 := by
    rw [← Real.exp_log hZ,Real.exp_le_exp]
    unfold freeEnergy at hPrior
    linarith only [hPrior]
  have hR₀ (w : W) : 0 ≤ R w := integral_nonneg (fun _ => sq_nonneg _)
  have hRm := adaptive_risk_measurable D f hf
  have hBound (w : W) : lossWeight L 4 w*R w ≤ R w :=
    mul_le_of_le_one_left (hR₀ w) (Real.exp_le_one_iff.mpr
      (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hL₀ w)) ht.le))
  have hWI : Integrable (fun w => lossWeight L 4 w*R w) μ := hR.mono'
    ((Real.measurable_exp.comp (hL.neg.div_const 4)).mul hRm).aestronglyMeasurable
    (ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (show 0 ≤ lossWeight L 4 w*R w from
        mul_nonneg (Real.exp_nonneg _) (hR₀ w))]
      exact hBound w)
  have hP : (∫ w,R w ∂π) ≤ 2*Real.exp (1/2) := by
    change (∫ w,R w ∂gibbs μ L 4) ≤ _
    rw [integral_gibbs μ hL hL₀ ht]
    calc
      _ ≤ 2/partition μ L 4 :=
        div_le_div_of_nonneg_right ((integral_mono hWI hR hBound).trans hRM) hZ.le
      _ ≤ 2/Real.exp (-(1/2)) :=
        div_le_div_of_nonneg_left (by norm_num) (Real.exp_pos _) hZlo
      _ = _ := by rw [Real.exp_neg,div_inv_eq_mul]
  letI : IsProbabilityMeasure π := gibbs_probability μ hL hL₀ ht
  let J (p : W × (X × ℝ)) := (f p.1 p.2.1-p.2.2)^2
  have hJ : Measurable J := ((hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
    (measurable_snd.comp measurable_snd)).pow_const 2
  have hJI : Integrable J (π.prod D) := by
    apply (integrable_prod_iff hJ.aestronglyMeasurable).mpr
    refine ⟨ae_of_all _ hF,?_⟩
    have hEq : (fun w => ∫ z, ‖J (w,z)‖ ∂D) = R := by
      funext w
      exact integral_congr_ae (ae_of_all _ (fun z => Real.norm_of_nonneg (sq_nonneg _)))
    rw [hEq]
    exact integrable_gibbs μ hL hL₀ ht hR
  exact ⟨hP,(rawMean_le_expected_risk_joint π D f hf hJI).2.trans hP⟩


end
end NeuralGeneralization.Agnostic
