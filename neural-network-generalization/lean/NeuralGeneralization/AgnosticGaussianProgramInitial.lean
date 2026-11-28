import NeuralGeneralization.AgnosticGaussianNativeState
import NeuralGeneralization.AgnosticGaussianProgramSampleLayer

/-! The first program layer samples the native first feature bank
directly, with zero smoothing variance. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ConcreteModel BatchTwoContinuous RobustCompressionSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5000000

theorem gaussian_program_initial_step {d N r F V : ℕ} [NeZero N] (hF : 0 < F) (hV : 0 < V)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (w : Weights d N r)
    (L : GaussianNativeLayerData N) {K C : ℝ} (hK : allScaleOperatorNormSq w ≤ K)
    (hC : 0 < C) (hCost : 2*K+(L.columns.card:ℝ) ≤ C) :
    let E := Real.sqrt (2*(max F V:ℝ)*C)
    ∃ (p : GaussianLayerParameter (d+1) F V → ℝ) (W : Fin F → L.columns → ℝ),
      (∀ j, |p j| ≤ max 1 E) ∧ (∀ i, squareEnergy (W i) ≤ E^2) ∧
      (∫ x, squareEnergy (fun j => L.factor w 0 x j-
        ∑ k, W k j*gaussianProgramLayerFactor p (augmentedInput x) 0 k) ∂ξ)
          ≤ 2*((L.columns.card:ℝ)+1)/(F:ℝ) ∧
      (∫ x, (L.variance w 0 x-gaussianProgramLayerVariance p (augmentedInput x) 0)^2 ∂ξ)
          ≤ 8*((L.columns.card:ℝ)+1)/(V:ℝ) := by
  intro E
  let a (i : Fin N) (j : Fin (d+1)) := w (.inl (i,j))
  let Z (i j : Fin (d+1)) : ℝ := if i = j then 1 else 0
  let u : RealInput d → Fin (d+1) → ℝ := augmentedInput
  let h (x : RealInput d) := gaussianNativeHiddenPrefix Real.tanh w x 0
  let U (x : RealInput d) (j : Fin (d+1)) := ∑ k, Z k j*u x k
  have hZ (i : Fin (d+1)) : squareEnergy (Z i) ≤ (1:ℝ)^2 := by
    simp [squareEnergy,Z]
  have hU (x : RealInput d) : U x = augmentedInput x := by
    funext j
    unfold U Z
    simp [ite_mul,u]
  have hA : populationMean (fun i => squareEnergy (a i)) ≤ K :=
    (allScaleLayerNormSq_le w (.inr true)).trans hK
  have hC' : 2*populationMean (fun i => squareEnergy (a i))+(Fintype.card L.columns:ℝ) ≤ C := by
    rw [Fintype.card_coe]
    linarith only [hA,hCost]
  have hψ (x : RealInput d) :
      gaussianProgramSmoothedBank Real.tanh a (U x) 0 0 = h x := by
    funext i
    unfold gaussianProgramSmoothedBank
    rw [hU]
    simp [gaussian_smoothed_feature_zero,h,gaussian_native_hidden_prefix_zero,
      BatchTwoContinuous.firstHidden,BatchTwoContinuousDepthCritical.rowLinear,a]
  have hχ (x : RealInput d) :
      gaussianProgramSmoothedBank (fun z => (Real.tanh z)^2) a (U x) 0 0 = fun i => (h x i)^2 := by
    funext i
    unfold gaussianProgramSmoothedBank
    rw [hU]
    simp [gaussian_smoothed_feature_zero,h,gaussian_native_hidden_prefix_zero,
      BatchTwoContinuous.firstHidden,BatchTwoContinuousDepthCritical.rowLinear,a]
  obtain ⟨p,W,hp,hW,hS,hV'⟩ := gaussian_program_sample_layer hF hV ξ L.rows
    (gaussian_native_layer_rows_orthonormal L) a Z u (fun _ => 0)
    (fun j => (continuous_augmentedInput j).measurable) measurable_const
    (τ := 0) (B := 1) (by norm_num) hC zero_le_one hZ hC'
  have hp' : ∀ j, |p j| ≤ max 1 E := by
    intro j
    simpa only [mul_one,max_self] using hp j
  refine ⟨p,W,hp',hW,?_,?_⟩
  · let F₀ := L.factor w 0
    let F₁ (x : RealInput d) (j : L.columns) := ∑ k, W k j*gaussianProgramLayerFactor p (u x) 0 k
    change (∫ x, squareEnergy (fun j => F₀ x j-F₁ x j) ∂ξ) ≤ _
    rw [gaussian_program_vector_squared_difference_comm ξ F₀ F₁]
    change (∫ x, squareEnergy (fun j => F₁ x j-
      gaussianProgramFactor L.rows (gaussianProgramSmoothedBank Real.tanh a (U x) 0 0) j) ∂ξ) ≤ _ at hS
    simp only [F₀,GaussianNativeLayerData.factor]
    simpa only [hψ,h,Fintype.card_coe] using hS
  · simp_rw [gaussian_program_sq_sub_comm (L.variance w 0 _) (gaussianProgramLayerVariance p _ _)]
    change (∫ x, (gaussianProgramLayerVariance p (u x) 0-
      gaussianProgramVariance L.rows (gaussianProgramSmoothedBank Real.tanh a (U x) 0 0)
        (gaussianProgramSmoothedBank (fun z => (Real.tanh z)^2) a (U x) 0 0))^2 ∂ξ) ≤ _ at hV'
    simp only [GaussianNativeLayerData.variance]
    simpa only [hψ,hχ,h,Fintype.card_coe,u] using hV'

end
end NeuralGeneralization.Agnostic
