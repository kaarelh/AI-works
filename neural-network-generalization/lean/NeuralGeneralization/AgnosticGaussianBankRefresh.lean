import NeuralGeneralization.AgnosticGaussianRelativeRiskIntegration
import NeuralGeneralization.AgnosticRefreshEmpirical
import NeuralGeneralization.AgnosticGaussianNeuronMoments
import NeuralGeneralization.AgnosticGaussianBoundedEnergy
import NeuralGeneralization.AgnosticGaussianCold

/-! A complementary-refresh midpoint comparison for the actual shallow
Gaussian posterior with a bounded activation. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory BatchTwoContinuous ConcreteModel
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 12500000

theorem shallow_gaussian_bounded_midpoint_from_pack {N n : ℕ} (hN : 0 < N) (hn : 0 < n)
    {φ : ℝ → ℝ} (hφ : Continuous φ) (hB : ∀ z, |φ z| ≤ 1)
    (S : Fin n → RealInput 1 × ℝ) {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l)
    (hScale : (N:ℝ)*σ^2 ≤ 1) (hWide : 4 ≤ (N:ℝ)*l)
    (q : Measure UnivariateNeuron) [IsProbabilityMeasure q]
    (hKL : klDiv q (univariateNeuronPrior N σ) ≠ ∞)
    (hq : MemLp (fun w : UnivariateNeuron => w none) 2 q)
    (g : RealInput 1 → ℝ)
    (hg : ∀ i, (∫ w,univariateNeuronScore φ N (S i).1 w ∂q) = g (S i).1)
    {A M : ℝ} (hA : ((N:ℝ)*σ^2)*(klDiv q (univariateNeuronPrior N σ)).toReal ≤ A)
    (hM : (N:ℝ)^2*(∫ w : UnivariateNeuron,(w none)^2 ∂q) ≤ M) :
    let f := output (d := 1) (N := N) (r := 0) φ
    let F (w : Weights 1 N 0) := empiricalRisk S (f w)
    let Δ (w : Weights 1 N 0) := gaussianEmpiricalSquare S (fun x => f w x-g x)
    let Q := weightedSquaredNorm (d := 1) (N := N) (r := 0)
    let π := gibbs (smallPrior 1 N 0 σ) F (2*l*σ^2)
    (∫ w,F w ∂π)-empiricalRisk S g+(1/2)*(∫ w,Δ w ∂π)+(l/4)*(∫ w,Q w ∂π) ≤
      2*l*A+3*l*Real.log 2+3*M/(2*(N:ℝ)) := by
  intro f F Δ Q π
  let h (i : Fin n) := univariateNeuronScore φ N (S i).1
  let y (i : Fin n) := (S i).2
  let μ := univariateNeuronPrior N σ
  let μI := Measure.pi (fun _ : Fin N => μ)
  let μ₀ := smallPrior 1 N 0 σ
  let W := univariateBankWeights N
  let T := 2*l*σ^2
  let π' := gibbs μI (F ∘ W) T
  have hh (i : Fin n) : Measurable (h i) := (continuous_univariateNeuronScore hφ N (S i).1).measurable
  have hμ (i : Fin n) : MemLp (h i) 2 μ := univariate_neuron_prior_score_memLp σ hφ hB _
  have hq' (i : Fin n) := univariate_neuron_score_memLp (N := N) hφ hB (S i).1 q hq
  have hT : 0 < T := by unfold T; positivity
  have hF : Measurable F := (Finset.measurable_sum _ fun i _ =>
    ((continuous_output_weights hφ (S i).1).measurable.sub_const _).pow_const 2).div_const _
  have hF₀ (w : Weights 1 N 0) : 0 ≤ F w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hD : Measurable Δ := (Finset.measurable_sum _ fun i _ =>
    ((continuous_output_weights hφ (S i).1).measurable.sub_const _).pow_const 2).div_const _
  have hQ : Measurable Q := continuous_weightedEnergy.measurable
  have hPrior : MeasurePreserving W μI μ₀ := univariateBankWeights_preserving N σ
  have hPost : MeasurePreserving W π' π := by
    refine ⟨W.measurable,?_⟩
    unfold π' π
    rw [gibbs_map μI W.measurable hF,hPrior.map_eq]
  letI : IsProbabilityMeasure π := gibbs_probability μ₀ hF hF₀ hT
  letI : IsProbabilityMeasure π' := gibbs_probability μI (hF.comp W.measurable) (fun x => hF₀ (W x)) hT
  have hEnt := relative_entropy_preserved_by_equiv W π' μI
  rw [hPost.map_eq,hPrior.map_eq] at hEnt
  have hCmp := empirical_bank_refresh_comparison hN hn μ q hKL h hh y hμ (fun i => (hq' i).1) hT
  dsimp only at hCmp
  have hOutput (w : Fin N → UnivariateNeuron) (i : Fin n) : bankMean (h i) w = f (W w) (S i).1 :=
    (univariateBankWeights_output hN φ w (S i).1).symm
  have hg' (i : Fin n) : (∫ u,h i u ∂q) = g (S i).1 := hg i
  simp_rw [hOutput,hg'] at hCmp
  change (∫ w,F (W w) ∂π')-empiricalRisk S g+(1/2)*(∫ w,Δ (W w) ∂π')+
    T*(klDiv π' μI).toReal ≤ _ at hCmp
  rw [hPost.integral_comp' F,hPost.integral_comp' Δ,← hEnt] at hCmp
  obtain ⟨_,hQI,_,hBound⟩ := shallow_gaussian_bounded_posterior_energy (by decide : 0 < (1:ℕ))
    hN hφ hB S hσ hl
  change Integrable Q π at hQI
  have hQI' := hPost.integrable_comp_of_integrable hQI
  have hE (i : Fin n) : (∫ w,bankSecondMoment (h i) w ∂π') ≤ ∫ w,Q w ∂π := by
    let Q' := Q ∘ W
    have hV (w : Fin N → UnivariateNeuron) : bankSecondMoment (h i) w ≤ Q' w :=
      univariate_bank_score_energy hN hB w (S i).1
    have hV₀ (w : Fin N → UnivariateNeuron) : 0 ≤ bankSecondMoment (h i) w :=
      div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
    have hVm : Measurable (bankSecondMoment (N := N) (h i)) := by
      unfold bankSecondMoment
      exact (Finset.measurable_sum _ fun j _ => ((hh i).comp (measurable_pi_apply j)).pow_const 2).div_const _
    have hVI := hQI'.mono' hVm.aestronglyMeasurable (ae_of_all _ (fun w => by
      rw [Real.norm_of_nonneg (hV₀ w)]
      exact hV w))
    rw [← hPost.integral_comp' Q]
    exact integral_mono hVI hQI' hV
  have hM' (i : Fin n) : (∫ w,(h i w)^2 ∂q) ≤ M := (hq' i).2.trans hM
  let U := (∫ w,Q w ∂π)/(N:ℝ)+3*M/(2*(N:ℝ))
  have hU (i : Fin n) :
      (∫ w,bankSecondMoment (h i) w ∂π')/(N:ℝ)+3*(∫ w,(h i w)^2 ∂q)/(2*(N:ℝ)) ≤ U := by
    unfold U
    exact add_le_add (div_le_div_of_nonneg_right (hE i) (Nat.cast_nonneg _))
      (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left (hM' i) (by norm_num)) (by positivity))
  have hSum := div_le_div_of_nonneg_right (Finset.sum_le_sum (s := (Finset.univ : Finset (Fin n)))
    (fun i _ => hU i)) (Nat.cast_nonneg n)
  have hn' : (n:ℝ) ≠ 0 := Nat.cast_ne_zero.mpr hn.ne'
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,mul_div_cancel_left₀ _ hn'] at hSum
  have hCost : T*(N:ℝ)*(klDiv q μ).toReal ≤ 2*l*A := by
    simpa only [T,show 2*l*σ^2*(N:ℝ)*(klDiv q μ).toReal =
      (2*l)*(((N:ℝ)*σ^2)*(klDiv q μ).toReal) by ring] using
      mul_le_mul_of_nonneg_left hA (show 0 ≤ 2*l by positivity)
  have hMass : (∫ w,Q w ∂π)/(N:ℝ) ≤ (l/4)*(∫ w,Q w ∂π) := by
    rw [div_eq_inv_mul]
    apply mul_le_mul_of_nonneg_right _ (integral_nonneg (μ := π) weightedSquaredNorm_nonneg)
    apply (inv_le_iff_one_le_mul₀ (Nat.cast_pos.mpr hN)).2
    nlinarith only [hWide]
  change (l/2)*(∫ w,Q w ∂π) ≤ T*(klDiv π μ₀).toReal+
    l*((N:ℝ)*σ^2)*((↑(1:ℕ):ℝ)+2)*Real.log 2 at hBound
  rw [show (↑(1:ℕ):ℝ)+2 = 3 by norm_num] at hBound
  have hLog : l*((N:ℝ)*σ^2)*3*Real.log 2 ≤ 3*l*Real.log 2 := by
    have h := mul_le_mul_of_nonneg_right hScale (show 0 ≤ 3*l*Real.log 2 by positivity)
    nlinarith only [h]
  change (∫ w,F w ∂π)-empiricalRisk S g+(1/2)*(∫ w,Δ w ∂π)+(l/4)*(∫ w,Q w ∂π) ≤ _
  change (∫ w,F w ∂π)-empiricalRisk S g+(1/2)*(∫ w,Δ w ∂π)+T*(klDiv π μ₀).toReal ≤
    T*(N:ℝ)*(klDiv q μ).toReal+
      (∑ i : Fin n, ((∫ w,bankSecondMoment (h i) w ∂π')/(N:ℝ)+
        3*(∫ u,(h i u)^2 ∂q)/(2*(N:ℝ))))/(n:ℝ) at hCmp
  unfold U at hSum
  linarith only [hCmp,hSum,hCost,hMass,hBound,hLog]

end
end NeuralGeneralization.Agnostic
