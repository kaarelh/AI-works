import NeuralGeneralization.AgnosticReluProfileMoments
import NeuralGeneralization.AgnosticEntropy
import NeuralGeneralization.AgnosticLeaveOneOut

/-! Expected empirical loss of a Gaussian comparator, and the resulting
finite-temperature variational comparison for the sharp ReLU paper. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set InformationTheory
open ConcreteModel BatchTwoContinuous
open BatchTwoActivation (weightedLayerEnergy)
open scoped BigOperators NNReal ENNReal

noncomputable section

set_option maxHeartbeats 1600000

private theorem shifted_square_mean {W : Type*} [MeasurableSpace W]
    (ρ : Measure W) [IsProbabilityMeasure ρ] (f : W → ℝ) (hf : Measurable f) (b : ℝ)
    (h₂ : Integrable (fun w => (f w)^2) ρ) {ε : ℝ}
    (hε : Real.sqrt (∫ w, (f w)^2 ∂ρ) ≤ ε) :
    Integrable (fun w => (f w+b)^2) ρ ∧
      (∫ w, (f w+b)^2 ∂ρ) ≤ b^2+2*|b| *ε+ε^2 := by
  have h₁ : Integrable f ρ := by
    apply (h₂.add (integrable_const (1:ℝ))).mono' hf.aestronglyMeasurable
    exact ae_of_all _ (fun w => by
      change ‖f w‖ ≤ (f w)^2+1
      rw [Real.norm_eq_abs, ← sq_abs]
      nlinarith only [sq_nonneg (|f w|-1)])
  have hLin : Integrable (fun w => (2*b)*f w) ρ := h₁.const_mul _
  let Q := ∫ w, (f w)^2 ∂ρ
  have hQ : 0 ≤ Q := integral_nonneg (fun _ => sq_nonneg _)
  have hε0 := (Real.sqrt_nonneg Q).trans hε
  have hQε : Q ≤ ε^2 := by
    have h := pow_le_pow_left₀ (Real.sqrt_nonneg Q) hε 2
    rwa [Real.sq_sqrt hQ] at h
  have hMean : |∫ w, f w ∂ρ| ≤ ε := by
    apply (sq_le_sq₀ (abs_nonneg _) hε0).mp
    rw [sq_abs]
    exact (sq_integral_le_integral_sq ρ f h₁ h₂).trans hQε
  have hExpand : (fun w => (f w+b)^2) = fun w => (f w)^2+(2*b)*f w+b^2 := by
    funext w
    ring
  rw [hExpand]
  refine ⟨(h₂.add hLin).add (integrable_const _), ?_⟩
  have hAdd := integral_add (h₂.add hLin) (integrable_const (b^2))
  change (∫ w, (f w)^2+(2*b)*f w+b^2 ∂ρ) =
    (∫ w, (f w)^2+(2*b)*f w ∂ρ)+(∫ _, b^2 ∂ρ) at hAdd
  rw [hAdd, integral_add h₂ hLin, integral_const_mul, integral_const, probReal_univ, one_smul]
  have hCross : b*(∫ w, f w ∂ρ) ≤ |b| *ε := by
    calc
      _ ≤ |b| *|∫ w, f w ∂ρ| := by rw [← abs_mul]; exact le_abs_self _
      _ ≤ _ := mul_le_mul_of_nonneg_left hMean (abs_nonneg _)
  linarith only [hCross, hQε]

theorem empirical_perturbation_comparison {W X : Type*} [MeasurableSpace W]
    (ρ : Measure W) [IsProbabilityMeasure ρ] {n : ℕ} (hn : 0 < n) (S : Fin n → X × ℝ)
    (f : W → X → ℝ) (g : X → ℝ)
    (hf : ∀ i, Measurable (fun w => f w (S i).1))
    (h₂ : ∀ i, Integrable (fun w => (f w (S i).1-g (S i).1)^2) ρ)
    {ε U : ℝ} (hε : ∀ i, Real.sqrt (∫ w, (f w (S i).1-g (S i).1)^2 ∂ρ) ≤ ε)
    (hU : ∀ i, |g (S i).1-(S i).2| ≤ U) :
    Integrable (fun w => empiricalRisk S (f w)) ρ ∧
      (∫ w, empiricalRisk S (f w) ∂ρ) ≤ empiricalRisk S g+2*U*ε+ε^2 := by
  have hε0 : 0 ≤ ε :=
    (Real.sqrt_nonneg _).trans (hε ⟨0,hn⟩)
  have hSample (i : Fin n) :
      Integrable (fun w => (f w (S i).1-(S i).2)^2) ρ ∧
        (∫ w, (f w (S i).1-(S i).2)^2 ∂ρ) ≤ (g (S i).1-(S i).2)^2+2*U*ε+ε^2 := by
    let b := g (S i).1-(S i).2
    obtain ⟨hI,hE⟩ := shifted_square_mean ρ (fun w => f w (S i).1-g (S i).1)
      ((hf i).sub_const _) b (h₂ i) (hε i)
    have hEq (w : W) : f w (S i).1-g (S i).1+b = f w (S i).1-(S i).2 := by dsimp [b]; ring
    simp only [hEq] at hI hE
    dsimp only [b] at hE
    refine ⟨hI,hE.trans ?_⟩
    have h := mul_le_mul_of_nonneg_right (hU i) hε0
    linarith only [h]
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  unfold empiricalRisk
  have hI := integrable_finsetSum Finset.univ (fun i _ => (hSample i).1)
  refine ⟨hI.div_const _, ?_⟩
  rw [integral_div, integral_finsetSum _ (fun i _ => (hSample i).1)]
  calc
    _ ≤ (∑ i, ((g (S i).1-(S i).2)^2+2*U*ε+ε^2))/(n:ℝ) :=
      div_le_div_of_nonneg_right (Finset.sum_le_sum (fun i _ => (hSample i).2)) hnR.le
    _ = _ := by
      simp only [Finset.sum_add_distrib, Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul]
      field_simp

private theorem relu_prior_output_square {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let F := fun w : Weights d N r => (output BatchTwoActivation.relu w x)^2
    Integrable F (smallPrior d N r σ) ∧
      (∫ w, F w ∂smallPrior d N r σ) ≤ 2*(r+2:ℝ) := by
  intro F
  let z : Weights d N r := 0
  let P : Fin (r+1) → Finset (Fin N) := fun _ => Finset.univ
  have hP : sparseMeanSupport P z := by simp [sparseMeanSupport, z]
  have hz : ∀ i, weightedLayerEnergy z i ≤ 0 := by
    intro i
    rcases i with k | b
    · simp [weightedLayerEnergy, z]
    · cases b <;> simp [weightedLayerEnergy, z]
  have hy : output BatchTwoActivation.relu z x = 0 := by simp [output, z]
  have hLaw : selectiveNetworkComparison z σ 1 P = smallPrior d N r σ := by
    rw [selectiveNetworkComparison_product hd hN z hσ]
    simp [smallPrior, productGaussian, z]
  have h := selective_relu_squared_error hd hN z P hP le_rfl hz hσ hscale (h := 1)
    (by norm_num) x hx
  simpa only [hLaw, hy, sub_zero, NNReal.coe_one, one_pow, mul_one, zero_add] using h

theorem prior_relu_output_integrable {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    Integrable (fun w : Weights d N r => output BatchTwoActivation.relu w x) (smallPrior d N r σ) := by
  let f := fun w : Weights d N r => output BatchTwoActivation.relu w x
  have hSq : Integrable (fun w => (f w)^2) (smallPrior d N r σ) :=
    (relu_prior_output_square hd hN hσ hscale x hx).1
  have hf : Measurable f :=
    (continuous_output_weights (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id) x).measurable
  apply (hSq.add (integrable_const (1:ℝ))).mono' hf.aestronglyMeasurable
  exact ae_of_all _ (fun w => by
    change ‖f w‖ ≤ (f w)^2+1
    rw [Real.norm_eq_abs, ← sq_abs]
    nlinarith only [sq_nonneg (|f w|-1)])

theorem prior_relu_residual_sq_integrable {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) (y : ℝ) :
    Integrable (fun w : Weights d N r => (output BatchTwoActivation.relu w x-y)^2)
      (smallPrior d N r σ) := by
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have h := (shifted_square_mean (smallPrior d N r σ)
    (fun w => output BatchTwoActivation.relu w x) (continuous_output_weights hφ x).measurable
    (-y) (relu_prior_output_square hd hN hσ hscale x hx).1 le_rfl).1
  simpa only [sub_eq_add_neg] using h

theorem prior_relu_empirical_integrable {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) :
    Integrable (fun w => empiricalRisk S (output BatchTwoActivation.relu w)) (smallPrior d N r σ) := by
  unfold empiricalRisk
  exact (integrable_finsetSum _ (fun i _ =>
    prior_relu_residual_sq_integrable hd hN hσ hscale (S i).1 (hx i) (S i).2)).div_const _

theorem prior_relu_empirical_loss_le {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1) :
    (∫ w, empiricalRisk S (output BatchTwoActivation.relu w) ∂smallPrior d N r σ) ≤ 4*(r+2:ℝ)+2 := by
  let μ := smallPrior d N r σ
  let f (i : Fin n) (w : Weights d N r) := output BatchTwoActivation.relu w (S i).1
  have hInt (i : Fin n) : Integrable (fun w => (f i w-(S i).2)^2) μ :=
    prior_relu_residual_sq_integrable hd hN hσ hscale (S i).1 (hx i) (S i).2
  have hPoint (i : Fin n) : (∫ w, (f i w-(S i).2)^2 ∂μ) ≤ 4*(r+2:ℝ)+2 := by
    obtain ⟨hfI,hfB⟩ := relu_prior_output_square hd hN hσ hscale (S i).1 (hx i)
    change Integrable (fun w => (f i w)^2) μ at hfI
    change (∫ w, (f i w)^2 ∂μ) ≤ _ at hfB
    have hy2 := pow_le_pow_left₀ (abs_nonneg _) (hy i) 2
    rw [sq_abs,one_pow] at hy2
    calc
      _ ≤ ∫ w, 2*(f i w)^2+2 ∂μ :=
        integral_mono (hInt i) ((hfI.const_mul 2).add (integrable_const 2))
          (fun w => by nlinarith only [hy2, sq_nonneg (f i w+(S i).2)])
      _ = 2*(∫ w, (f i w)^2 ∂μ)+2 := by
        rw [integral_add (hfI.const_mul 2) (integrable_const 2),
          integral_const_mul, integral_const, probReal_univ, one_smul]
      _ ≤ _ := by linarith only [hfB]
  unfold empiricalRisk
  rw [integral_div, integral_finsetSum _ (fun i _ => hInt i)]
  calc
    _ ≤ (∑ _i : Fin n, (4*(r+2:ℝ)+2))/(n:ℝ) :=
      div_le_div_of_nonneg_right (Finset.sum_le_sum (s := Finset.univ) (fun i _ => hPoint i))
        (Nat.cast_nonneg _)
    _ ≤ _ := by
      by_cases hn : n = 0
      · simp [hn]
        positivity
      · simp only [Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul]
        rw [mul_comm (n:ℝ), mul_div_cancel_right₀ _ (Nat.cast_ne_zero.mpr hn)]

/-- Variational comparison with the sparse perturbation used on the
low-temperature side of the sharp ReLU lower bound. -/
theorem selective_relu_empirical_gibbs {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) (hP : sparseMeanSupport P w)
    {e : ℝ} (he : 0 ≤ e) (hwe : ∀ k, weightedLayerEnergy w k ≤ e)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1)
    {h : ℝ≥0} (hh : 0 < (h:ℝ)) (hh1 : (h:ℝ) ≤ 1)
    {l : ℝ} (hl : 0 < l) (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    {U : ℝ} (hU : ∀ i, |output BatchTwoActivation.relu w (S i).1-(S i).2| ≤ U) :
    let F := fun w => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior d N r σ) F (2*l*σ^2)
    let ε := Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(e+1)^((r+1:ℝ)/2)
    (∫ v, F v ∂π) ≤ F w+2*U*ε+ε^2+
      l*(weightedSquaredNorm w+2*((d:ℝ)+2+∑ k : Fin r, ((P k.succ).card:ℝ))*Real.log ((h:ℝ)⁻¹)) := by
  intro F π ε
  let μ := smallPrior d N r σ
  let ρ := selectiveNetworkComparison w σ h P
  let t := 2*l*σ^2
  have ht : 0 < t := by dsimp [t]; positivity
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF0 (v) : 0 ≤ F v := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  obtain ⟨hFin,hCost,hPert⟩ := relu_profile_comparison hd hN w P hP he hwe hσ hscale hh hh1
  obtain ⟨hI,hE⟩ := empirical_perturbation_comparison ρ hn S (output BatchTwoActivation.relu)
    (output BatchTwoActivation.relu w) (fun i => (continuous_output_weights hφ (S i).1).measurable)
    (fun i => (hPert (S i).1 (hx i)).1) (fun i => (hPert (S i).1 (hx i)).2) hU
  have hVE := freeEnergy_le_comparison μ ρ hF hF0 ht hFin hI
  obtain ⟨_,hEq⟩ := freeEnergy_eq_gibbs μ hF hF0
    (prior_relu_empirical_integrable hd hN hσ hscale S hx) ht
  have hEq' : (∫ v, F v ∂π) ≤ freeEnergy μ F t := by
    rw [hEq]
    exact le_add_of_nonneg_right (mul_nonneg ht.le ENNReal.toReal_nonneg)
  apply hEq'.trans (hVE.trans _)
  have hc := mul_le_mul_of_nonneg_left hCost hl.le
  change (∫ v, F v ∂ρ) ≤ F w+2*U*ε+ε^2 at hE
  dsimp only [t]
  nlinarith only [hc,hE]

end
end NeuralGeneralization.Agnostic
