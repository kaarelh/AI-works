import NeuralGeneralization.AgnosticGaussianResidualTail

/-! The joint measurable exceptional set obtained by integrating the
conditional feature bound over an independent latent variable. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 3000000
set_option backward.isDefEq.respectTransparency false

variable {I J X V : Type*} [Fintype I] [Fintype J] [MeasurableSpace X] [MeasurableSpace V]

theorem gaussianResidualNorm_joint_measurable (ξ : Measure X) [IsProbabilityMeasure ξ]
    (φ : ℝ → ℝ) (hφ : Measurable φ) (A : V → X → J → ℝ)
    (hA : ∀ j, Measurable (fun p : V × X => A p.1 p.2 j))
    (b : V → I → X → ℝ) (hb : ∀ i, Measurable (fun p : V × X => b p.1 i p.2))
    (c : I → ℝ) :
    Measurable (fun p : V × (I × J → ℝ) => gaussianResidualNorm ξ φ (A p.1) (b p.1) p.2 c) := by
  let U (p : V × X) := A p.1 p.2
  let B (i : I) (p : V × X) := b p.1 i p.2
  let T (p : (V × (I × J → ℝ)) × X) := (p.1.2,(p.1.1,p.2))
  have hT : Measurable T :=
    (measurable_snd.comp measurable_fst).prodMk
      ((measurable_fst.comp measurable_fst).prodMk measurable_snd)
  have hF := (gaussianResidualSum_measurable φ hφ U hA B hb c).comp hT
  have hG : Measurable (fun p : (V × (I × J → ℝ)) × X =>
      (gaussianResidualSum φ (A p.1.1) (b p.1.1) p.1.2 c p.2)^2) := hF.pow_const 2
  exact Real.continuous_sqrt.measurable.comp hG.stronglyMeasurable.integral_prod_right'.measurable

theorem gaussian_residual_joint_fibers (ξ : Measure X) [IsProbabilityMeasure ξ]
    (hN : 0 < Fintype.card I)
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hB : ∀ x, |φ x| ≤ 1)
    (A : V → X → J → ℝ) (hA : ∀ j, Measurable (fun p : V × X => A p.1 p.2 j))
    (b : V → I → X → ℝ) (hb : ∀ i, Measurable (fun p : V × X => b p.1 i p.2))
    {τ η K : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hη : 0 < η) (hK : 1 ≤ K) :
    ∃ B : Set (V × (I × J → ℝ)), MeasurableSet B ∧
      ∀ v, (∀ x, squareEnergy (A v x) ≤ τ^2) →
      (∀ u : J → ℝ, (∫ x, (rowLinear (A v x) u)^2 ∂ξ) ≤ τ^2*η*squareEnergy u) →
      (isotropic 1).real (Prod.mk v ⁻¹' B) ≤ 2*Real.exp (-(Fintype.card I:ℝ)*K/τ^2) ∧
      ∀ g, (v,g) ∉ B →
        (∀ c : I → ℝ, squareEnergy c ≤ 1 →
          gaussianResidualNorm ξ φ (A v) (b v) g c ≤
            20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*(K+1)))) ∧
        Real.sqrt (∫ x,(gaussianResidualDiagonal φ (A v) (b v) g x)^2 ∂ξ) ≤
          20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*K)) := by
  obtain ⟨s,hCard,hUnit,hNet⟩ :=
    exists_quarter_net (EuclideanSpace.basisFun I ℝ).toBasis.addHaar
  simp only [finrank_euclideanSpace] at hCard
  let B : Set (V × (I × J → ℝ)) := {p | p.2 ∈ gaussianResidualTailBad ξ φ (A p.1) (b p.1) τ η K s}
  have hBSet : MeasurableSet B := by
    let U := 2*τ/Real.sqrt (Fintype.card I)+2*Real.sqrt (η*(K+18))
    let c₀ : I → ℝ := fun _ => (Real.sqrt (Fintype.card I))⁻¹
    have he : B =
        (⋃ c : s, {p : V × (I × J → ℝ) | U <
          gaussianResidualNorm ξ φ (A p.1) (b p.1) p.2 c.val.ofLp}) ∪
        {p | U < gaussianResidualNorm ξ (fun x => (φ x)^2/2) (A p.1) (b p.1) p.2 c₀} := by
      ext p
      simp only [B,gaussianResidualTailBad,mem_setOf_eq,mem_union,mem_iUnion,U,c₀]
    rw [he]
    apply MeasurableSet.union
    · exact MeasurableSet.iUnion (fun c => measurableSet_lt measurable_const
        (gaussianResidualNorm_joint_measurable ξ φ hφ.continuous.measurable A hA b hb c.val.ofLp))
    · exact measurableSet_lt measurable_const (gaussianResidualNorm_joint_measurable ξ _
        ((hφ.continuous.measurable.pow_const 2).div_const _) A hA b hb c₀)
  refine ⟨B,hBSet,?_⟩
  intro v hQ hV
  exact (gaussian_residual_operator_diagonal_at_net ξ hN φ hφ hB
    (A v) (fun j => (hA j).comp (measurable_const.prodMk measurable_id))
    (b v) (fun i => (hb i).comp (measurable_const.prodMk measurable_id))
    hτ hτ₁ hη hK hQ hV s hCard hUnit hNet).2

theorem gaussian_residual_joint_event (ξ : Measure X) [IsProbabilityMeasure ξ]
    (μ : Measure V) [IsProbabilityMeasure μ] (hN : 0 < Fintype.card I)
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hB : ∀ x, |φ x| ≤ 1)
    (A : V → X → J → ℝ) (hA : ∀ j, Measurable (fun p : V × X => A p.1 p.2 j))
    (b : V → I → X → ℝ) (hb : ∀ i, Measurable (fun p : V × X => b p.1 i p.2))
    {τ η K : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hη : 0 < η) (hK : 1 ≤ K)
    (hQ : ∀ v x, squareEnergy (A v x) ≤ τ^2)
    (hV : ∀ v (u : J → ℝ), (∫ x, (rowLinear (A v x) u)^2 ∂ξ) ≤ τ^2*η*squareEnergy u) :
    ∃ B : Set (V × (I × J → ℝ)), MeasurableSet B ∧
      (μ.prod (isotropic 1)).real B ≤ 2*Real.exp (-(Fintype.card I:ℝ)*K/τ^2) ∧
      ∀ p ∉ B,
        (∀ c : I → ℝ, squareEnergy c ≤ 1 →
          gaussianResidualNorm ξ φ (A p.1) (b p.1) p.2 c ≤
            20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*(K+1)))) ∧
        Real.sqrt (∫ x,(gaussianResidualDiagonal φ (A p.1) (b p.1) p.2 x)^2 ∂ξ) ≤
          20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*K)) := by
  obtain ⟨B,hMeas,hAtom⟩ := gaussian_residual_joint_fibers ξ hN φ hφ hB A hA b hb hτ hτ₁ hη hK
  let ν : Measure (I × J → ℝ) := isotropic 1
  let C := 2*Real.exp (-(Fintype.card I:ℝ)*K/τ^2)
  refine ⟨B,hMeas,?_,fun p hp => (hAtom p.1 (hQ p.1) (hV p.1)).2 p.2 hp⟩
  have hMass (v : V) : ν (Prod.mk v ⁻¹' B) ≤ ENNReal.ofReal C := by
    have h := (hAtom v (hQ v) (hV v)).1
    change ν.real (Prod.mk v ⁻¹' B) ≤ C at h
    have h' := ENNReal.ofReal_le_ofReal h
    rwa [measureReal_def,ENNReal.ofReal_toReal (measure_ne_top _ _)] at h'
  change (μ.prod ν).real B ≤ C
  have h : (μ.prod ν) B ≤ ENNReal.ofReal C := by
    rw [Measure.prod_apply hMeas]
    exact (lintegral_mono hMass).trans_eq (by simp)
  exact (ENNReal.toReal_mono ENNReal.ofReal_ne_top h).trans_eq
    (ENNReal.toReal_ofReal (by unfold C; positivity))

end
end NeuralGeneralization.Agnostic
