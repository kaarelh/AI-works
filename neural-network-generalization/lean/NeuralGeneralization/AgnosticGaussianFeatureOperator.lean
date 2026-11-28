import NeuralGeneralization.AgnosticGaussianFeatureProjection
import NeuralGeneralization.AgnosticGaussianEnergy
import Mathlib.MeasureTheory.Function.L2Space

/-! The finite hidden feature bank as an operator into population L². -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory InnerProductSpace
open scoped BigOperators ENNReal RealInnerProductSpace

noncomputable section
set_option maxHeartbeats 2800000
set_option backward.isDefEq.respectTransparency false

variable {I X : Type*} [Fintype I] [MeasurableSpace X]

def gaussianFeatureOperator (ξ : Measure X) (A : X → I → ℝ)
    (hA : ∀ i, MemLp (fun x => A x i) 2 ξ) :
    EuclideanSpace ℝ I →L[ℝ] Lp ℝ 2 ξ :=
  ∑ i, rankOne ℝ ((hA i).toLp (fun x => A x i)) (EuclideanSpace.basisFun I ℝ i)

theorem gaussianFeatureOperator_ae_apply (ξ : Measure X) (A : X → I → ℝ)
    (hA : ∀ i, MemLp (fun x => A x i) 2 ξ) (u : EuclideanSpace ℝ I) :
    (gaussianFeatureOperator ξ A hA u : X → ℝ) =ᵐ[ξ] fun x => ∑ i, u i*A x i := by
  let f (i : I) : Lp ℝ 2 ξ := (hA i).toLp (fun x => A x i)
  have he : gaussianFeatureOperator ξ A hA u = ∑ i, u i • f i := by
    unfold gaussianFeatureOperator
    simp only [sum_apply,rankOne_apply,EuclideanSpace.basisFun_inner]
    rfl
  rw [he]
  apply (Lp.coeFn_finsetSum Finset.univ (fun i => u i • f i)).trans
  have hPt (i : I) : (fun x => (u i • f i) x) =ᵐ[ξ] fun x => u i*A x i :=
    (Lp.coeFn_smul _ _).trans ((hA i).coeFn_toLp.fun_comp (u i * ·))
  filter_upwards [(ae_all_iff).2 hPt] with x hx
  rw [Finset.sum_apply]
  exact Finset.sum_congr rfl (fun i _ => hx i)

theorem gaussianFeatureOperator_norm_sq (ξ : Measure X) (A : X → I → ℝ)
    (hA : ∀ i, MemLp (fun x => A x i) 2 ξ) (u : EuclideanSpace ℝ I) :
    ‖gaussianFeatureOperator ξ A hA u‖^2 = ∫ x, (∑ i, u i*A x i)^2 ∂ξ := by
  let z := gaussianFeatureOperator ξ A hA u
  rw [← real_inner_self_eq_norm_sq,L2.inner_def]
  apply integral_congr_ae
  filter_upwards [gaussianFeatureOperator_ae_apply ξ A hA u] with x hx
  change ⟪z x,z x⟫ = _
  rw [show z x = ∑ i, u i*A x i from hx,real_inner_self_eq_norm_sq,Real.norm_eq_abs,sq_abs]

theorem gaussianFeatureOperator_trace (ξ : Measure X) (A : X → I → ℝ)
    (hA : ∀ i, MemLp (fun x => A x i) 2 ξ) :
    (∑ i, ‖gaussianFeatureOperator ξ A hA (EuclideanSpace.basisFun I ℝ i)‖^2) =
      ∫ x, squareEnergy (A x) ∂ξ := by
  classical
  have h (i : I) : ‖gaussianFeatureOperator ξ A hA (EuclideanSpace.basisFun I ℝ i)‖^2 =
      ∫ x, (A x i)^2 ∂ξ := by
    rw [gaussianFeatureOperator_norm_sq]
    apply integral_congr_ae
    exact ae_of_all _ (fun x => by simp [EuclideanSpace.basisFun_apply])
  simp_rw [h]
  unfold squareEnergy
  exact (integral_finsetSum _ (fun i _ => (hA i).integrable_sq)).symm

theorem gaussianFeatureOperator_norm_le_one (ξ : Measure X) [IsProbabilityMeasure ξ] (A : X → I → ℝ)
    (hA : ∀ i, MemLp (fun x => A x i) 2 ξ) (hQ : ∀ x, squareEnergy (A x) ≤ 1) :
    ‖gaussianFeatureOperator ξ A hA‖ ≤ 1 := by
  apply ContinuousLinearMap.opNorm_le_bound _ zero_le_one
  intro u
  rw [one_mul]
  apply (sq_le_sq₀ (norm_nonneg _) (norm_nonneg _)).mp
  rw [gaussianFeatureOperator_norm_sq]
  have hL : MemLp (fun x => ∑ i, u i*A x i) 2 ξ :=
    memLp_finsetSum _ (fun i _ => (hA i).const_mul (u i))
  have hPt (x : X) : (∑ i, u i*A x i)^2 ≤ ‖u‖^2 := by
    have he := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun i => u i) (A x)
    rw [← EuclideanSpace.real_norm_sq_eq u] at he
    exact he.trans ((mul_le_mul_of_nonneg_left (hQ x) (sq_nonneg _)).trans_eq (mul_one _))
  exact (integral_mono hL.integrable_sq (integrable_const _) hPt).trans_eq (by simp)

theorem gaussian_feature_rank_capture (ξ : Measure X) [IsProbabilityMeasure ξ] (A : X → I → ℝ)
    (hA : ∀ i, MemLp (fun x => A x i) 2 ξ) (hQ : ∀ x, squareEnergy (A x) ≤ 1)
    {a : ℝ} (ha : 0 < a) :
    let T := gaussianFeatureOperator ξ A hA
    ∃ s : Finset (EuclideanSpace ℝ I), orthonormalFinset s ∧ (s.card:ℝ) ≤ 1/a^2 ∧
      ‖T-energyCapture T s‖ ≤ a := by
  intro T
  apply feature_operator_rank_projection (EuclideanSpace.basisFun I ℝ) T ha zero_le_one
  unfold T
  rw [gaussianFeatureOperator_trace]
  have hI : Integrable (fun x => squareEnergy (A x)) ξ :=
    integrable_finsetSum _ (fun i _ => (hA i).integrable_sq)
  exact (integral_mono hI (integrable_const 1) hQ).trans_eq (by simp)

theorem gaussian_feature_basis_capture (ξ : Measure X) [IsProbabilityMeasure ξ] (A : X → I → ℝ)
    (hA : ∀ i, MemLp (fun x => A x i) 2 ξ) (hQ : ∀ x, squareEnergy (A x) ≤ 1)
    {a : ℝ} (ha : 0 < a) :
    let T := gaussianFeatureOperator ξ A hA
    ∃ (b : OrthonormalBasis I ℝ (EuclideanSpace ℝ I)) (p : Finset I),
      (p.card:ℝ) ≤ 1/a^2 ∧ ‖T-energyCapture T (p.image b)‖ ≤ a := by
  classical
  intro T
  obtain ⟨s,hs,hCard,hCapture⟩ := gaussian_feature_rank_capture ξ A hA hQ ha
  obtain ⟨u,f,hsu,hf⟩ :=
    ((orthonormalFinset_iff s).1 hs).exists_orthonormalBasis_extension
  have hdim : Module.finrank ℝ (EuclideanSpace ℝ I) = u.card :=
    Module.finrank_eq_card_finset_basis f.toBasis
  have hCount : Fintype.card I = Fintype.card u := by
    simpa only [finrank_euclideanSpace,Fintype.card_coe] using hdim
  let e := Fintype.equivOfCardEq hCount
  let b := f.reindex e.symm
  let p := Finset.univ.filter (fun j : I => b j ∈ s)
  have hImage : p.image b = s := by
    ext v
    constructor
    · rintro hv
      obtain ⟨j,hj,rfl⟩ := Finset.mem_image.mp hv
      exact (Finset.mem_filter.mp hj).2
    · intro hv
      let j := e.symm ⟨v,hsu hv⟩
      have h : b j = v := by
        simp only [b,OrthonormalBasis.reindex_apply,j,Equiv.symm_symm,Equiv.apply_symm_apply]
        exact congrFun hf ⟨v,hsu hv⟩
      exact Finset.mem_image.mpr ⟨j,Finset.mem_filter.mpr ⟨Finset.mem_univ _,h ▸ hv⟩,h⟩
  refine ⟨b,p,?_,?_⟩
  · have hc : (p.image b).card = p.card :=
      Finset.card_image_of_injective _ b.orthonormal.linearIndependent.injective
    rw [hImage] at hc
    simpa only [← hc] using hCard
  · rw [hImage]
    exact hCapture

end
end NeuralGeneralization.Agnostic
