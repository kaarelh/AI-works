import NeuralGeneralization.AgnosticGaussianEnergy
import NeuralGeneralization.BatchTwoContinuousDepthCriticalControlRows
import NeuralGeneralization.BatchTwoActivationStatements

/-! Squared error of a Gaussian row applied to a random earlier layer.
The conditional second moment retains the exact noise variance. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open BatchTwoContinuousDepthCritical (rowLinear rowLinear_memLp rowLinear_square_integral
  gaussian_row_integral)
open scoped NNReal ENNReal BigOperators

noncomputable section

set_option maxHeartbeats 1000000

variable {I : Type*} [Fintype I]

/-- A centered standard Gaussian row has no cross term with a fixed mean. -/
theorem gaussian_affine_row_second_moment (c : I → ℝ) (b : ℝ) :
    Integrable (fun g => (b+rowLinear c g)^2) (isotropic 1) ∧
    (∫ g, (b+rowLinear c g)^2 ∂isotropic 1) = b^2+squareEnergy c := by
  let μ := isotropic (I := I) 1
  have h₁ : Integrable (rowLinear c) μ := (rowLinear_memLp c 1 (by norm_num)).integrable (by norm_num)
  have h₂ : Integrable (fun g => (rowLinear c g)^2) μ :=
    (rowLinear_memLp c 2 (by norm_num)).integrable_sq
  have hm : (∫ g, rowLinear c g ∂μ) = 0 := by
    have h := gaussian_row_integral c id measurable_id
    change (∫ g, rowLinear c g ∂μ) = ∫ z, Real.sqrt (∑ i, c i^2)*z ∂gaussianReal 0 1 at h
    rw [h, integral_const_mul, integral_id_gaussianReal, mul_zero]
  have hi₂ : (∫ g, (rowLinear c g)^2 ∂μ) = squareEnergy c := rowLinear_square_integral c
  have hlin : Integrable (fun g => 2*b*rowLinear c g) μ := h₁.const_mul _
  let f := fun g => (b+rowLinear c g)^2
  have hf : f = fun g => (b^2+2*b*rowLinear c g)+(rowLinear c g)^2 := by
    funext g
    change (b+rowLinear c g)^2 = _
    ring
  change Integrable f μ ∧ (∫ g, f g ∂μ) = _
  rw [hf]
  refine ⟨((integrable_const (b^2)).add hlin).add h₂, ?_⟩
  have hAdd := integral_add ((integrable_const (b^2)).add hlin) h₂
  change (∫ g, (b^2+2*b*rowLinear c g)+(rowLinear c g)^2 ∂μ) =
    (∫ g, b^2+2*b*rowLinear c g ∂μ)+(∫ g, (rowLinear c g)^2 ∂μ) at hAdd
  rw [hAdd]
  have hAdd' := integral_add (integrable_const (b^2)) hlin
  change (∫ g, b^2+2*b*rowLinear c g ∂μ) = (∫ _, b^2 ∂μ)+
    (∫ g, 2*b*rowLinear c g ∂μ) at hAdd'
  rw [hAdd', integral_const, probReal_univ, one_smul, integral_const_mul, hm, hi₂]
  ring

/-- Conditional moment identity with a measurable earlier state and an
independent fresh Gaussian row. -/
theorem gaussian_independent_row_second_moment {X : Type*} [MeasurableSpace X]
    (η : Measure X) [IsProbabilityMeasure η] (b : X → ℝ) (c : X → I → ℝ)
    (hb : Measurable b) (hc : ∀ i, Measurable (fun x => c x i))
    (hB : Integrable (fun x => (b x)^2) η)
    (hC : Integrable (fun x => squareEnergy (c x)) η) :
    let ν := isotropic (I := I) 1
    let F := fun p : X × (I → ℝ) => (b p.1+rowLinear (c p.1) p.2)^2
    Integrable F (η.prod ν) ∧
      (∫ p, F p ∂η.prod ν) = (∫ x, (b x)^2 ∂η)+(∫ x, squareEnergy (c x) ∂η) := by
  intro ν F
  have hF : Measurable F := by
    unfold F rowLinear
    exact ((hb.comp measurable_fst).add (Finset.measurable_sum _ (fun i _ =>
      ((hc i).comp measurable_fst).mul ((measurable_pi_apply i).comp measurable_snd)))).pow_const 2
  have hI (x : X) : Integrable (fun g => F (x,g)) ν :=
    (gaussian_affine_row_second_moment (c x) (b x)).1
  have hInt (x : X) : (∫ g, F (x,g) ∂ν) = (b x)^2+squareEnergy (c x) :=
    (gaussian_affine_row_second_moment (c x) (b x)).2
  have hInner : (fun x => ∫ g, ‖F (x,g)‖ ∂ν) = fun x => (b x)^2+squareEnergy (c x) := by
    funext x
    rw [← hInt x]
    exact integral_congr_ae (ae_of_all _ (fun g => Real.norm_of_nonneg (sq_nonneg _)))
  have hFI : Integrable F (η.prod ν) := by
    refine (integrable_prod_iff hF.aestronglyMeasurable).mpr ⟨ae_of_all _ hI, ?_⟩
    rw [hInner]
    exact hB.add hC
  refine ⟨hFI, ?_⟩
  rw [integral_prod _ hFI]
  calc
    _ = ∫ x, (b x)^2+squareEnergy (c x) ∂η := integral_congr_ae (ae_of_all _ hInt)
    _ = _ := integral_add hB hC

/-- A one-Lipschitz scalar activation preserves the same upper bound
for the squared difference against the deterministic center. -/
theorem gaussian_independent_row_activation_error {X : Type*} [MeasurableSpace X]
    (η : Measure X) [IsProbabilityMeasure η] (b : X → ℝ) (c : X → I → ℝ) (t : ℝ)
    (hb : Measurable b) (hc : ∀ i, Measurable (fun x => c x i))
    (hB : Integrable (fun x => (b x)^2) η)
    (hC : Integrable (fun x => squareEnergy (c x)) η)
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) :
    let ν := isotropic (I := I) 1
    let F := fun p : X × (I → ℝ) => (φ (t+b p.1+rowLinear (c p.1) p.2)-φ t)^2
    Integrable F (η.prod ν) ∧
      (∫ p, F p ∂η.prod ν) ≤ (∫ x, (b x)^2 ∂η)+(∫ x, squareEnergy (c x) ∂η) := by
  intro ν F
  let G := fun p : X × (I → ℝ) => (b p.1+rowLinear (c p.1) p.2)^2
  have hF : Measurable F := by
    unfold F rowLinear
    have hs : Measurable (fun p : X × (I → ℝ) => ∑ i, c p.1 i*p.2 i) :=
      Finset.measurable_sum _ (fun i _ =>
        ((hc i).comp measurable_fst).mul ((measurable_pi_apply i).comp measurable_snd))
    exact (((hφ.continuous.measurable.comp
      ((measurable_const.add (hb.comp measurable_fst)).add hs)).sub_const _).pow_const 2)
  obtain ⟨hGI, hG⟩ := gaussian_independent_row_second_moment η b c hb hc hB hC
  have hLe (p : X × (I → ℝ)) : F p ≤ G p := by
    have h := hφ.dist_le_mul (t+b p.1+rowLinear (c p.1) p.2) t
    simp only [Real.dist_eq, NNReal.coe_one, one_mul] at h
    have hs := pow_le_pow_left₀ (abs_nonneg _) h 2
    simp only [sq_abs] at hs
    have he : t+b p.1+rowLinear (c p.1) p.2-t = b p.1+rowLinear (c p.1) p.2 := by ring
    rwa [he] at hs
  have hFI : Integrable F (η.prod ν) := by
    apply hGI.mono' hF.aestronglyMeasurable
    refine ae_of_all _ (fun p => ?_)
    rw [Real.norm_of_nonneg (show 0 ≤ F p from sq_nonneg _)]
    exact hLe p
  exact ⟨hFI, (integral_mono hFI hGI hLe).trans_eq hG⟩

end
end NeuralGeneralization.Agnostic
