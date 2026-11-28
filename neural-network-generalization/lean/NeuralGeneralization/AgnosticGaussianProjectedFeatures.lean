import NeuralGeneralization.AgnosticGaussianFeatureOperator
import NeuralGeneralization.AgnosticGaussianResidualCoordinates
import NeuralGeneralization.AgnosticGaussianConditionalResidual

/-! Actual orthogonal factors of a hidden feature bank and the covariance
bound for the omitted coordinates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InnerProductSpace
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators ENNReal RealInnerProductSpace

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3200000

variable {I X : Type*} [Fintype I]

def gaussianFeatureCoordinates (b : OrthonormalBasis I ℝ (EuclideanSpace ℝ I))
    (A : X → I → ℝ) (x : X) (j : I) : ℝ :=
  (b.repr (WithLp.toLp 2 (A x))) j

theorem gaussian_feature_coordinates_measurable [MeasurableSpace X]
    (b : OrthonormalBasis I ℝ (EuclideanSpace ℝ I)) (A : X → I → ℝ)
    (hA : ∀ j, Measurable (fun x => A x j)) (j : I) :
    Measurable (fun x => gaussianFeatureCoordinates b A x j) := by
  unfold gaussianFeatureCoordinates
  exact ((measurable_pi_apply j).comp (WithLp.measurable_ofLp 2 (I → ℝ))).comp
    (b.repr.continuous.measurable.comp ((WithLp.measurable_toLp 2 (I → ℝ)).comp
       (measurable_pi_lambda _ hA)))

theorem gaussian_feature_coordinates_energy
    (b : OrthonormalBasis I ℝ (EuclideanSpace ℝ I)) (A : X → I → ℝ) (x : X) :
    squareEnergy (gaussianFeatureCoordinates b A x) = squareEnergy (A x) := by
  let v : EuclideanSpace ℝ I := WithLp.toLp 2 (A x)
  change (∑ j, (b.repr v j)^2) = ∑ j, (v j)^2
  rw [← EuclideanSpace.real_norm_sq_eq (b.repr v),← EuclideanSpace.real_norm_sq_eq v,b.repr.norm_map]

theorem gaussian_feature_complement_covariance [MeasurableSpace X] [DecidableEq I]
    (ξ : Measure X) (b : OrthonormalBasis I ℝ (EuclideanSpace ℝ I)) (p : Finset I)
    (A : X → I → ℝ) (hA : ∀ i, MemLp (fun x => A x i) 2 ξ)
    {a : ℝ}
    (hRes : let T := gaussianFeatureOperator ξ A hA; ‖T-energyCapture T (p.image b)‖ ≤ a)
    (v : {j // j ∉ p} → ℝ) :
    (∫ x, (rowLinear (fun j : {j // j ∉ p} => gaussianFeatureCoordinates b A x j.val) v)^2 ∂ξ) ≤
      a^2*squareEnergy v := by
  let T := gaussianFeatureOperator ξ A hA
  let z (j : I) := if hj : j ∈ p then 0 else v ⟨j,hj⟩
  let u : EuclideanSpace ℝ I := WithLp.toLp 2 z
  let w := b.repr.symm u
  have hZ (j : {j // j ∈ p}) : z j.val = 0 := dif_pos j.prop
  have hz (j : {j // j ∉ p}) : z j.val = v j := dif_neg j.prop
  have hNorm : ‖w‖^2 = squareEnergy v := by
    rw [b.repr.symm.norm_map,EuclideanSpace.real_norm_sq_eq]
    unfold squareEnergy
    change (∑ j, (z j)^2) = ∑ j, (v j)^2
    rw [← Fintype.sum_subtype_add_sum_subtype (fun j => j ∈ p) (fun j => (z j)^2)]
    simp only [hZ,hz,zero_pow (by norm_num : 2 ≠ 0),Finset.sum_const_zero,zero_add]
  have hProj : energyProjection (p.image b) w = 0 := by
    rw [energyProjection_apply]
    apply Finset.sum_eq_zero
    intro j hj
    obtain ⟨k,hk,rfl⟩ := Finset.mem_image.mp hj
    rw [← b.repr_apply_apply,show b.repr w = u from b.repr.apply_symm_apply u]
    change z k • b k = _
    rw [show z k = 0 from dif_pos hk,zero_smul]
  have hNormR := ((T-energyCapture T (p.image b)).le_opNorm w).trans
    (mul_le_mul_of_nonneg_right hRes (norm_nonneg w))
  rw [energyCapture_residual_apply,hProj,sub_zero] at hNormR
  have hSq := pow_le_pow_left₀ (norm_nonneg _) hNormR 2
  rw [mul_pow,hNorm,gaussianFeatureOperator_norm_sq] at hSq
  have hRow (x : X) : rowLinear (fun j : {j // j ∉ p} => gaussianFeatureCoordinates b A x j.val) v =
      ∑ j, w j*A x j := by
    let y : EuclideanSpace ℝ I := WithLp.toLp 2 (A x)
    have h (r s : EuclideanSpace ℝ I) : ⟪r,s⟫ = ∑ j, r j*s j := by
      rw [PiLp.inner_apply]
      apply Finset.sum_congr rfl
      intro j _
      simp only [RCLike.inner_apply,conj_trivial,mul_comm]
    rw [← h w y,← b.repr.inner_map_map w y,h (b.repr w),show b.repr w = u from b.repr.apply_symm_apply u]
    change rowLinear _ v = ∑ j, z j*gaussianFeatureCoordinates b A x j
    rw [← Fintype.sum_subtype_add_sum_subtype (fun j => j ∈ p)
      (fun j => z j*gaussianFeatureCoordinates b A x j)]
    simp only [hZ,hz,zero_mul,Finset.sum_const_zero,zero_add,rowLinear,mul_comm]
  simp_rw [hRow]
  exact hSq

theorem gaussian_feature_complement_energy [DecidableEq I]
    (b : OrthonormalBasis I ℝ (EuclideanSpace ℝ I)) (p : Finset I)
    (A : X → I → ℝ) (x : X) :
    squareEnergy (fun j : {j // j ∉ p} => gaussianFeatureCoordinates b A x j.val) ≤ squareEnergy (A x) := by
  rw [← gaussian_feature_coordinates_energy b A x]
  unfold squareEnergy
  rw [← Fintype.sum_subtype_add_sum_subtype (fun j => j ∈ p) (fun j => (gaussianFeatureCoordinates b A x j)^2)]
  exact le_add_of_nonneg_left (Finset.sum_nonneg fun _ _ => sq_nonneg _)

end
end NeuralGeneralization.Agnostic
