import NeuralGeneralization.AgnosticAdaptiveComparison
import NeuralGeneralization.AgnosticAdaptiveStatEvent
import NeuralGeneralization.AgnosticRawRisk

/-! From a predictor with a Gaussian energy law to the measurable
losses and integrable risks used in the adaptive theorems. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling
open scoped NNReal BigOperators

noncomputable section
set_option maxHeartbeats 2000000

/-- Prior data for a member of the adaptive learner family. The
underlying parameter space may be the union of all widths. -/
structure AdaptiveGaussianPrior {W : Type*} [MeasurableSpace W] (Q : W → ℝ) (D₀ : ℝ) where
  law : Measure W
  probability : IsProbabilityMeasure law
  scale : ℝ≥0
  scale_pos : 0 < (scale:ℝ)
  scale_le_one : (scale:ℝ) ≤ 1
  degrees : ℕ
  budget : (scale:ℝ)*(degrees:ℝ) ≤ D₀
  energy_law : law.map Q = (isotropic scale).map (squareEnergy (I := Fin degrees))

theorem adaptive_empiricalRisk_joint_measurable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    {n : ℕ} (f : W → X → ℝ) (hf : Measurable fun p : W × X => f p.1 p.2) :
    Measurable fun p : (Fin n → X × ℝ) × W => empiricalRisk p.1 (f p.2) := by
  apply Measurable.div_const
  apply Finset.measurable_sum
  intro i _
  have hZ : Measurable fun p : (Fin n → X × ℝ) × W => p.1 i := (measurable_pi_apply i).comp measurable_fst
  exact (((hf.comp (measurable_snd.prodMk (measurable_fst.comp hZ))).sub
    (measurable_snd.comp hZ)).pow_const 2)

theorem adaptive_risk_measurable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (f : W → X → ℝ) (hf : Measurable fun p : W × X => f p.1 p.2) :
    Measurable fun w => risk D (f w) := by
  have h : Measurable (fun p : W × (X × ℝ) => (f p.1 p.2.1-p.2.2)^2) :=
    (((hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
      (measurable_snd.comp measurable_snd)).pow_const 2)
  exact h.stronglyMeasurable.integral_prod_right'.measurable

theorem adaptive_risk_envelope {W X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (f : W → X → ℝ) (Q : W → ℝ) (hQ0 : ∀ w, 0 ≤ Q w) {r : ℕ} (hr : 0 < r)
    {V : ℝ} (hAmp : ∀ w x, |f w x| ≤ V*(1+Q w)^((r:ℝ)/2)) (w : W) :
    risk D (f w) ≤ adaptiveRiskBudget r V*(1+(Q w)^r) := by
  unfold risk
  let C := adaptiveRiskBudget r V*(1+(Q w)^r)
  have h : (∫ z, (f w z.1-z.2)^2 ∂D) ≤ ∫ _z, C ∂D := by
    apply integral_mono_of_nonneg (ae_of_all _ (fun _ => sq_nonneg _)) (integrable_const _)
    filter_upwards [hY] with z hz
    exact adaptive_loss_envelope hr (hQ0 w) (hAmp w z.1) hz
  simpa only [integral_const,probReal_univ,one_smul] using h

theorem adaptive_empiricalRisk_envelope {W X : Type*} {n : ℕ} (hn : 0 < n)
    (S : Fin n → X × ℝ) (hY : ∀ i, |(S i).2| ≤ 1)
    (f : W → X → ℝ) (Q : W → ℝ) (hQ0 : ∀ w, 0 ≤ Q w) {r : ℕ} (hr : 0 < r)
    {V : ℝ} (hAmp : ∀ w x, |f w x| ≤ V*(1+Q w)^((r:ℝ)/2)) (w : W) :
    empiricalRisk S (f w) ≤ adaptiveRiskBudget r V*(1+(Q w)^r) := by
  let B := adaptiveRiskBudget r V*(1+(Q w)^r)
  unfold empiricalRisk
  apply (div_le_iff₀ (Nat.cast_pos.mpr hn)).2
  calc
    _ ≤ ∑ _ : Fin n, B := Finset.sum_le_sum fun i _ =>
      adaptive_loss_envelope hr (hQ0 w) (hAmp w (S i).1) (hY i)
    _ = _ := by simp [B,mul_comm]

theorem adaptive_prior_power_integrable {W : Type*} [MeasurableSpace W]
    (μ : Measure W) (Q : W → ℝ) (hQ : Measurable Q) (hQ0 : ∀ w, 0 ≤ Q w) (r : ℕ)
    {s : ℝ} (hs : 0 < s)
    (hMoment : Integrable (fun w => Real.exp (Q w/(4*s))*(1+(Q w)^r)) μ) :
    Integrable (fun w => 1+(Q w)^r) μ := by
  apply hMoment.mono' (measurable_const.add (hQ.pow_const _)).aestronglyMeasurable
  refine ae_of_all _ fun w => ?_
  have hQ' := hQ0 w
  change ‖1+(Q w)^r‖ ≤ Real.exp (Q w/(4*s))*(1+(Q w)^r)
  rw [Real.norm_of_nonneg (show 0 ≤ 1+(Q w)^r by positivity)]
  simpa only [one_mul] using mul_le_mul_of_nonneg_right
    (Real.one_le_exp (show 0 ≤ Q w/(4*s) by positivity)) (show 0 ≤ 1+(Q w)^r by positivity)

/-- The predictive mean inherits the posterior-averaged risk bound
under the adaptive model's polynomial energy envelope. -/
theorem adaptive_rawMean_risk_le {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (π : Measure W) [IsProbabilityMeasure π] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (f : W → X → ℝ) (hf : Measurable fun p : W × X => f p.1 p.2)
    (Q : W → ℝ) (hQ0 : ∀ w, 0 ≤ Q w) {r : ℕ} (hr : 0 < r) {V : ℝ}
    (hAmp : ∀ w x, |f w x| ≤ V*(1+Q w)^((r:ℝ)/2))
    (hI : Integrable (fun w => 1+(Q w)^r) π) :
    risk D (rawMean π f) ≤ ∫ w, risk D (f w) ∂π := by
  let J (p : W × (X × ℝ)) := (f p.1 p.2.1-p.2.2)^2
  have hJ : Measurable J :=
    (((hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
      (measurable_snd.comp measurable_snd)).pow_const 2)
  have hBound := ((hI.const_mul (adaptiveRiskBudget r V)).comp_fst D)
  have hJI : Integrable J (π.prod D) := by
    apply hBound.mono' hJ.aestronglyMeasurable
    filter_upwards [(Measure.quasiMeasurePreserving_snd (μ := π) (ν := D)).ae hY] with x hx
    rw [Real.norm_of_nonneg (show 0 ≤ J x from sq_nonneg _)]
    exact adaptive_loss_envelope hr (hQ0 x.1) (hAmp x.1 x.2.1) hx
  exact (rawMean_le_expected_risk_joint π D f hf hJI).2

end
end NeuralGeneralization.Agnostic
