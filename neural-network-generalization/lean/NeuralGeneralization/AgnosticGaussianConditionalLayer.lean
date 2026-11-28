import NeuralGeneralization.AgnosticGaussianProjectionSelection
import NeuralGeneralization.AgnosticGaussianLayerResidual

/-! Residual deletion for a fresh Gaussian layer after the preceding
random feature bank has been observed. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6000000

variable {I J W X : Type*} [Fintype I] [Fintype J] [DecidableEq J]
  [MeasurableSpace W] [MeasurableSpace X]

private theorem measure_real_prod_le_of_fibers {G : Type*} [MeasurableSpace G]
    (μ : Measure W) [IsProbabilityMeasure μ] (ν : Measure G) [IsProbabilityMeasure ν]
    {B : Set (W × G)} (hB : MeasurableSet B) {C : ℝ} (hC : 0 ≤ C)
    (h : ∀ w, ν.real (Prod.mk w ⁻¹' B) ≤ C) :
    (μ.prod ν).real B ≤ C := by
  have hn (w : W) : ν (Prod.mk w ⁻¹' B) ≤ ENNReal.ofReal C := by
    have ht := ENNReal.ofReal_le_ofReal (h w)
    rwa [measureReal_def,ENNReal.ofReal_toReal (measure_ne_top _ _)] at ht
  have hh : (μ.prod ν) B ≤ ENNReal.ofReal C := by
    rw [Measure.prod_apply hB]
    exact (lintegral_mono hn).trans_eq (by simp)
  exact (ENNReal.toReal_mono ENNReal.ofReal_ne_top hh).trans_eq (ENNReal.toReal_ofReal hC)

private theorem gaussian_projected_layer_fibers
    (ξ : Measure X) [IsProbabilityMeasure ξ] (hN : 0 < Fintype.card I)
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hφB : ∀ x, |φ x| ≤ 1)
    (A : W → X → J → ℝ) (hA : ∀ j, Measurable (fun z : W × X => A z.1 z.2 j))
    (hL : ∀ w j, MemLp (fun x => A w x j) 2 ξ) (hQ : ∀ w x, squareEnergy (A w x) ≤ 1)
    (b : OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (p : Finset J)
    {τ η K : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hη : 0 < η) (hK : 1 ≤ K) :
    ∃ e : (I × J → ℝ) ≃ᵐ (I × {j // j ∈ p} → ℝ) × (I × {j // j ∉ p} → ℝ),
      MeasurePreserving e (isotropic 1) ((isotropic 1).prod (isotropic 1)) ∧
      (∀ (w : W) (g : I × J → ℝ) i x,
        τ*rowLinear (A w x) (fun j => g (i,j)) =
          gaussianFeatureLatentShift τ b p (A w) (e g).1 i x+
            rowLinear (gaussianFeatureResidualCoordinates τ b p (A w) x) (fun j => (e g).2 (i,j))) ∧
      ∃ B : Set (W × (I × J → ℝ)), MeasurableSet B ∧
        ∀ w, (let T := gaussianFeatureOperator ξ (A w) (hL w);
          ‖T-energyCapture T (p.image b)‖ ≤ Real.sqrt η) →
        (isotropic 1).real (Prod.mk w ⁻¹' B) ≤ 2*Real.exp (-(Fintype.card I:ℝ)*K/τ^2) ∧
        ∀ g, (w,g) ∉ B →
          let F := gaussianFeatureResidualCoordinates τ b p (A w)
          let m := gaussianFeatureLatentShift τ b p (A w) (e g).1
          (∀ c : I → ℝ, squareEnergy c ≤ 1 →
            gaussianResidualNorm ξ φ F m (e g).2 c ≤
              20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*(K+1)))) ∧
          Real.sqrt (∫ x,(gaussianResidualDiagonal φ F m (e g).2 x)^2 ∂ξ) ≤
            20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*K)) := by
  obtain ⟨e,he,hExact⟩ := gaussian_projected_layer_coordinates (I := I) (X := X) b p
  let R := {j : J // j ∉ p}
  let Z := I × {j : J // j ∈ p} → ℝ
  let V := W × Z
  let F (v : V) := gaussianFeatureResidualCoordinates τ b p (A v.1)
  let m (v : V) := gaussianFeatureLatentShift τ b p (A v.1) v.2
  let P (z : V × X) : W × X := (z.1.1,z.2)
  have hP : Measurable P := (measurable_fst.comp measurable_fst).prodMk measurable_snd
  have hA' (j : J) : Measurable (fun z : V × X => A z.1.1 z.2 j) := (hA j).comp hP
  have hF (j : R) : Measurable (fun z : V × X => F z.1 z.2 j) :=
    (gaussian_feature_coordinates_measurable b _ hA' j.val).const_mul _
  have hm (i : I) : Measurable (fun z : V × X => m z.1 i z.2) := by
    unfold m gaussianFeatureLatentShift
    apply Measurable.const_mul
    exact Finset.measurable_sum _ (fun j _ =>
      (((measurable_pi_apply (i,j)).comp measurable_snd).comp measurable_fst).mul
        (gaussian_feature_coordinates_measurable b _ hA' j.val))
  obtain ⟨D,hD,hFib⟩ := gaussian_residual_joint_fibers ξ hN φ hφ hφB F hF m hm hτ hτ₁ hη hK
  let E (a : W × (I × J → ℝ)) : V × (I × R → ℝ) := ((a.1,(e a.2).1),(e a.2).2)
  have hE : Measurable E :=
    (measurable_fst.prodMk (measurable_fst.comp (he.measurable.comp measurable_snd))).prodMk
      (measurable_snd.comp (he.measurable.comp measurable_snd))
  refine ⟨e,he,fun w => hExact τ (A w),E ⁻¹' D,hD.preimage hE,?_⟩
  intro w hw
  have hAtom (z : Z) := hFib (w,z)
    (gaussian_feature_residual_coordinates_energy τ b p (A w) (hQ w)) (fun v => by
      simpa only [Real.sq_sqrt hη.le] using
        gaussian_feature_residual_coordinates_covariance ξ τ b p (A w) (hL w) hw v)
  constructor
  · let ν : Measure (I × R → ℝ) := isotropic 1
    let μz : Measure Z := isotropic 1
    let C := 2*Real.exp (-(Fintype.card I:ℝ)*K/τ^2)
    let D' : Set (Z × (I × R → ℝ)) := {q | ((w,q.1),q.2) ∈ D}
    have hD' : MeasurableSet D' := hD.preimage
      ((measurable_const.prodMk measurable_fst).prodMk measurable_snd)
    have hEq : (isotropic 1).real (Prod.mk w ⁻¹' (E ⁻¹' D)) = (μz.prod ν).real D' := by
      change (isotropic 1).real (e ⁻¹' D') = _
      rw [measureReal_def,← Measure.map_apply he.measurable hD',he.map_eq,← measureReal_def]
    rw [hEq]
    apply measure_real_prod_le_of_fibers μz ν hD' (show 0 ≤ C by positivity)
    exact fun z => (hAtom z).1
  · exact fun g hg => (hAtom (e g).1).2 (e g).2 hg

theorem gaussian_conditional_projected_layer
    (ξ : Measure X) [IsProbabilityMeasure ξ] (μ : Measure W) [IsProbabilityMeasure μ]
    (hN : 0 < Fintype.card I)
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hφB : ∀ x, |φ x| ≤ 1)
    (A : W → X → J → ℝ) (hA : ∀ j, Measurable (fun z : W × X => A z.1 z.2 j))
    (hL : ∀ w j, MemLp (fun x => A w x j) 2 ξ) (hQ : ∀ w x, squareEnergy (A w x) ≤ 1)
    {τ η K : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hη : 0 < η) (hK : 1 ≤ K) :
    ∃ (r : ℕ) (b : Fin r → OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (p : Fin r → Finset J)
      (f : W → Fin r),
      (∀ i, ((p i).card:ℝ) ≤ 4/η) ∧ (∀ i, MeasurableSet {w | f w = i}) ∧
      ∃ e : ∀ k : Fin r, (I × J → ℝ) ≃ᵐ
          (I × {j // j ∈ p k} → ℝ) × (I × {j // j ∉ p k} → ℝ),
        (∀ k, MeasurePreserving (e k) (isotropic 1) ((isotropic 1).prod (isotropic 1))) ∧
        (∀ (w : W) (g : I × J → ℝ) i x,
          τ*rowLinear (A w x) (fun j => g (i,j)) =
            gaussianFeatureLatentShift τ (b (f w)) (p (f w)) (A w) (e (f w) g).1 i x+
              rowLinear (gaussianFeatureResidualCoordinates τ (b (f w)) (p (f w)) (A w) x)
                (fun j => (e (f w) g).2 (i,j))) ∧
        ∃ B : Set (W × (I × J → ℝ)), MeasurableSet B ∧
          (μ.prod (isotropic 1)).real B ≤ 2*Real.exp (-(Fintype.card I:ℝ)*K/τ^2) ∧
          ∀ w g, (w,g) ∉ B →
            let F := gaussianFeatureResidualCoordinates τ (b (f w)) (p (f w)) (A w)
            let m := gaussianFeatureLatentShift τ (b (f w)) (p (f w)) (A w) (e (f w) g).1
            (∀ c : I → ℝ, squareEnergy c ≤ 1 →
              gaussianResidualNorm ξ φ F m (e (f w) g).2 c ≤
                20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*(K+1)))) ∧
            Real.sqrt (∫ x,(gaussianResidualDiagonal φ F m (e (f w) g).2 x)^2 ∂ξ) ≤
              20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*K)) := by
  obtain ⟨r,b,p,f,hCard,hMeas,hCap⟩ := gaussian_feature_measurable_basis_capture ξ A hA hL hQ
    (Real.sqrt_pos.2 hη)
  choose e he hExact B hB hFib using fun k => gaussian_projected_layer_fibers ξ hN φ hφ hφB
    A hA hL hQ (b k) (p k) hτ hτ₁ hη hK
  let D : Set (W × (I × J → ℝ)) := {q | q ∈ B (f q.1)}
  have hD : MeasurableSet D := by
    have h : D = ⋃ k, Prod.fst ⁻¹' {w | f w = k} ∩ B k := by
      ext q
      simp only [D,mem_setOf_eq,mem_iUnion,mem_inter_iff,mem_preimage]
      exact ⟨fun h => ⟨f q.1,rfl,h⟩,fun ⟨k,hk,h⟩ => hk.symm ▸ h⟩
    rw [h]
    exact MeasurableSet.iUnion (fun k => ((hMeas k).preimage measurable_fst).inter (hB k))
  refine ⟨r,b,p,f,?_,hMeas,e,he,fun w => hExact (f w) w,D,hD,?_,?_⟩
  · simpa only [Real.sq_sqrt hη.le] using hCard
  · apply measure_real_prod_le_of_fibers μ _ hD (by positivity)
    exact fun w => (hFib (f w) w (hCap w)).1
  · exact fun w g hg => (hFib (f w) w (hCap w)).2 g hg

end
end NeuralGeneralization.Agnostic
