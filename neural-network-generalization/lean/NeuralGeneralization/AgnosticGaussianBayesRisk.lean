import NeuralGeneralization.AgnosticShallowApproximation
import NeuralGeneralization.AgnosticGaussianBoundedOnEvent
import NeuralGeneralization.AgnosticGaussianUnivariateBayesRisk

/-! The risk lower bound at the conditional mean for the raw Gaussian learner. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel

noncomputable section

theorem raw_conditional_mean_memLp {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (hY : Integrable (fun z => z.2^2) D)
    {f₀ : X → ℝ} (hf₀ : Measurable f₀) (hMean : RawConditionalMean D f₀) :
    MemLp f₀ 2 (D.map Prod.fst) := by
  have hm : MeasurableSpace.comap (Prod.fst : X × ℝ → X) inferInstance ≤
      (inferInstance : MeasurableSpace (X × ℝ)) := measurable_fst.comap_le
  have hy : MemLp (Prod.snd : X × ℝ → ℝ) 2 D :=
    (memLp_two_iff_integrable_sq measurable_snd.aestronglyMeasurable).2 hY
  have hF : MemLp (f₀ ∘ Prod.fst) 2 D :=
    (Lp.memLp _).ae_eq ((hy.condExpL2_ae_eq_condExp (𝕜 := ℝ) hm).trans hMean)
  apply (memLp_two_iff_integrable_sq hf₀.aestronglyMeasurable).2
  exact (integrable_map_measure (hf₀.pow_const 2).aestronglyMeasurable measurable_fst.aemeasurable).2
    hF.integrable_sq

private theorem shallow_gaussian_posterior_risk_lower {d N n : ℕ} (hd : 0 < d) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun z => z.2^2) D)
    {f₀ : RealInput d → ℝ} (hf₀ : Measurable f₀) (hMean : RawConditionalMean D f₀)
    {φ : ℝ → ℝ} (hφ : Continuous φ) {A : ℝ}
    (hBound : ∀ᵐ z ∂D, ∀ w : Weights d N 0,
      (output φ w z.1)^2 ≤ A*(1+(weightedSquaredNorm w)^2))
    {ν l : ℝ} (hν : 0 < ν) (hl : 0 < l) (S : Fin n → RealInput d × ℝ) :
    let f := output (d := d) (N := N) (r := 0) φ
    let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
    risk D f₀ ≤ risk D (rawMean π f) ∧
      risk D (rawMean π f) ≤ ∫ w,risk D (f w) ∂π := by
  intro f π
  let σ := Real.sqrt (ν/N)
  let μ := smallPrior d N 0 σ
  let F (w : Weights d N 0) := empiricalRisk S (f w)
  let Q (w : Weights d N 0) := weightedSquaredNorm w
  let E (w : Weights d N 0) := 1+(Q w)^2
  have hNr : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hσ : 0 < σ := by unfold σ; positivity
  have hT : 0 < 2*l*ν/N := by positivity
  have hF : Measurable F := (Finset.measurable_sum _ fun i _ =>
    ((continuous_output_weights hφ (S i).1).measurable.sub_const _).pow_const 2).div_const _
  have hF₀ (w : Weights d N 0) : 0 ≤ F w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  letI : IsProbabilityMeasure π := gibbs_probability μ hF hF₀ hT
  have hQ : Measurable Q := continuous_weightedEnergy.measurable
  have hE : Integrable E μ := by
    obtain ⟨hI,_⟩ := smallPrior_quarter_weighted_power (r := 0) hd hN hσ (k := 2) (by decide)
    apply hI.mono' (measurable_const.add (hQ.pow_const 2)).aestronglyMeasurable
    apply ae_of_all
    intro w
    have hw : 0 ≤ E w := by unfold E; positivity
    have ha := Real.one_le_exp (div_nonneg (weightedSquaredNorm_nonneg w) (by positivity : 0 ≤ 4*σ^2))
    change ‖E w‖ ≤ Real.exp (Q w/(4*σ^2))*E w
    rw [Real.norm_of_nonneg hw]
    simpa only [one_mul] using mul_le_mul_of_nonneg_right ha hw
  have hEπ : Integrable E π := integrable_gibbs μ hF hF₀ hT hE
  have hf : Measurable (fun p : Weights d N 0 × RealInput d => f p.1 p.2) :=
    (continuous_output_joint hφ).measurable
  let G (p : Weights d N 0 × (RealInput d × ℝ)) := (f p.1 p.2.1-p.2.2)^2
  have hG : Measurable G := ((hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
    (measurable_snd.comp measurable_snd)).pow_const _
  have hI : Integrable G (π.prod D) := by
    apply ((hEπ.const_mul (2*A)).comp_fst D |>.add ((hY.const_mul 2).comp_snd π)).mono'
      hG.aestronglyMeasurable
    filter_upwards [(Measure.quasiMeasurePreserving_snd (μ := π) (ν := D)).ae hBound] with p hp
    have h := hp p.1
    change (f p.1 p.2.1)^2 ≤ A*E p.1 at h
    change ‖(f p.1 p.2.1-p.2.2)^2‖ ≤ 2*A*E p.1+2*p.2.2^2
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    nlinarith only [h,sq_nonneg (f p.1 p.2.1+p.2.2)]
  obtain ⟨hR,hJ⟩ := rawMean_le_expected_risk_joint π D f hf hI
  have hm : Measurable (rawMean π f) := hf.stronglyMeasurable.integral_prod_left'.measurable
  obtain ⟨_,_,hEq⟩ := raw_conditional_mean_risk D hY hf₀ hMean (rawMean π f) hm hR
  exact ⟨hEq.symm ▸ le_add_of_nonneg_right (integral_nonneg fun _ => sq_nonneg _),hJ⟩

theorem shallow_gaussian_relu_posterior_risk_lower {d N n : ℕ} (hd : 0 < d) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {f₀ : RealInput d → ℝ} (hf₀ : Measurable f₀) (hMean : RawConditionalMean D f₀)
    {ν l : ℝ} (hν : 0 < ν) (hl : 0 < l) (S : Fin n → RealInput d × ℝ) :
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
    risk D f₀ ≤ risk D (rawMean π f) ∧
      risk D (rawMean π f) ≤ ∫ w,risk D (f w) ∂π := by
  refine shallow_gaussian_posterior_risk_lower hd hN D hY hf₀ hMean
    (continuous_const.max continuous_id) (A := 1) ?_ hν hl S
  filter_upwards [hD] with z hz
  intro w
  change (output BatchTwoActivation.relu w z.1)^2 ≤ 1*(1+(weightedSquaredNorm w)^2)
  have h := (shallow_relu_abs_le_path hd w z.1 hz).trans (shallowPathMass_le_energy hd hN w)
  have he := pow_le_pow_left₀ (abs_nonneg _) h 2
  rw [sq_abs] at he
  linarith only [he]

theorem shallow_gaussian_bounded_posterior_risk_lower {d N n : ℕ} (hd : 0 < d) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun z => z.2^2) D)
    {f₀ : RealInput d → ℝ} (hf₀ : Measurable f₀) (hMean : RawConditionalMean D f₀)
    {φ : ℝ → ℝ} (hφ : Continuous φ) {K : ℝ} (hK : 0 ≤ K) (hB : ∀ s, |φ s| ≤ K)
    {ν l : ℝ} (hν : 0 < ν) (hl : 0 < l) (S : Fin n → RealInput d × ℝ) :
    let f := output (d := d) (N := N) (r := 0) φ
    let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
    risk D f₀ ≤ risk D (rawMean π f) ∧
      risk D (rawMean π f) ≤ ∫ w,risk D (f w) ∂π := by
  refine shallow_gaussian_posterior_risk_lower hd hN D hY hf₀ hMean hφ (A := K^2) ?_ hν hl S
  apply ae_of_all
  intro z w
  apply (shallow_bounded_output_sq_le_energy hK hB w z.1).trans
  apply mul_le_mul_of_nonneg_left _ (sq_nonneg K)
  nlinarith only [sq_nonneg (weightedSquaredNorm w-1)]

end
end NeuralGeneralization.Agnostic
