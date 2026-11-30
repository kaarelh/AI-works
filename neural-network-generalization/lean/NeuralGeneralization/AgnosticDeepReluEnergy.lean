import NeuralGeneralization.BatchTwoOnlineReluBalancedCoordinates
import NeuralGeneralization.BatchTwoOnlineReluStability
import NeuralGeneralization.AgnosticShallowRelu

/-! The exact depth-dependent amplitude and layer balancing for the
continuous-input ReLU networks in the sharp regression manuscript. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous BatchTwoOnlineReluFinite BatchTwoActivation
open BatchTwoContinuousDepthPaper (normalizedInput normalizedLayerNorm
  layerNormAt layerNormAt_fin normalizedLayerNorm_nonneg normalizedLayerNorm_energy)
open scoped BigOperators

noncomputable section

theorem normalized_input_cube_bound {d : ℕ} (hd : 0 < d) (x : RealInput d)
    (hx : ∀ j, |x j| ≤ 1) :
    ‖normalizedInput x‖ ≤ Real.sqrt (((d:ℝ)+1)/d) := by
  have hdR : 0 < (d:ℝ) := by exact_mod_cast hd
  apply (sq_le_sq₀ (norm_nonneg _) (Real.sqrt_nonneg _)).mp
  rw [Real.sq_sqrt (by positivity)]
  simp only [EuclideanSpace.real_norm_sq_eq, normalizedInput,
    div_pow, Real.sq_sqrt hdR.le, ← Finset.sum_div, augmentedInput_sq_sum]
  apply div_le_div_of_nonneg_right _ hdR.le
  have hsum : (∑ j, (x j)^2) ≤ ∑ _ : Fin d, (1:ℝ) := Finset.sum_le_sum (fun i _ => by
    have h := pow_le_pow_left₀ (abs_nonneg _) (hx i) 2
    rwa [sq_abs, one_pow] at h)
  have hsum' : ∑ j, (x j)^2 ≤ (d:ℝ) := by simpa using hsum
  linarith

theorem normalized_trace_le_product {d N r : ℕ} (hN : 0 < N)
    (u : Weights d N r) (x : RealInput d) (j : ℕ) (hj : j ≤ r+2) :
    normalizedNormTrace u x j ≤ ‖normalizedInput x‖ * ∏ t ∈ Finset.range j, layerNormAt u t := by
  induction j with
  | zero => simp [normalizedNormTrace]
  | succ j ih =>
    have hj' : j < r+2 := by omega
    have hu : 0 ≤ layerNormAt u j := by
      rw [layerNormAt, dif_pos hj']
      exact normalizedLayerNorm_nonneg u _
    apply (normalizedNormTrace_step hN u x j hj').trans
    apply (mul_le_mul_of_nonneg_left (ih hj'.le) hu).trans_eq
    rw [Finset.prod_range_succ]
    ring

/-- Sharp uniform amplitude when the Frobenius energies of all actual
layers sum to at most (K), at every width. -/
theorem deep_relu_energy_amplitude {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {K : ℝ} (hK : 0 < K) (hQ : weightedSquaredNorm w ≤ K)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    |output BatchTwoActivation.relu w x| ≤
      Real.sqrt (((d:ℝ)+1)/d)*(K/(r+2:ℝ))^((r+2:ℝ)/2) := by
  let u := whiten w
  have htrace := normalized_trace_le_product hN u x (r+2) le_rfl
  have heq : normalizedNormTrace u x (r+2) = |output BatchTwoActivation.relu w x| := by
    rw [show r+2 = (r+1)+1 by omega, normalizedNormTrace, if_neg (by omega : ¬r+1 ≤ r),
      normalizedOutput_eq_output hd hN, show unwhiten u = w from unwhiten_whiten hd hN w]
  rw [heq, ← Fin.prod_univ_eq_prod_range] at htrace
  simp only [layerNormAt_fin] at htrace
  have hnorm : ∑ i, (normalizedLayerNorm u i)^2 ≤ K := by
    rw [normalizedLayerNorm_energy, ← weightedSquaredNorm_unwhiten hd hN,
      show unwhiten u = w from unwhiten_whiten hd hN w]
    exact hQ
  have hprod := product_le_average_power (fun i => (normalizedLayerNorm u i)^2)
    (fun i => sq_nonneg _) hK hnorm
  simp only [Fintype.card_fin, Nat.cast_add, Nat.cast_ofNat] at hprod
  have hbase : 0 ≤ K/(r+2:ℝ) := by positivity
  have hR : ((K/(r+2:ℝ))^((r+2:ℝ)/2))^2 = (K/(r+2:ℝ))^(r+2) := by
    rw [← Real.rpow_mul_natCast hbase]
    have hcancel : ((r+2:ℝ)/2) * (↑(2:ℕ):ℝ) = ↑(r+2:ℕ) := by push_cast; ring
    rw [hcancel, Real.rpow_natCast]
  have hprod' : ∏ i, normalizedLayerNorm u i ≤ (K/(r+2:ℝ))^((r+2:ℝ)/2) := by
    apply (sq_le_sq₀ (Finset.prod_nonneg fun i _ => normalizedLayerNorm_nonneg u i)
      (Real.rpow_nonneg hbase _)).mp
    rw [hR, ← Finset.prod_pow]
    exact hprod
  exact htrace.trans (mul_le_mul (normalized_input_cube_bound hd x hx) hprod'
    (Finset.prod_nonneg fun i _ => normalizedLayerNorm_nonneg u i) (Real.sqrt_nonneg _))

theorem rescale_relu_real_input {d N r : ℕ} (b : Fin r ⊕ Bool → ℝ)
    (hb : ∀ i, 0 ≤ b i) (w : Weights d N r) (x : RealInput d) :
    output BatchTwoActivation.relu (rescaleReluLayers b w) x =
      (∏ i, b i)*output BatchTwoActivation.relu w x := by
  have hFirst : BatchTwoContinuous.firstHidden BatchTwoActivation.relu (rescaleReluLayers b w) x =
      fun i => b (.inr true)*BatchTwoContinuous.firstHidden BatchTwoActivation.relu w x i := by
    funext i
    simp only [BatchTwoContinuous.firstHidden, rescaleReluLayers, mul_assoc, ← Finset.mul_sum,
      relu_mul_nonneg (hb (.inr true))]
  unfold output BatchTwoContinuous.finalHidden
  rw [hFirst, rescaleReluLayers_fold b hb w _ _ (hb (.inr true))]
  simp only [rescaleReluLayers, ← Fin.prod_univ_def, Fintype.prod_sum_type, Fintype.prod_bool]
  rw [Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro i _
  ring

/-- Exact energy balancing on the continuous cube and off it as well.
The energy product is unchanged by zero padding and the first/readout
width rescaling, which can be handled before or after this homogenization. -/
theorem balance_relu_real_input_zero_preserving {d N r : ℕ} (w : Weights d N r)
    (hpos : ∀ i, 0 < weightedLayerEnergy w i) :
    ∃ v : Weights d N r,
      (∀ x, output BatchTwoActivation.relu v x = output BatchTwoActivation.relu w x) ∧
      (∀ i, weightedLayerEnergy v i =
        (∏ j, weightedLayerEnergy w j)^((r+2:ℝ)⁻¹)) ∧
      (∀ a, w a = 0 → v a = 0) := by
  obtain ⟨b, hb, hprod, he⟩ := exists_balancing_factors (weightedLayerEnergy w) hpos
  refine ⟨rescaleReluLayers b w, ?_, ?_, ?_⟩
  · intro x
    rw [rescale_relu_real_input b (fun i => (hb i).le), hprod, one_mul]
  · intro i
    rw [rescaleReluLayers_energy, he]
    simp only [Fintype.card_sum, Fintype.card_fin, Fintype.card_bool, Nat.cast_add, Nat.cast_ofNat]
  · intro a ha
    cases a with
    | inl _ => simp [rescaleReluLayers,ha]
    | inr a => cases a <;> simp [rescaleReluLayers,ha]

/-- Exact energy balancing on the continuous cube and off it as well.
The energy product is unchanged by zero padding and the first/readout
width rescaling, which can be handled before or after this homogenization. -/
theorem balance_relu_real_input {d N r : ℕ} (w : Weights d N r)
    (hpos : ∀ i, 0 < weightedLayerEnergy w i) :
    ∃ v : Weights d N r,
      (∀ x, output BatchTwoActivation.relu v x = output BatchTwoActivation.relu w x) ∧
      (∀ i, weightedLayerEnergy v i =
        (∏ j, weightedLayerEnergy w j)^((r+2:ℝ)⁻¹)) := by
  obtain ⟨v,hv,he,_⟩ := balance_relu_real_input_zero_preserving w hpos
  exact ⟨v,hv,he⟩

end
end NeuralGeneralization.Agnostic
