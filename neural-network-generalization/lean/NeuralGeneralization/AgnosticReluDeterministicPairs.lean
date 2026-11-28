import NeuralGeneralization.AgnosticReluLowerPosterior
import NeuralGeneralization.BatchTwoOnlineReluStability

/-! Input-pair control for the objective minimizers in the strong-prior
form of the sharp ReLU lower bound. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory
open ConcreteModel BatchTwoContinuous BatchTwoOnlineReluFinite
open BatchTwoContinuousDepthPaper (normalizedInput normalizedLayerNorm
  normalizedLayerNorm_nonneg normalizedLayerNorm_energy layerNormAt layerNormAt_fin
  layerNormAt_zero layerNormAt_internal layerNormAt_last firstEnergyOperator
  internalEnergyOperator firstEnergyOperator_le_layer internalEnergyOperator_le_layer
  readoutEnergyVector normalizedLayerNorm_last)
open BatchTwoContinuous.PairMoments
open scoped BigOperators RealInnerProductSpace

noncomputable section
set_option maxHeartbeats 1700000

private theorem normalized_input_pair_norm {d : ℕ} (x y : RealInput d) :
    ‖normalizedInput x-normalizedInput y‖ = Real.sqrt (inputDistanceSq x y/d) := by
  have h : 0 ≤ (d:ℝ) := Nat.cast_nonneg d
  have hs : 0 ≤ inputDistanceSq x y/d := div_nonneg (inputDistanceSq_nonneg x y) h
  apply (sq_eq_sq₀ (norm_nonneg _) (Real.sqrt_nonneg _)).mp
  rw [Real.sq_sqrt hs]
  simp only [EuclideanSpace.real_norm_sq_eq, PiLp.sub_apply, normalizedInput,
    ← sub_div, div_pow, Real.sq_sqrt h, ← Finset.sum_div]
  rw [Fin.sum_univ_succ]
  simp [augmentedInput, inputDistanceSq]

private theorem normalized_first_input_pair {d N r : ℕ} (hN : 0 < N)
    (u : Weights d N r) (x y : RealInput d) :
    ‖normalizedFirst u x-normalizedFirst u y‖ ≤ normalizedLayerNorm u 0*‖normalizedInput x-normalizedInput y‖ := by
  apply (normalizedActivation_difference hN _ _).trans
  rw [← map_sub]
  exact ((firstEnergyOperator u).le_opNorm _).trans
    (mul_le_mul_of_nonneg_right (firstEnergyOperator_le_layer u) (norm_nonneg _))

private theorem normalized_step_input_pair {d N r : ℕ} (hN : 0 < N)
    (u : Weights d N r) (x y : EuclideanSpace ℝ (Fin N)) (j : Fin r) :
    ‖normalizedStep u x j-normalizedStep u y j‖ ≤ normalizedLayerNorm u j.castSucc.succ*‖x-y‖ := by
  apply (normalizedActivation_difference hN _ _).trans
  rw [← map_sub]
  exact ((internalEnergyOperator u j).le_opNorm _).trans
    (mul_le_mul_of_nonneg_right (internalEnergyOperator_le_layer u j) (norm_nonneg _))

private theorem normalized_output_input_pair {d N r : ℕ} (u : Weights d N r) (x y : RealInput d) :
    |normalizedOutput u x-normalizedOutput u y| ≤
      normalizedLayerNorm u (Fin.last (r+1))*‖normalizedAfter u x r-normalizedAfter u y r‖ := by
  rw [normalizedOutput, normalizedOutput, ← inner_sub_right, normalizedLayerNorm_last]
  exact abs_real_inner_le_norm _ _

private def normalizedPairTrace {d N r : ℕ} (u : Weights d N r) (x y : RealInput d) : ℕ → ℝ
  | 0 => ‖normalizedInput x-normalizedInput y‖
  | j+1 =>
    if j ≤ r then ‖normalizedAfter u x j-normalizedAfter u y j‖
    else |normalizedOutput u x-normalizedOutput u y|

private theorem normalized_pairTrace_step {d N r : ℕ} (hN : 0 < N) (u : Weights d N r)
    (x y : RealInput d) (j : ℕ) (hj : j < r+2) :
    normalizedPairTrace u x y (j+1) ≤ layerNormAt u j*normalizedPairTrace u x y j := by
  cases j with
  | zero =>
    simpa [normalizedPairTrace, normalizedAfter_zero,layerNormAt_zero] using normalized_first_input_pair hN u x y
  | succ j =>
    by_cases h : j < r
    · let s : Fin r := ⟨j,h⟩
      have hh := normalized_step_input_pair hN u (normalizedAfter u x j) (normalizedAfter u y j) s
      rw [← normalizedAfter_succ u x s, ← normalizedAfter_succ u y s] at hh
      simpa only [normalizedPairTrace,if_pos (by omega : j+1 ≤ r),if_pos (by omega : j ≤ r),
        ← layerNormAt_internal,s] using hh
    · have he : j=r := by omega
      subst j
      simpa only [normalizedPairTrace,if_pos le_rfl,if_neg (by omega : ¬ r+1 ≤ r),layerNormAt_last]
        using normalized_output_input_pair u x y

private theorem normalized_pairTrace_le_product {d N r : ℕ} (hN : 0 < N)
    (u : Weights d N r) (x y : RealInput d) (j : ℕ) (hj : j ≤ r+2) :
    normalizedPairTrace u x y j ≤ ‖normalizedInput x-normalizedInput y‖ *
      ∏ t ∈ Finset.range j, layerNormAt u t := by
  induction j with
  | zero => simp [normalizedPairTrace]
  | succ j ih =>
    have hj' : j < r+2 := by omega
    have hu : 0 ≤ layerNormAt u j := by
      rw [layerNormAt,dif_pos hj']
      exact normalizedLayerNorm_nonneg u _
    apply (normalized_pairTrace_step hN u x y j hj').trans
    apply (mul_le_mul_of_nonneg_left (ih hj'.le) hu).trans_eq
    rw [Finset.prod_range_succ]
    ring

/-- The actual network's squared input-pair difference has a
width-independent upper bound under a deterministic energy budget. -/
theorem relu_output_pair_bound {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {K : ℝ} (hK : 0 ≤ K) (hQ : weightedSquaredNorm w ≤ K)
    (x y : RealInput d) :
    |output BatchTwoActivation.relu w x-output BatchTwoActivation.relu w y| ≤
      Real.sqrt ((inputDistanceSq x y/d)*K^(r+2)) := by
  let u := whiten w
  have htrace := normalized_pairTrace_le_product hN u x y (r+2) le_rfl
  have heq : normalizedPairTrace u x y (r+2) =
      |output BatchTwoActivation.relu w x-output BatchTwoActivation.relu w y| := by
    rw [show r+2 = (r+1)+1 by omega, normalizedPairTrace, if_neg (by omega : ¬r+1 ≤ r),
      normalizedOutput_eq_output hd hN,normalizedOutput_eq_output hd hN,unwhiten_whiten hd hN]
  rw [heq, normalized_input_pair_norm, ← Fin.prod_univ_eq_prod_range] at htrace
  simp only [layerNormAt_fin] at htrace
  have hnorm : ∑ i, (normalizedLayerNorm u i)^2 ≤ K := by
    rw [normalizedLayerNorm_energy, ← weightedSquaredNorm_unwhiten hd hN,
      show unwhiten u = w from unwhiten_whiten hd hN w]
    exact hQ
  have hNle (i : Fin (r+2)) : normalizedLayerNorm u i ≤ Real.sqrt K := by
    apply (Real.le_sqrt (normalizedLayerNorm_nonneg u i) hK).mpr
    exact (Finset.single_le_sum (fun i _ => sq_nonneg (normalizedLayerNorm u i)) (Finset.mem_univ i)).trans hnorm
  have hprod : ∏ i, normalizedLayerNorm u i ≤ (Real.sqrt K)^(r+2) := by
    simpa only [Finset.prod_const,Finset.card_univ,Fintype.card_fin] using
      (Finset.prod_le_prod (s := Finset.univ) (fun i _ => normalizedLayerNorm_nonneg u i) (fun i _ => hNle i))
  refine htrace.trans ((mul_le_mul_of_nonneg_left hprod (Real.sqrt_nonneg _)).trans_eq ?_)
  rw [Real.sqrt_mul (div_nonneg (inputDistanceSq_nonneg x y) (Nat.cast_nonneg d))]
  congr 1
  apply (sq_eq_sq₀ (by positivity) (Real.sqrt_nonneg _)).mp
  rw [Real.sq_sqrt (pow_nonneg hK _), ← pow_mul, Nat.mul_comm, pow_mul, Real.sq_sqrt hK]

end
end NeuralGeneralization.Agnostic
