import NeuralGeneralization.AgnosticGaussianNativeFactors
import NeuralGeneralization.AgnosticGaussianProgramRecurrence

/-! The physical prior event on which all retained layer coordinates and
the corresponding residual bounds are available together. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6000000

structure GaussianNativeLayerData (N : ℕ) where
  basis : OrthonormalBasis (Fin N) ℝ (EuclideanSpace ℝ (Fin N))
  columns : Finset (Fin N)
  retained : Fin N × columns → ℝ
  residual : Fin N × {i : Fin N // i ∉ columns} → ℝ

def GaussianNativeLayerData.rows {N : ℕ} (L : GaussianNativeLayerData N) :
    L.columns → EuclideanSpace ℝ (Fin N) := fun j => L.basis j.val

theorem gaussian_native_layer_rows_orthonormal {N : ℕ} (L : GaussianNativeLayerData N) :
    Orthonormal ℝ L.rows :=
  L.basis.orthonormal.comp (fun j : L.columns => j.val) Subtype.val_injective

def GaussianNativeLayerData.factor {d N r : ℕ} (L : GaussianNativeLayerData N)
    (w : Weights d N r) (s : ℕ) (x : RealInput d) : L.columns → ℝ :=
  gaussianProgramFactor L.rows (gaussianNativeHiddenPrefix Real.tanh w x s)

def GaussianNativeLayerData.variance {d N r : ℕ} (L : GaussianNativeLayerData N)
    (w : Weights d N r) (s : ℕ) (x : RealInput d) : ℝ :=
  gaussianProgramVariance L.rows (gaussianNativeHiddenPrefix Real.tanh w x s)
    (fun i => (gaussianNativeHiddenPrefix Real.tanh w x s i)^2)

def GaussianNativeLayerData.latent {N : ℕ} (L : GaussianNativeLayerData N) (τ : ℝ)
    (i : Fin N) (j : L.columns) : ℝ :=
  τ*L.retained (i,j)

def gaussianNativeLayerClaims {d N r : ℕ} (ξ : Measure (RealInput d))
    (w : Weights d N r) (s : Fin r) (τ K η : ℝ) (L : GaussianNativeLayerData N) : Prop :=
  ((L.columns.card:ℝ) ≤ 4/η) ∧
  (∀ c : L.columns → ℝ,
    squareEnergy (fun i : Fin N => rowLinear (L.latent τ i) c)/(N:ℝ) ≤ K*squareEnergy c) ∧
  let A := gaussianNativeNormalizedPrefix w s.val
  let F := gaussianFeatureResidualCoordinates τ L.basis L.columns A
  let M := gaussianFeatureLatentShift τ L.basis L.columns A L.retained
  (∀ i x, gaussianNativeHiddenPrefix Real.tanh w x (s.val+1) i =
    gaussianShiftedFeature Real.tanh F (M i) (fun j => L.residual (i,j)) x) ∧
  (∀ c : Fin N → ℝ, squareEnergy c ≤ 1 →
    gaussianResidualNorm ξ Real.tanh F M L.residual c ≤
      20*(τ/Real.sqrt N+Real.sqrt (η*(K+1)))) ∧
  Real.sqrt (∫ x,(gaussianResidualDiagonal Real.tanh F M L.residual x)^2 ∂ξ) ≤
    20*(τ/Real.sqrt N+Real.sqrt (η*K))

theorem gaussian_native_good_event {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ]
    {τ K : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hK : 128 ≤ K)
    (η : Fin r → ℝ) (hη : ∀ s, 0 < η s) :
    let σ := τ/Real.sqrt N
    ∃ B : Set (Weights d N r), MeasurableSet B ∧
      (smallPrior d N r σ).real B ≤ (3*(r:ℝ)+2)*Real.exp (-(N:ℝ)*K/(16*τ^2)) ∧
      ∀ w ∉ B, allScaleOperatorNormSq w ≤ K ∧
        ∃ L : Fin r → GaussianNativeLayerData N,
          ∀ s, gaussianNativeLayerClaims ξ w s τ K (η s) (L s) := by
  intro σ
  let μ := smallPrior d N r σ
  let E : Set (Weights d N r) := {w | K < allScaleOperatorNormSq w}
  have hE : MeasurableSet E := measurableSet_lt measurable_const continuous_allScaleOperatorNormSq.measurable
  have hN₀ : (0:ℝ) < N := Nat.cast_pos.mpr hN
  have hs : 0 < Real.sqrt N := Real.sqrt_pos.2 hN₀
  have hσ : 0 < σ := div_pos hτ hs
  have hS : (N:ℝ)*σ^2 = τ^2 := by
    unfold σ
    rw [div_pow,Real.sq_sqrt hN₀.le]
    field_simp [hN₀.ne']
  have hK₁ : 1 ≤ K := by linarith only [hK]
  have hT : μ.real E ≤ ((r:ℝ)+2)*Real.exp (-(N:ℝ)*K/(16*τ^2)) := by
    have hτ₂ : τ^2 ≤ 1 := (pow_le_pow_left₀ hτ.le hτ₁ 2).trans_eq (by norm_num)
    have h := all_scale_operator_norm_tail (r := r) hd hN hσ (hS.trans_le hτ₂) hK
    have he : -(σ^2)⁻¹*K/16 = -(N:ℝ)*K/(16*τ^2) := by
      unfold σ
      rw [div_pow,Real.sq_sqrt hN₀.le]
      field_simp [hN₀.ne',hτ.ne']
    simpa only [he] using h
  have hOne (s : Fin r) :
      ∃ B : Set (Weights d N r), MeasurableSet B ∧
        μ.real B ≤ 2*Real.exp (-(N:ℝ)*K/τ^2) ∧
        ∀ w ∉ B, allScaleOperatorNormSq w ≤ K →
          ∃ L : GaussianNativeLayerData N, gaussianNativeLayerClaims ξ w s τ K (η s) L := by
    obtain ⟨m,b,p,f,hCard,_,e,hCoord,B,hB,hPr,hGood⟩ :=
      gaussian_native_hidden_residual hN s ξ hτ hτ₁ (hη s) hK₁
    refine ⟨B,hB,hPr,?_⟩
    intro w hw hKw
    let g := (gaussianNativeLayerSplit s σ w).2
    let z := e (f w) g
    let L : GaussianNativeLayerData N := ⟨b (f w),p (f w),z.1,z.2⟩
    refine ⟨L,hCard (f w),?_,(hGood w).1,(hGood w).2 hw⟩
    exact gaussian_native_latent_gram hN w s (b (f w)) (p (f w)) hτ hKw z.1
      (fun i j => hCoord (f w) g i j)
  choose B hB hPr hGood using hOne
  let U : Set (Weights d N r) := ⋃ s, B s
  have hU : MeasurableSet U := MeasurableSet.iUnion hB
  refine ⟨E ∪ U,hE.union hU,?_,?_⟩
  · apply (measureReal_union_le E U).trans
    have hRate : Real.exp (-(N:ℝ)*K/τ^2) ≤ Real.exp (-(N:ℝ)*K/(16*τ^2)) := by
      apply Real.exp_le_exp.mpr
      rw [show -(N:ℝ)*K/(16*τ^2) = (-(N:ℝ)*K/τ^2)/16 by field_simp]
      have h : -(N:ℝ)*K/τ^2 ≤ 0 := by
        apply div_nonpos_of_nonpos_of_nonneg _ (sq_nonneg τ)
        exact mul_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr hN₀.le) (zero_le_one.trans hK₁)
      linarith only [h]
    have hR := CompressionSampling.finite_failure_union_le μ B hPr
    simp only [Fintype.card_fin] at hR
    exact (add_le_add hT (hR.trans (mul_le_mul_of_nonneg_left
      (mul_le_mul_of_nonneg_left hRate zero_le_two) (Nat.cast_nonneg _)))).trans_eq (by ring)
  · intro w hw
    have hNw : w ∉ E := fun h => hw (Or.inl h)
    have hMid : allScaleOperatorNormSq w ≤ K := le_of_not_gt hNw
    have hL (s : Fin r) : ∃ L, gaussianNativeLayerClaims ξ w s τ K (η s) L :=
      hGood s w (fun hb => hw (Or.inr (mem_iUnion.2 ⟨s,hb⟩))) hMid
    choose L hL using hL
    exact ⟨hMid,L,hL⟩

end
end NeuralGeneralization.Agnostic
