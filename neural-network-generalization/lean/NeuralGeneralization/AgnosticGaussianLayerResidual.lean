import NeuralGeneralization.AgnosticGaussianProjectedFeatures
import NeuralGeneralization.AgnosticGaussianSmoothedFeature

/-! The Gaussian layer in true retained and residual coordinates, with
the conditional means and variances expressed using the smoothing law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InnerProductSpace Set
open BatchTwoContinuousDepthCritical (rowLinear gaussian_row_integral)
open scoped BigOperators ENNReal NNReal RealInnerProductSpace

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3800000

variable {I J X : Type*} [Fintype I] [Fintype J]

theorem gaussian_sum_fintype_eq {U : Type*} (f : U → ℝ) (s t : Fintype U) :
    @Finset.sum U ℝ _ (@Finset.univ U s) f = @Finset.sum U ℝ _ (@Finset.univ U t) f := by
  rw [Subsingleton.elim s t]

theorem gaussian_shifted_feature_mean (φ : ℝ → ℝ) (hφ : Measurable φ)
    (A : X → J → ℝ) (b : X → ℝ) (x : X) :
    (∫ u, gaussianShiftedFeature φ A b u x ∂isotropic 1) =
      gaussianSmoothedFeature φ (b x) (squareEnergy (A x)).toNNReal := by
  let T (t : ℝ) := φ (b x+t)
  let s := Real.sqrt (squareEnergy (A x))
  let v := (squareEnergy (A x)).toNNReal
  have h := gaussian_row_integral (A x) T (hφ.comp (measurable_const.add measurable_id))
  change (∫ u, gaussianShiftedFeature φ A b u x ∂isotropic 1) = ∫ z, T (s*z) ∂gaussianReal 0 1 at h
  rw [h]
  have hs : (gaussianReal 0 1).map (fun z : ℝ => s*z) = gaussianReal 0 v := by
    rw [gaussianReal_map_const_mul,mul_zero,mul_one]
    apply congrArg (gaussianReal 0)
    apply NNReal.eq
    change s^2 = (v:ℝ)
    rw [show (v:ℝ) = squareEnergy (A x) from Real.coe_toNNReal _ (squareEnergy_nonneg _)]
    exact Real.sq_sqrt (squareEnergy_nonneg _)
  have hm : Measurable T := hφ.comp (measurable_const.add measurable_id)
  have hms : Measurable (fun z : ℝ => s*z) := measurable_id.const_mul _
  have hI := integral_map hms.aemeasurable
    (hm.aestronglyMeasurable : AEStronglyMeasurable T ((gaussianReal 0 1).map (fun z => s*z)))
  rw [hs] at hI
  exact hI.symm

def gaussianFeatureLatentShift [DecidableEq J]
    (τ : ℝ) (b : OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (p : Finset J)
    (A : X → J → ℝ) (z : I × {j // j ∈ p} → ℝ) (i : I) (x : X) : ℝ :=
  τ*(∑ j : {j // j ∈ p}, z (i,j)*gaussianFeatureCoordinates b A x j.val)

def gaussianFeatureResidualCoordinates [DecidableEq J]
    (τ : ℝ) (b : OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (p : Finset J)
    (A : X → J → ℝ) (x : X) (j : {j // j ∉ p}) : ℝ :=
  τ*gaussianFeatureCoordinates b A x j.val

theorem gaussian_projected_layer_coordinates [DecidableEq J]
    (b : OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (p : Finset J) :
    ∃ e : (I × J → ℝ) ≃ᵐ (I × {j // j ∈ p} → ℝ) × (I × {j // j ∉ p} → ℝ),
      MeasurePreserving e (isotropic 1) ((isotropic 1).prod (isotropic 1)) ∧
      (∀ (g : I × J → ℝ) i (j : p),
        (e g).1 (i,j) = ⟪b j.val,WithLp.toLp 2 (fun k => g (i,k))⟫) ∧
      ∀ (τ : ℝ) (A : X → J → ℝ) (g : I × J → ℝ) i x,
        τ*rowLinear (A x) (fun j => g (i,j)) =
          gaussianFeatureLatentShift τ b p A (e g).1 i x+
            rowLinear (gaussianFeatureResidualCoordinates τ b p A x) (fun j => (e g).2 (i,j)) := by
  obtain ⟨r,hr,hR⟩ := gaussian_matrix_row_basis (I := I) b 1
  obtain ⟨s,hs,hS,hS'⟩ := gaussian_split_matrix_columns (I := I) p
  let e := r.trans s
  refine ⟨e,hs.comp hr,fun g i j => (hS (r g) i j).trans (hR g i j.val),?_⟩
  intro τ A g i x
  have hDot : rowLinear (A x) (fun j => g (i,j)) =
      ∑ j, r g (i,j)*gaussianFeatureCoordinates b A x j := by
    let u : EuclideanSpace ℝ J := WithLp.toLp 2 (A x)
    let v : EuclideanSpace ℝ J := WithLp.toLp 2 (fun j => g (i,j))
    have h (a b : EuclideanSpace ℝ J) : ⟪a,b⟫ = ∑ j, b j*a j := by
      simp only [PiLp.inner_apply,RCLike.inner_apply,conj_trivial]
    change (∑ j, u j*v j) = _
    rw [← h v u,← b.repr.inner_map_map v u,h]
    apply Finset.sum_congr rfl
    intro j _
    rw [hR,← b.repr_apply_apply]
    change (b.repr u j)*(b.repr v j) = (b.repr v j)*(b.repr u j)
    exact mul_comm _ _
  rw [hDot,← Fintype.sum_subtype_add_sum_subtype (fun j => j ∈ p)
    (fun j => r g (i,j)*gaussianFeatureCoordinates b A x j)]
  unfold gaussianFeatureLatentShift gaussianFeatureResidualCoordinates rowLinear
  change _ = τ*(∑ j : {j // j ∈ p}, (s (r g)).1 (i,j)*gaussianFeatureCoordinates b A x j.val)+
    ∑ j : {j // j ∉ p}, (τ*gaussianFeatureCoordinates b A x j.val)*(s (r g)).2 (i,j)
  simp only [hS,hS',mul_add,Finset.mul_sum,mul_assoc]
  have h (j : {j // j ∉ p}) : r g (i,j.val)*gaussianFeatureCoordinates b A x j.val =
      gaussianFeatureCoordinates b A x j.val*r g (i,j.val) := mul_comm _ _
  simp only [h]
  congr 1
  apply gaussian_sum_fintype_eq

theorem gaussian_projected_layer_exact [DecidableEq J]
    (τ : ℝ) (b : OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (p : Finset J) (A : X → J → ℝ) :
    ∃ e : (I × J → ℝ) ≃ᵐ (I × {j // j ∈ p} → ℝ) × (I × {j // j ∉ p} → ℝ),
      MeasurePreserving e (isotropic 1) ((isotropic 1).prod (isotropic 1)) ∧
      ∀ (g : I × J → ℝ) i x,
        τ*rowLinear (A x) (fun j => g (i,j)) =
          gaussianFeatureLatentShift τ b p A (e g).1 i x+
            rowLinear (gaussianFeatureResidualCoordinates τ b p A x) (fun j => (e g).2 (i,j)) := by
  obtain ⟨e,he,_,hExact⟩ := gaussian_projected_layer_coordinates (I := I) (X := X) b p
  exact ⟨e,he,hExact τ A⟩

theorem gaussian_feature_residual_coordinates_energy [DecidableEq J]
    (τ : ℝ) (b : OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (p : Finset J)
    (A : X → J → ℝ) (hQ : ∀ x, squareEnergy (A x) ≤ 1) (x : X) :
    squareEnergy (gaussianFeatureResidualCoordinates τ b p A x) ≤ τ^2 := by
  have h := gaussian_feature_complement_energy b p A x
  unfold gaussianFeatureResidualCoordinates squareEnergy
  simp only [mul_pow,← Finset.mul_sum]
  exact (mul_le_mul_of_nonneg_left (h.trans (hQ x)) (sq_nonneg τ)).trans_eq (mul_one _)

theorem gaussian_feature_residual_coordinates_covariance [MeasurableSpace X] [DecidableEq J]
    (ξ : Measure X) (τ : ℝ) (b : OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (p : Finset J)
    (A : X → J → ℝ) (hL : ∀ j, MemLp (fun x => A x j) 2 ξ) {a : ℝ}
    (hRes : let T := gaussianFeatureOperator ξ A hL; ‖T-energyCapture T (p.image b)‖ ≤ a)
    (v : {j // j ∉ p} → ℝ) :
    (∫ x,(rowLinear (gaussianFeatureResidualCoordinates τ b p A x) v)^2 ∂ξ) ≤
      τ^2*a^2*squareEnergy v := by
  have h := gaussian_feature_complement_covariance ξ b p A hL hRes v
  have he (x : X) : rowLinear (gaussianFeatureResidualCoordinates τ b p A x) v =
      τ*rowLinear (fun j : {j // j ∉ p} => gaussianFeatureCoordinates b A x j.val) v := by
    unfold gaussianFeatureResidualCoordinates rowLinear
    simp only [mul_assoc,Finset.mul_sum]
  simp_rw [he,mul_pow,integral_const_mul]
  exact (mul_le_mul_of_nonneg_left h (sq_nonneg τ)).trans_eq (by ring)

theorem gaussian_projected_layer_residual_event [MeasurableSpace X] [DecidableEq J]
    (ξ : Measure X) [IsProbabilityMeasure ξ] (hN : 0 < Fintype.card I)
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hφB : ∀ x, |φ x| ≤ 1)
    (A : X → J → ℝ) (hA : ∀ j, Measurable (fun x => A x j))
    (hQ : ∀ x, squareEnergy (A x) ≤ 1)
    {τ η K : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hη : 0 < η) (hK : 1 ≤ K) :
    ∃ (b : OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (p : Finset J)
      (e : (I × J → ℝ) ≃ᵐ (I × {j // j ∈ p} → ℝ) × (I × {j // j ∉ p} → ℝ)),
      (p.card:ℝ) ≤ 1/η ∧ MeasurePreserving e (isotropic 1) ((isotropic 1).prod (isotropic 1)) ∧
      (∀ (g : I × J → ℝ) i x,
        τ*rowLinear (A x) (fun j => g (i,j)) =
          gaussianFeatureLatentShift τ b p A (e g).1 i x+
            rowLinear (gaussianFeatureResidualCoordinates τ b p A x) (fun j => (e g).2 (i,j))) ∧
      ∃ B : Set (I × J → ℝ), MeasurableSet B ∧
        (isotropic 1).real B ≤ 2*Real.exp (-(Fintype.card I:ℝ)*K/τ^2) ∧
        ∀ g ∉ B,
          let F := gaussianFeatureResidualCoordinates τ b p A
          let m := gaussianFeatureLatentShift τ b p A (e g).1
          (∀ c : I → ℝ, squareEnergy c ≤ 1 →
            gaussianResidualNorm ξ φ F m (e g).2 c ≤
              20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*(K+1)))) ∧
          Real.sqrt (∫ x,(gaussianResidualDiagonal φ F m (e g).2 x)^2 ∂ξ) ≤
            20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*K)) := by
  have hL (j : J) : MemLp (fun x => A x j) 2 ξ := by
    apply (memLp_const (1:ℝ)).mono' (hA j).aestronglyMeasurable
    exact ae_of_all _ (fun x => by
      rw [Real.norm_eq_abs]
      apply (sq_le_sq₀ (abs_nonneg _) zero_le_one).mp
      rw [sq_abs,one_pow]
      exact (Finset.single_le_sum (fun k _ => sq_nonneg (A x k)) (Finset.mem_univ j)).trans (hQ x))
  obtain ⟨b,p,hCard,hRes⟩ := gaussian_feature_basis_capture ξ A hL hQ (Real.sqrt_pos.2 hη)
  obtain ⟨e,he,hExact⟩ := gaussian_projected_layer_exact (I := I) τ b p A
  refine ⟨b,p,e,?_,he,hExact,?_⟩
  · simpa only [Real.sq_sqrt hη.le] using hCard
  let R := {j : J // j ∉ p}
  let V := I × {j : J // j ∈ p} → ℝ
  let F := gaussianFeatureResidualCoordinates τ b p A
  let m := gaussianFeatureLatentShift (I := I) τ b p A
  have hFm (j : R) : Measurable (fun x => F x j) :=
    (gaussian_feature_coordinates_measurable b A hA j.val).const_mul _
  have hm (i : I) : Measurable (fun z : V × X => m z.1 i z.2) := by
    unfold m gaussianFeatureLatentShift
    apply Measurable.const_mul
    exact Finset.measurable_sum _ (fun j _ => ((measurable_pi_apply (i,j)).comp measurable_fst).mul
      ((gaussian_feature_coordinates_measurable b A hA j.val).comp measurable_snd))
  have hFV (x : X) : squareEnergy (F x) ≤ τ^2 :=
    gaussian_feature_residual_coordinates_energy τ b p A hQ x
  have hC (v : R → ℝ) : (∫ x,(rowLinear (F x) v)^2 ∂ξ) ≤ τ^2*η*squareEnergy v := by
    simpa only [Real.sq_sqrt hη.le] using
      gaussian_feature_residual_coordinates_covariance ξ τ b p A hL hRes v
  obtain ⟨B,hB,hPr,hGood⟩ := gaussian_residual_joint_event ξ (isotropic (I := I × {j // j ∈ p}) 1)
    hN φ hφ hφB (fun _ : V => F) (fun j => (hFm j).comp measurable_snd) m hm
    hτ hτ₁ hη hK (fun _ => hFV) (fun _ => hC)
  have hmeas : (isotropic 1).real (e ⁻¹' B) = ((isotropic 1).prod (isotropic 1)).real B := by
    rw [measureReal_def,← Measure.map_apply he.measurable hB,he.map_eq,← measureReal_def]
  exact ⟨e ⁻¹' B,hB.preimage he.measurable,hmeas.trans_le hPr,fun g hg => hGood (e g) hg⟩

end
end NeuralGeneralization.Agnostic
