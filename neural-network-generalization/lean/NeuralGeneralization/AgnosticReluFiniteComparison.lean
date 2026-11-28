import NeuralGeneralization.AgnosticReluEmpiricalComparison
import NeuralGeneralization.AgnosticGaussianComparator

/-! The sharp ReLU paper's finite-posterior variational comparison
with the actual full Gaussian perturbation law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory
open ConcreteModel BatchTwoContinuous
open BatchTwoActivation (weightedLayerEnergy weightedLayerEnergy_sum)
open scoped NNReal ENNReal

noncomputable section
set_option maxHeartbeats 1800000

/-- The full Gaussian covariance change charges the number of physical
parameters multiplied by the prior variance in normalized coordinates. -/
theorem fullNetworkComparison_shrink_kl {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {σ : ℝ} (hσ : 0 < σ)
    {h : ℝ≥0} (hh : 0 < (h:ℝ)) (hh₁ : (h:ℝ) ≤ 1) :
    let μ := smallPrior d N r σ
    let ρ := Measure.pi (fun i : WeightIndex d N r =>
      gaussianReal (w i) (h^2*(smallVariance d N r σ i).toNNReal))
    klDiv ρ μ ≠ ∞ ∧
      2*σ^2*(klDiv ρ μ).toReal ≤
        weightedSquaredNorm w + 2*σ^2*Fintype.card (WeightIndex d N r)*Real.log ((h:ℝ)⁻¹) := by
  intro μ ρ
  let v := (σ^2).toNNReal
  let π := gaussianComparison (whiten w) (h^2*v)
  have hv : (v:ℝ) = σ^2 := Real.coe_toNNReal _ (sq_nonneg _)
  have hv0 : 0 < (v:ℝ) := by rw [hv]; positivity
  let P : Fin (r+1) → Finset (Fin N) := fun _ => Finset.univ
  have hCoords (i : WeightIndex d N r) : i ∈ selectiveNetworkCoordinates P := by
    rcases i with ⟨_,_⟩ | (⟨_,_,_⟩ | _) <;> simp [selectiveNetworkCoordinates, P]
  have hMap : π.map unwhiten = ρ := by
    have he : π.map unwhiten = selectiveNetworkComparison w σ h P := by
      unfold π gaussianComparison selectiveNetworkComparison selectiveGaussian
      simp only [hCoords, if_true]
      rfl
    rw [he, selectiveNetworkComparison_product hd hN w hσ]
    simp only [hCoords, if_true, ρ]
  have hPrior : (isotropic (I := WeightIndex d N r) v).map unwhiten = μ :=
    map_isotropic_eq_smallPrior hd hN hσ
  have hKL : klDiv ρ μ ≤ klDiv π (isotropic v) := by
    rw [← hMap,← hPrior]
    exact RobustEntropy.klDiv_map_le π (isotropic v) (continuous_unwhiten d N r).measurable
  obtain ⟨hFin,hCost⟩ := gaussianComparison_shrink_kl (a := whiten w) hv0 hh hh₁
  change klDiv π (isotropic v) ≠ ∞ at hFin
  have hW : squareEnergy (whiten w) = weightedSquaredNorm w := by
    unfold squareEnergy
    rw [← weightedSquaredNorm_unwhiten hd hN, unwhiten_whiten hd hN]
  refine ⟨ne_top_of_le_ne_top hFin hKL,?_⟩
  change 2*(v:ℝ)*(klDiv π (isotropic v)).toReal ≤ _ at hCost
  rw [hv,hW] at hCost
  exact (mul_le_mul_of_nonneg_left (ENNReal.toReal_mono hFin hKL) (by positivity)).trans hCost

/-- The comparison loss and energy bound in the paper, on every
bounded sample with the literal likelihood temperature. -/
theorem relu_finite_posterior_comparison {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    (w : Weights d N r) {E U D₀ : ℝ} (hE : 0 ≤ E) (hU : 0 ≤ U)
    (hLayer : ∀ k, weightedLayerEnergy w k ≤ E/(r+2:ℝ))
    (hQ : weightedSquaredNorm w ≤ E)
    {σ l : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l) (hl₁ : l ≤ 1)
    (hD₀ : (Fintype.card (WeightIndex d N r):ℝ)*σ^2 ≤ D₀)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1)
    (hAmp : ∀ i, |output BatchTwoActivation.relu w (S i).1| ≤ U) :
    let F := fun v => empiricalRisk S (output BatchTwoActivation.relu v)
    let π := gibbs (smallPrior d N r σ) F (2*l*σ^2)
    let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt (E/(r+2:ℝ))+1)^(r+1)
    let G := E+1+D₀*Real.log 2+2*D₀*Real.log (4*K*(U+1)/l)
    (∫ v, F v ∂π)+(l/2)*(∫ v, weightedSquaredNorm v ∂π) ≤ F w+l*G := by
  intro F π K G
  let L := (r+2:ℝ)
  let e := E/L
  let Q := weightedSquaredNorm (d := d) (N := N) (r := r)
  let t := 2*l*σ^2
  let h := (l/(4*K*(U+1))).toNNReal
  let μ := smallPrior d N r σ
  let ρ := Measure.pi (fun i : WeightIndex d N r =>
    gaussianReal (w i) (h^2*(smallVariance d N r σ i).toNNReal))
  have ht : 0 < t := by unfold t; positivity
  have he : 0 ≤ e := by unfold e L; positivity
  have hK : 1 ≤ K := by
    have hl2 : 1 ≤ L := by unfold L; linarith only [Nat.cast_nonneg (α := ℝ) r]
    have hs : 1 ≤ Real.sqrt 2 := (Real.le_sqrt (by norm_num) (by norm_num)).2 (by norm_num)
    have hPow : 1 ≤ (Real.sqrt e+1)^(r+1) := one_le_pow₀ (by linarith only [Real.sqrt_nonneg e])
    change 1 ≤ Real.sqrt 2*L*(Real.sqrt e+1)^(r+1)
    calc
      _ = (1:ℝ)*1*1 := by norm_num
      _ ≤ _ := mul_le_mul (mul_le_mul hs hl2 (by norm_num) (by positivity))
        hPow (by norm_num) (by positivity)
  have hH : (h:ℝ) = l/(4*K*(U+1)) := Real.coe_toNNReal _ (by positivity)
  have hh : 0 < (h:ℝ) := by rw [hH]; positivity
  have hh₁ : (h:ℝ) ≤ 1 := by
    rw [hH]
    apply (div_le_one (by positivity)).2
    nlinarith only [hK,hU,hl₁,mul_nonneg (sub_nonneg.mpr hK) hU]
  let ε := K*(h:ℝ)
  have hε : ε = l/(4*(U+1)) := by unfold ε; rw [hH]; field_simp
  have hε0 : 0 ≤ ε := by rw [hε]; positivity
  have hε₁ : ε ≤ 1 := by
    rw [hε]
    exact (div_le_one (by positivity)).2 (by linarith only [hU,hl₁])
  have hErr : 2*(U+1)*ε+ε^2 ≤ l := by
    have hMul : (4*(U+1))*ε = l := by rw [hε]; field_simp
    nlinarith only [hMul, mul_nonneg (sub_nonneg.mpr hε₁) hε0, mul_nonneg hU hε0]
  have hCont : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hCont (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF0 (v) : 0 ≤ F v := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  letI : IsProbabilityMeasure ρ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hApprox i := finite_relu_perturbation hd hN w he hLayer hσ hscale hh₁ (S i).1 (hx i)
  have hRes i : |output BatchTwoActivation.relu w (S i).1-(S i).2| ≤ U+1 :=
    (abs_sub _ _).trans (add_le_add (hAmp i) (hy i))
  have hEps i : Real.sqrt (∫ v, (output BatchTwoActivation.relu v (S i).1-
      output BatchTwoActivation.relu w (S i).1)^2 ∂ρ) ≤ ε := by
    change _ ≤ Real.sqrt 2*(r+2:ℝ)*(Real.sqrt e+1)^(r+1)*(h:ℝ)
    convert (hApprox i).2 using 1
    ring
  obtain ⟨hρ,hLoss⟩ := empirical_perturbation_comparison ρ hn S (output BatchTwoActivation.relu)
    (output BatchTwoActivation.relu w) (fun i => (continuous_output_weights hCont (S i).1).measurable)
    (fun i => (hApprox i).1) hEps hRes
  have hLoss' : (∫ v, F v ∂ρ) ≤ F w+l := by linarith only [hLoss,hErr]
  obtain ⟨hFin,hCost⟩ := fullNetworkComparison_shrink_kl hd hN w hσ hh hh₁
  obtain ⟨hExp,hMgf⟩ := smallPrior_quarter_log_mgf hd hN hσ
  let c := 1/(4*σ^2)
  have hc : 0 < c := by unfold c; positivity
  have hExp' : Integrable (fun v => Real.exp (c*Q v)) μ := by
    simpa only [c,Q,μ,one_div_mul_eq_div] using hExp
  have hMgf' : Real.log (∫ v, Real.exp (c*Q v) ∂μ) ≤
      (Fintype.card (WeightIndex d N r):ℝ)*Real.log 2/2 := by
    simpa only [c,Q,μ,one_div_mul_eq_div] using hMgf.le
  have hQI : Integrable Q μ := by
    apply ((hExp'.div_const c)).mono' continuous_weightedEnergy.measurable.aestronglyMeasurable
    refine ae_of_all _ fun v => ?_
    rw [Real.norm_eq_abs,abs_of_nonneg (weightedSquaredNorm_nonneg v)]
    apply (le_div_iff₀ hc).2
    linarith only [Real.add_one_le_exp (c*Q v)]
  have hEnergy := posterior_energy_comparison μ ρ hF hF0 (prior_relu_empirical_integrable hd hN hσ hscale S hx)
    hQI ht hExp' hMgf' hFin hρ
  have htc : t*c = l/2 := by unfold t c; field_simp; norm_num
  have hCost' : t*(klDiv ρ μ).toReal ≤
      l*(E+2*D₀*Real.log ((h:ℝ)⁻¹)) := by
    have hhlog : 0 ≤ Real.log ((h:ℝ)⁻¹) := Real.log_nonneg ((one_le_inv₀ hh).2 hh₁)
    have hKL : 2*σ^2*(klDiv ρ μ).toReal ≤ E+2*D₀*Real.log ((h:ℝ)⁻¹) := by
      have hMul := mul_le_mul_of_nonneg_right hD₀ hhlog
      linarith only [hCost,hMul,hQ]
    have hh' := mul_le_mul_of_nonneg_left hKL hl.le
    unfold t
    linarith only [hh']
  have hMgfCost : t*((Fintype.card (WeightIndex d N r):ℝ)*Real.log 2/2) ≤ l*D₀*Real.log 2 := by
    have hMul := mul_le_mul_of_nonneg_left hD₀ (show 0 ≤ l*Real.log 2 by
      positivity [Real.log_pos (by norm_num : (1:ℝ)<2)])
    unfold t
    linarith only [hMul]
  have hInv : (h:ℝ)⁻¹ = 4*K*(U+1)/l := by rw [hH, inv_div]
  change (∫ v, F v ∂π)+t*c*(∫ v, Q v ∂π) ≤ _ at hEnergy
  rw [htc] at hEnergy
  unfold G
  rw [← hInv]
  linarith only [hEnergy,hLoss',hCost',hMgfCost]

end
end NeuralGeneralization.Agnostic
