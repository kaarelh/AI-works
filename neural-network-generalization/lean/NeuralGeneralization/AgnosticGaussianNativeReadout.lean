import NeuralGeneralization.AgnosticGaussianNativeState

/-! The actual terminal weights have the correct averaging normalization
for Gaussian residual deletion, uniformly on the prior norm event. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ConcreteModel BatchTwoContinuous RobustCompressionSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5100000

def gaussianNativeReadoutScale {d N r : ℕ} (w : Weights d N r) (i : Fin N) : ℝ :=
  (N:ℝ)*w (.inr (.inr i))

theorem gaussian_native_readout_energy {d N r : ℕ} (hN : 0 < N)
    (w : Weights d N r) {K : ℝ} (hK : allScaleOperatorNormSq w ≤ K) :
    squareEnergy (gaussianNativeReadoutScale w)/(N:ℝ) ≤ K := by
  have hR : (0:ℝ) < N := Nat.cast_pos.mpr hN
  have h := (allScaleLayerNormSq_le w (.inr false)).trans hK
  change (N:ℝ)*(∑ i : Fin N, (w (.inr (.inr i)))^2) ≤ K at h
  apply le_trans _ h
  apply le_of_eq
  unfold squareEnergy gaussianNativeReadoutScale
  simp only [mul_pow,← Finset.mul_sum]
  field_simp [hR.ne']

theorem gaussian_native_readout_identity {d N r : ℕ} (hN : 0 < N)
    (w : Weights d N r) (x : RealInput d) :
    BatchTwoContinuous.output Real.tanh w x =
      populationMean (fun i => gaussianNativeReadoutScale w i*gaussianNativeHiddenPrefix Real.tanh w x r i) := by
  unfold BatchTwoContinuous.output populationMean gaussianNativeReadoutScale
  have hn : (0:ℝ) < N := Nat.cast_pos.mpr hN
  simp_rw [gaussian_native_hidden_prefix_final,mul_assoc,← Finset.mul_sum]
  exact (mul_div_cancel_left₀ _ hn.ne').symm

theorem gaussian_native_readout_bound {d N r : ℕ} (hN : 0 < N)
    (w : Weights d N r) {K : ℝ} (hK : allScaleOperatorNormSq w ≤ K) (x : RealInput d) :
    |BatchTwoContinuous.output Real.tanh w x| ≤ Real.sqrt K := by
  let c := gaussianNativeReadoutScale w
  let h := gaussianNativeHiddenPrefix Real.tanh w x r
  have hn : (0:ℝ) < N := Nat.cast_pos.mpr hN
  have hC := (div_le_iff₀ hn).mp (gaussian_native_readout_energy hN w hK)
  have hK₀ : 0 ≤ K := le_trans (by norm_num) ((allScaleOperatorNormSq_lower w).trans hK)
  have hH : squareEnergy h ≤ (N:ℝ) := by
    unfold squareEnergy
    exact (Finset.sum_le_sum (fun i _ => (sq_le_one_iff_abs_le_one _).2
      (gaussian_native_hidden_prefix_bound Real.tanh (fun x => (Real.abs_tanh_lt_one x).le) w x r i))).trans_eq
      (by simp)
  have hCS := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ c h
  change (∑ i,c i*h i)^2 ≤ squareEnergy c*squareEnergy h at hCS
  rw [gaussian_native_readout_identity hN]
  apply (sq_le_sq₀ (abs_nonneg _) (Real.sqrt_nonneg _)).mp
  rw [sq_abs,Real.sq_sqrt hK₀,populationMean,div_pow]
  apply (div_le_iff₀ (sq_pos_of_pos hn)).mpr
  exact hCS.trans ((mul_le_mul hC hH (squareEnergy_nonneg _) (mul_nonneg hK₀ hn.le)).trans_eq (by ring))

theorem gaussian_native_readout_deletion {d N r : ℕ} (hN : 0 < N)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (w : Weights d N r)
    (s : Fin r) (hs : s.val+1 = r) (L : GaussianNativeLayerData N) {τ η K : ℝ}
    (hK : allScaleOperatorNormSq w ≤ K) (h : gaussianNativeLayerClaims ξ w s τ K η L) :
    let c := gaussianNativeReadoutScale w
    let ψ (x : RealInput d) := gaussianProgramSmoothedBank Real.tanh (L.latent τ)
      (L.factor w s.val x) τ (L.variance w s.val x)
    let S := 20*(τ/Real.sqrt N+Real.sqrt (η*(K+1)))
    (∫ x, (BatchTwoContinuous.output Real.tanh w x-populationMean (fun i => c i*ψ x i))^2 ∂ξ) ≤ K*S^2 := by
  intro c ψ S
  let A := gaussianNativeNormalizedPrefix w s.val
  let F := gaussianFeatureResidualCoordinates τ L.basis L.columns A
  let m := gaussianFeatureLatentShift τ L.basis L.columns A L.retained
  let k := Real.sqrt K
  let n := Real.sqrt N
  let c₀ (i : Fin N) := c i/(k*n)
  have hn₀ : (0:ℝ) < N := Nat.cast_pos.mpr hN
  have hn : 0 < n := Real.sqrt_pos.2 hn₀
  have hK₀ : 0 < K := (by norm_num : (0:ℝ) < 128).trans_le ((allScaleOperatorNormSq_lower w).trans hK)
  have hk : 0 < k := Real.sqrt_pos.2 hK₀
  have hN₂ : n^2 = (N:ℝ) := Real.sq_sqrt hn₀.le
  have hK₂ : k^2 = K := Real.sq_sqrt hK₀.le
  have hC₀ : squareEnergy c₀ ≤ 1 := by
    unfold squareEnergy c₀
    simp only [div_pow,← Finset.sum_div,mul_pow,hN₂,hK₂]
    exact (div_le_one (mul_pos hK₀ hn₀)).2
      ((div_le_iff₀ hn₀).mp (gaussian_native_readout_energy hN w hK))
  have hU := pow_le_pow_left₀ (Real.sqrt_nonneg _) (h.2.2.2.1 c₀ hC₀) 2
  change Real.sqrt (∫ x,(gaussianResidualSum Real.tanh F m L.residual c₀ x)^2 ∂ξ)^2 ≤ S^2 at hU
  rw [Real.sq_sqrt (integral_nonneg (fun _ => sq_nonneg _))] at hU
  have hR (x : RealInput d) (i : Fin N) :
      gaussianResidualFeature Real.tanh F (m i) (fun j => L.residual (i,j)) x =
        gaussianNativeHiddenPrefix Real.tanh w x r i-ψ x i := by
    unfold gaussianResidualFeature
    rw [← h.2.2.1 i x,hs,gaussian_shifted_feature_mean Real.tanh tanh_lipschitzWith.continuous.measurable]
    have hId := gaussian_native_projected_state hN w s.val L.basis L.columns x L.retained τ
    change (∀ i, m i x = _) ∧ squareEnergy (F x) = _ at hId
    rw [hId.1,hId.2]
    rfl
  have hEq (x : RealInput d) :
      BatchTwoContinuous.output Real.tanh w x-populationMean (fun i => c i*ψ x i) =
        k*gaussianResidualSum Real.tanh F m L.residual c₀ x := by
    rw [gaussian_native_readout_identity hN]
    unfold gaussianResidualSum populationMean
    simp_rw [hR,Fintype.card_fin,c₀]
    let g (i : Fin N) := c i*(gaussianNativeHiddenPrefix Real.tanh w x r i-ψ x i)
    have hS : (∑ i, c i*gaussianNativeHiddenPrefix Real.tanh w x r i)/N-
      (∑ i, c i*ψ x i)/N = (∑ i, g i)/N := by
      unfold g
      simp only [mul_sub,Finset.sum_sub_distrib,sub_div]
    have hg (i : Fin N) : c i/(k*n)*(gaussianNativeHiddenPrefix Real.tanh w x r i-ψ x i) =
        g i/(k*n) := by unfold g; ring
    simp_rw [hg]
    change (∑ i,c i*gaussianNativeHiddenPrefix Real.tanh w x r i)/N-
      (∑ i,c i*ψ x i)/N = k*((∑ i, g i/(k*n))/n)
    rw [hS,← Finset.sum_div,← hN₂]
    field_simp [hk.ne',hn.ne']
  simp_rw [hEq,mul_pow,integral_const_mul]
  exact (mul_le_mul_of_nonneg_left hU (sq_nonneg k)).trans_eq (by rw [hK₂])

end
end NeuralGeneralization.Agnostic
