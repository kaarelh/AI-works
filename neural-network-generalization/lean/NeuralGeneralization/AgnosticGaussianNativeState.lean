import NeuralGeneralization.AgnosticGaussianNativeGood
import NeuralGeneralization.AgnosticGaussianProgramL2

/-! Deleting the residual from a native layer gives exactly the smoothed
factor and variance formulas used in the sampled programs. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ConcreteModel BatchTwoContinuous
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5400000

variable {d N r : ℕ}

theorem gaussian_native_prefix_continuous_input (w : Weights d N r) (l : ℕ) (i : Fin N) :
    Continuous (fun x : RealInput d => gaussianNativeHiddenPrefix Real.tanh w x l i) := by
  let f (p : Weights d N r × RealInput d) := gaussianNativeHiddenPrefix Real.tanh p.1 p.2 l i
  let T (x : RealInput d) : Weights d N r × RealInput d := (w,x)
  have hF : Continuous f := gaussian_native_hidden_prefix_continuous tanh_lipschitzWith.continuous l i
  have hT : Continuous T := continuous_const.prodMk continuous_id
  change Continuous (f ∘ T)
  exact hF.comp hT

theorem gaussian_native_factor_continuous (w : Weights d N r) (l : ℕ)
    (L : GaussianNativeLayerData N) (j : L.columns) : Continuous (fun x => L.factor w l x j) := by
  apply Continuous.div_const
  exact continuous_finsetSum _ (fun i _ => (gaussian_native_prefix_continuous_input w l i).const_mul _)

theorem gaussian_native_variance_continuous (w : Weights d N r) (l : ℕ)
    (L : GaussianNativeLayerData N) : Continuous (L.variance w l) := by
  apply Continuous.sub
  · exact (continuous_finsetSum _ (fun i _ => (gaussian_native_prefix_continuous_input w l i).pow 2)).div_const _
  · exact continuous_finsetSum _ (fun j _ => (gaussian_native_factor_continuous w l L j).pow 2)

theorem gaussian_native_state_ranges (hN : 0 < N) (w : Weights d N r) (l : ℕ)
    (L : GaussianNativeLayerData N) (x : RealInput d) :
    squareEnergy (L.factor w l x) ≤ 1 ∧ L.variance w l x ∈ Set.Icc (0:ℝ) 1 := by
  have hI : 0 < Fintype.card (Fin N) := by simpa only [Fintype.card_fin] using hN
  let f := gaussianNativeHiddenPrefix Real.tanh w x l
  have hf (i : Fin N) : (f i)^2 ≤ 1 := (sq_le_one_iff_abs_le_one _).2
    (gaussian_native_hidden_prefix_bound Real.tanh (fun x => (Real.abs_tanh_lt_one x).le) w x l i)
  have hC : (0:ℝ) < Fintype.card (Fin N) := Nat.cast_pos.mpr hI
  have hS : (∑ i, (f i)^2)/(Fintype.card (Fin N):ℝ) ≤ 1 :=
    (div_le_one hC).2 ((Finset.sum_le_sum (fun i _ => hf i)).trans_eq (by simp))
  exact ⟨(gaussian_program_factor_energy hI L.rows (gaussian_native_layer_rows_orthonormal L) f).trans hS,
    gaussian_program_variance_range hI L.rows (gaussian_native_layer_rows_orthonormal L) f
      (fun i => (f i)^2) (fun _ => le_rfl) hf⟩

theorem gaussian_native_state_deletion (hN : 0 < N)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (w : Weights d N r) (s : Fin r)
    (L L' : GaussianNativeLayerData N) {τ K η : ℝ}
    (h : gaussianNativeLayerClaims ξ w s τ K η L) :
    let ψ (x : RealInput d) := gaussianProgramSmoothedBank Real.tanh (L.latent τ)
      (L.factor w s.val x) τ (L.variance w s.val x)
    let χ (x : RealInput d) := gaussianProgramSmoothedBank (fun z => (Real.tanh z)^2) (L.latent τ)
      (L.factor w s.val x) τ (L.variance w s.val x)
    let U := 20*(τ/Real.sqrt N+Real.sqrt (η*(K+1)))
    let V := 20*(τ/Real.sqrt N+Real.sqrt (η*K))
    (∫ x, squareEnergy (fun j => L'.factor w (s.val+1) x j-gaussianProgramFactor L'.rows (ψ x) j) ∂ξ)
      ≤ (L'.columns.card:ℝ)*U^2 ∧
    (∫ x, (L'.variance w (s.val+1) x-gaussianProgramVariance L'.rows (ψ x) (χ x))^2 ∂ξ)
      ≤ 2*V^2+8*(L'.columns.card:ℝ)*U^2 := by
  intro ψ χ U V
  let A := gaussianNativeNormalizedPrefix w s.val
  let F := gaussianFeatureResidualCoordinates τ L.basis L.columns A
  let M := gaussianFeatureLatentShift τ L.basis L.columns A L.retained
  have hN' : 0 < Fintype.card (Fin N) := by simpa only [Fintype.card_fin] using hN
  have hA (j : Fin N) : Measurable (fun x => A x j) :=
    ((gaussian_native_prefix_continuous_input w s.val j).div_const _).measurable
  have hF (j : {i : Fin N // i ∉ L.columns}) : Measurable (fun x => F x j) :=
    (gaussian_feature_coordinates_measurable L.basis A hA j.val).const_mul _
  have hM (i : Fin N) : Measurable (M i) := by
    unfold M gaussianFeatureLatentShift
    apply Measurable.const_mul
    exact Finset.measurable_sum _ (fun j _ =>
      (gaussian_feature_coordinates_measurable L.basis A hA j.val).const_mul _)
  have hId (x : RealInput d) :
      (∀ i, M i x = rowLinear (L.latent τ i) (L.factor w s.val x)) ∧
      squareEnergy (F x) = τ^2*L.variance w s.val x :=
    gaussian_native_projected_state hN w s.val L.basis L.columns x L.retained τ
  have hSmooth (f : ℝ → ℝ) (x : RealInput d) (i : Fin N) :
      gaussianSmoothedFeature f (M i x) (squareEnergy (F x)).toNNReal =
        gaussianProgramSmoothedBank f (L.latent τ) (L.factor w s.val x) τ (L.variance w s.val x) i := by
    rw [(hId x).1,(hId x).2]
    rfl
  have hH (x : RealInput d) (i : Fin N) :
      gaussianShiftedFeature Real.tanh F (M i) (fun j => L.residual (i,j)) x =
        gaussianNativeHiddenPrefix Real.tanh w x (s.val+1) i :=
    (h.2.2.1 i x).symm
  have hErr := gaussian_program_residual_transfer ξ hN' L'.rows (gaussian_native_layer_rows_orthonormal L')
    Real.tanh tanh_lipschitzWith.continuous.measurable (fun x => (Real.abs_tanh_lt_one x).le)
    F hF M hM L.residual (U := U) (V := V) h.2.2.2.1 h.2.2.2.2
  simp only [hH,hSmooth,Fintype.card_coe] at hErr
  exact hErr

end
end NeuralGeneralization.Agnostic
