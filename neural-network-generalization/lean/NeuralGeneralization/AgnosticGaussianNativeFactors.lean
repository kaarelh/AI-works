import NeuralGeneralization.AgnosticGaussianNativeResidual
import NeuralGeneralization.AgnosticGaussianProgramState

/-! The Gaussian residual coordinates have the exact variance of the
projected state, and the physical matrix norm controls the latent Gram. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous InnerProductSpace
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators RealInnerProductSpace

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4000000

theorem gaussian_native_projected_state {d N r : ℕ} (hN : 0 < N)
    (w : Weights d N r) (l : ℕ)
    (b : OrthonormalBasis (Fin N) ℝ (EuclideanSpace ℝ (Fin N))) (p : Finset (Fin N))
    (x : RealInput d) (z : Fin N × p → ℝ) (τ : ℝ) :
    let A := gaussianNativeNormalizedPrefix w l
    let h := gaussianNativeHiddenPrefix Real.tanh w x l
    let F := gaussianProgramFactor (fun j : p => b j.val) h
    let v := gaussianProgramVariance (fun j : p => b j.val) h (fun i => (h i)^2)
    let a (i : Fin N) (j : p) := τ*z (i,j)
    (∀ i, gaussianFeatureLatentShift τ b p A z i x = rowLinear (a i) F) ∧
    squareEnergy (gaussianFeatureResidualCoordinates τ b p A x) = τ^2*v := by
  intro A h F v a
  have hI : 0 < Fintype.card (Fin N) := by simpa only [Fintype.card_fin] using hN
  have hAx : A x = fun i => h i/Real.sqrt N := rfl
  have hF (j : p) : F j = gaussianFeatureCoordinates b A x j.val := by
    have he := gaussian_program_factor_eq_coordinates hI b p h j
    unfold F gaussianFeatureCoordinates
    rw [hAx]
    simpa only [gaussianFeatureCoordinates,Fintype.card_fin] using he
  constructor
  · intro i
    unfold gaussianFeatureLatentShift rowLinear a
    rw [Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro j _
    rw [hF,mul_assoc]
  · have hV := gaussian_program_variance_eq_complement hI b p h
    change v = _ at hV
    have hv : v = squareEnergy (fun j : {i : Fin N // i ∉ p} =>
        gaussianFeatureCoordinates b A x j.val) := by
      simp only [gaussianFeatureCoordinates,hAx]
      simpa only [gaussianFeatureCoordinates,Fintype.card_fin] using hV
    rw [hv]
    unfold squareEnergy gaussianFeatureResidualCoordinates
    simp only [mul_pow,← Finset.mul_sum]

theorem gaussian_native_latent_gram {d N r : ℕ} (hN : 0 < N)
    (w : Weights d N r) (s : Fin r)
    (b : OrthonormalBasis (Fin N) ℝ (EuclideanSpace ℝ (Fin N))) (p : Finset (Fin N))
    {τ K : ℝ} (hτ : 0 < τ) (hK : allScaleOperatorNormSq w ≤ K)
    (z : Fin N × p → ℝ)
    (hz : ∀ i (j : p), z (i,j) = ⟪b j.val, WithLp.toLp 2
      (fun j => (gaussianNativeLayerSplit s (τ/Real.sqrt N) w).2 (i,j))⟫)
    (u : p → ℝ) :
    squareEnergy (fun i : Fin N => rowLinear (fun j : p => τ*z (i,j)) u)/(N:ℝ) ≤
      K*squareEnergy u := by
  let A (ij : Fin N × Fin N) := w (gaussianNativeLayerIndex s ij)
  let σ := τ/Real.sqrt N
  have hs : 0 < Real.sqrt N := Real.sqrt_pos.2 (Nat.cast_pos.mpr hN)
  have hScale : τ*σ⁻¹ = Real.sqrt N := by
    change τ*(τ/Real.sqrt N)⁻¹ = Real.sqrt N
    field_simp [hτ.ne',hs.ne']
  have hC (i : Fin N) (j : p) :
      τ*z (i,j) = Real.sqrt N*⟪b j.val, WithLp.toLp 2 (fun k => A (i,k))⟫ := by
    rw [hz]
    let B : EuclideanSpace ℝ (Fin N) := WithLp.toLp 2 (fun k => A (i,k))
    have hh : (WithLp.toLp 2 (fun k => (gaussianNativeLayerSplit s σ w).2 (i,k)) :
        EuclideanSpace ℝ (Fin N)) = σ⁻¹ • B := rfl
    change τ*⟪b j.val,WithLp.toLp 2 (fun k => (gaussianNativeLayerSplit s σ w).2 (i,k))⟫ = _
    rw [hh,inner_smul_right,← mul_assoc,hScale]
  have hI : 0 < Fintype.card (Fin N) := by simpa only [Fintype.card_fin] using hN
  have hOp : ‖coordinateMatrixOperator A‖^2 ≤ K := (allScaleLayerNormSq_le w (.inl s)).trans hK
  have hCap : (Real.sqrt N)^2*‖coordinateMatrixOperator A‖^2 ≤ (Fintype.card (Fin N):ℝ)*K := by
    rw [Real.sq_sqrt (Nat.cast_nonneg _),Fintype.card_fin]
    exact mul_le_mul_of_nonneg_left hOp (Nat.cast_nonneg _)
  have h := gaussian_retained_matrix_average_gram hI b p A u (Real.sqrt N) K hCap
  simp_rw [rowLinear,hC]
  simpa only [Fintype.card_fin] using h

end
end NeuralGeneralization.Agnostic
