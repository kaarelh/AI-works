import NeuralGeneralization.AgnosticRawSieveRisk

/-! Both posterior-average and ordinary posterior-mean risks are
integrable with the actual sample-dependent raw learner. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8800000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_sieve_expected_risk_integrability (μ : Measure W) [IsProbabilityMeasure μ]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (h₂ : Integrable (fun z => z.2^2) D)
    (f : W → X → ℝ) (hf : Measurable (fun z : W × X => f z.1 z.2))
    (U : W → ℝ) (hU₀ : ∀ w, 0 ≤ U w) (hUF : ∀ w x, |f w x| ≤ U w)
    (hU₁ : Integrable U μ) (hU₂ : Integrable (fun w => (U w)^2) μ)
    {V : ℝ} (hC : ∀ x, (∫ w,f w x ∂μ) = 0)
    (hV : ∀ x, (∫ w,(f w x)^2 ∂μ) ≤ V)
    {n : ℕ} (hn : 0 < n) {p : ℝ} (hp : 0 < p) :
    let A (S : Fin n → X × ℝ) := risk D (rawMean (rawVariancePosterior μ f p S) f)
    let B (S : Fin n → X × ℝ) := ∫ w,risk D (f w) ∂rawVariancePosterior μ f p S
    Integrable A (iid D n) ∧ Integrable B (iid D n) ∧ ∀ S, A S ≤ B S := by
  intro A B
  let Samples := Fin n → X × ℝ
  have hi (x : X) : Integrable (fun w => f w x) μ :=
    hU₁.mono' (hf.comp (measurable_id.prodMk measurable_const)).aestronglyMeasurable
      (ae_of_all _ fun w => hUF w x)
  have hii (x : X) : Integrable (fun w => (f w x)^2) μ :=
    hU₂.mono' ((hf.comp (measurable_id.prodMk measurable_const)).pow_const 2).aestronglyMeasurable
      (ae_of_all _ fun w => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        have h := (sq_le_sq₀ (abs_nonneg _) (hU₀ w)).2 (hUF w x)
        rwa [sq_abs] at h)
  have hPt (S : Samples) :
      A S ≤ B S ∧ B S ≤ 2*(Real.exp (max 1 V*p)*(∫ w,(U w)^2 ∂μ)+∫ z,z.2^2 ∂D) := by
    let π := rawVariancePosterior μ f p S
    have hL : Measurable (rawSampleLoss f S) :=
      (measurable_rawSampleLoss hf n).comp (measurable_id.prodMk measurable_const)
    have hL₀ (w : W) : 0 ≤ rawSampleLoss f S w := Finset.sum_nonneg (fun _ _ => sq_nonneg _)
    letI : IsProbabilityMeasure π := gibbs_probability μ hL hL₀ (raw_variance_temperature_pos hn hp S)
    have hDom := (raw_variance_posterior_normalizer μ hn f hf hi hii hC hV hp S).2
    obtain ⟨hI,hB⟩ := raw_sieve_restrict_integral_domination μ π hDom hU₂ (fun _ => sq_nonneg _)
    obtain ⟨hJ,hR⟩ := raw_sieve_prior_risk_integrable π D h₂ f hf U hUF hI
    exact ⟨(rawMean_le_expected_risk_joint π D f hf hJ).2,
      hR.trans (mul_le_mul_of_nonneg_left (add_le_add_left hB _) (by norm_num))⟩
  have hRisk : Measurable (fun w => risk D (f w)) := by
    have h : Measurable (fun z : W × (X × ℝ) => (f z.1 z.2.1-z.2.2)^2) :=
      ((hf.comp (measurable_fst.prodMk measurable_snd.fst)).sub measurable_snd.snd).pow_const 2
    exact h.stronglyMeasurable.integral_prod_right'.measurable
  have hBm : Measurable B :=
    raw_variance_posterior_integral_measurable μ hn f hf hp id measurable_id
      (fun z : W × Samples => risk D (f z.1)) (hRisk.comp measurable_fst)
  have hm : Measurable (fun z : Samples × X => rawMean (rawVariancePosterior μ f p z.1) f z.2) := by
    exact raw_variance_posterior_integral_measurable μ hn f hf hp Prod.fst measurable_fst
      (fun z : W × (Samples × X) => f z.1 z.2.2)
      (hf.comp (measurable_fst.prodMk measurable_snd.snd))
  have hAm : Measurable A := by
    have h : Measurable (fun z : Samples × (X × ℝ) =>
        (rawMean (rawVariancePosterior μ f p z.1) f z.2.1-z.2.2)^2) :=
      ((hm.comp (measurable_fst.prodMk measurable_snd.fst)).sub measurable_snd.snd).pow_const 2
    exact h.stronglyMeasurable.integral_prod_right'.measurable
  let C := 2*(Real.exp (max 1 V*p)*(∫ w,(U w)^2 ∂μ)+∫ z,z.2^2 ∂D)
  have hA₀ (S : Samples) : 0 ≤ A S := integral_nonneg (fun _ => sq_nonneg _)
  have hB₀ (S : Samples) : 0 ≤ B S := (hA₀ S).trans (hPt S).1
  refine ⟨(integrable_const C).mono' hAm.aestronglyMeasurable (ae_of_all _ fun S => ?_),
    (integrable_const C).mono' hBm.aestronglyMeasurable (ae_of_all _ fun S => ?_),fun S => (hPt S).1⟩
  · rw [Real.norm_of_nonneg (hA₀ S)]
    exact (hPt S).1.trans (hPt S).2
  · rw [Real.norm_of_nonneg (hB₀ S)]
    exact (hPt S).2

end
end NeuralGeneralization.Agnostic
