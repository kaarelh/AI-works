import NeuralGeneralization.AgnosticGaussianLayerResidual
import NeuralGeneralization.GaussianMatrixGeometry

/-! Removing columns in orthonormal coordinates contracts the matrix
operator norm that governs the propagation of factor errors. -/

namespace NeuralGeneralization.Agnostic
open InnerProductSpace
open scoped BigOperators RealInnerProductSpace

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3000000

variable {I J : Type*} [Fintype I] [Fintype J] [DecidableEq J]

theorem gaussian_retained_matrix_gram
    (b : OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (p : Finset J)
    (g : I × J → ℝ) (u : {j // j ∈ p} → ℝ) (τ : ℝ) :
    squareEnergy (fun i : I => ∑ j : {j // j ∈ p},
        τ*⟪b j.val,WithLp.toLp 2 (fun k => g (i,k))⟫ * u j) ≤
      τ^2*‖coordinateMatrixOperator g‖^2*squareEnergy u := by
  let z (j : J) := if h : j ∈ p then u ⟨j,h⟩ else 0
  let v : EuclideanSpace ℝ J := WithLp.toLp 2 z
  let w := b.repr.symm v
  let A := coordinateMatrixOperator g
  have hRep : b.repr w = v := b.repr.apply_symm_apply v
  have hP (j : {j // j ∈ p}) : z j.val = u j := dif_pos j.prop
  have hC (j : {j // j ∉ p}) : z j.val = 0 := dif_neg j.prop
  have hNorm : ‖w‖^2 = squareEnergy u := by
    rw [b.repr.symm.norm_map,EuclideanSpace.real_norm_sq_eq]
    change (∑ j, (z j)^2) = ∑ j, (u j)^2
    rw [← Fintype.sum_subtype_add_sum_subtype (fun j => j ∈ p) (fun j => (z j)^2)]
    simp only [hP,hC,zero_pow (by norm_num : 2 ≠ 0),Finset.sum_const_zero,add_zero]
    apply gaussian_sum_fintype_eq
  have hRow (i : I) : (A w) i = ∑ j : {j // j ∈ p},
      ⟪b j.val,WithLp.toLp 2 (fun k => g (i,k))⟫*u j := by
    let r : EuclideanSpace ℝ J := WithLp.toLp 2 (fun k => g (i,k))
    have hInner (x y : EuclideanSpace ℝ J) : ⟪x,y⟫ = ∑ j, y j*x j := by
      simp only [PiLp.inner_apply,RCLike.inner_apply,conj_trivial]
    have h : (A w) i = ⟪w,r⟫ := by
      rw [hInner]
      rfl
    rw [h,← b.repr.inner_map_map w r,hRep,hInner]
    change (∑ j, (b.repr r j)*z j) = _
    rw [← Fintype.sum_subtype_add_sum_subtype (fun j => j ∈ p) (fun j => b.repr r j*z j)]
    simp only [hC,hP,mul_zero,Finset.sum_const_zero,add_zero,b.repr_apply_apply]
    apply gaussian_sum_fintype_eq
  have hSum (i : I) : (∑ j : {j // j ∈ p},
      τ*⟪b j.val,WithLp.toLp 2 (fun k => g (i,k))⟫ * u j) = τ*(A w) i := by
    rw [hRow,Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro j _
    exact mul_assoc _ _ _
  have hL := pow_le_pow_left₀ (norm_nonneg _) (A.le_opNorm w) 2
  rw [mul_pow,hNorm] at hL
  change (∑ i : I, (∑ j : {j // j ∈ p},
    τ*⟪b j.val,WithLp.toLp 2 (fun k => g (i,k))⟫ * u j)^2) ≤ τ^2*‖A‖^2*squareEnergy u
  simp_rw [hSum,mul_pow,← Finset.mul_sum,← EuclideanSpace.real_norm_sq_eq (A w)]
  exact (mul_le_mul_of_nonneg_left hL (sq_nonneg τ)).trans_eq (by ring)

theorem gaussian_retained_matrix_average_gram (hI : 0 < Fintype.card I)
    (b : OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (p : Finset J)
    (g : I × J → ℝ) (u : {j // j ∈ p} → ℝ) (τ K : ℝ)
    (hK : τ^2*‖coordinateMatrixOperator g‖^2 ≤ (Fintype.card I:ℝ)*K) :
    squareEnergy (fun i : I => ∑ j : {j // j ∈ p},
        τ*⟪b j.val,WithLp.toLp 2 (fun k => g (i,k))⟫ * u j)/(Fintype.card I:ℝ) ≤
      K*squareEnergy u := by
  have hPos : (0:ℝ) < Fintype.card I := by exact_mod_cast hI
  apply (div_le_iff₀ hPos).mpr
  exact (gaussian_retained_matrix_gram b p g u τ).trans
    ((mul_le_mul_of_nonneg_right hK (squareEnergy_nonneg u)).trans_eq (by ring))

end
end NeuralGeneralization.Agnostic
