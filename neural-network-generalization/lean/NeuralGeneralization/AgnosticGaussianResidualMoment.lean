import Mathlib.Probability.Moments.Variance
import NeuralGeneralization.AgnosticGaussianRowMoments
import NeuralGeneralization.AgnosticRawRisk

/-! Centered Gaussian activation moments and exact variance addition across
fresh residual rows. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open BatchTwoContinuousDepthCritical (rowLinear rowLinear_memLp rowLinear_square_integral)
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 2100000
set_option backward.isDefEq.respectTransparency false

theorem independent_centered_sum_square {I Ω : Type*} [Fintype I] [MeasurableSpace Ω]
    (μ : Measure Ω) [IsProbabilityMeasure μ]
    (f : I → Ω → ℝ) (hL : ∀ i, MemLp (f i) 2 μ) (hm : ∀ i, (∫ x, f i x ∂μ) = 0) :
    (∫ x : I → Ω, (∑ i, f i (x i))^2 ∂Measure.pi (fun _ => μ)) =
      ∑ i, ∫ x, (f i x)^2 ∂μ := by
  let ν := Measure.pi (fun _ : I => μ)
  let g (x : I → Ω) := ∑ i, f i (x i)
  have hInt (i : I) : (∫ x : I → Ω, f i (x i) ∂ν) = 0 := by
    have he := measurePreserving_eval (fun _ : I => μ) i
    have hM : AEStronglyMeasurable (f i) (ν.map (fun x => x i)) := by
      rw [he.map_eq]
      exact (hL i).aestronglyMeasurable
    have h := integral_map he.aemeasurable hM
    rw [he.map_eq,hm i] at h
    exact h.symm
  have hLp (i : I) : MemLp (fun x : I → Ω => f i (x i)) 2 ν :=
    (hL i).comp_measurePreserving (measurePreserving_eval (fun _ : I => μ) i)
  have hg : MemLp g 2 ν := memLp_finsetSum _ (fun i _ => hLp i)
  have hMean : (∫ x, g x ∂ν) = 0 := by
    unfold g
    rw [integral_finsetSum _ (fun i _ => (hLp i).integrable (by norm_num))]
    simp only [hInt,Finset.sum_const_zero]
  have h := variance_sum_pi (fun i => hL i)
  rw [show (∑ i, fun ω : I → Ω => f i (ω i)) = g by funext x; simp [g,Finset.sum_apply]] at h
  rw [variance_of_integral_eq_zero hg.aemeasurable hMean] at h
  have hVar (i : I) := variance_of_integral_eq_zero (hL i).aemeasurable (hm i)
  simp only [hVar] at h
  exact h

theorem gaussian_centered_activation_square {J : Type*} [Fintype J]
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hB : ∀ u, |φ u| ≤ 1)
    (a : J → ℝ) (b : ℝ) :
    let μ := isotropic (I := J) 1
    let f := fun g => φ (b+rowLinear a g)
    let r := fun g => f g-(∫ g', f g' ∂μ)
    MemLp r 2 μ ∧ (∫ g,r g ∂μ) = 0 ∧
      (∫ g, (r g)^2 ∂μ) ≤ squareEnergy a := by
  intro μ f r
  have hf : Measurable f := by
    unfold f rowLinear
    exact hφ.continuous.measurable.comp (measurable_const.add
      (Finset.measurable_sum _ (fun j _ => (measurable_pi_apply j).const_mul _)))
  have hF (g : J → ℝ) : |f g| ≤ 1 := hB _
  have hL : MemLp f 2 μ := by
    apply (memLp_const (1:ℝ)).mono' hf.aestronglyMeasurable
    exact ae_of_all _ (fun g => by simpa only [Real.norm_eq_abs] using hF g)
  have hI := hL.integrable (by norm_num)
  have hr : MemLp r 2 μ := hL.sub (memLp_const _)
  refine ⟨hr,?_,?_⟩
  · have h := integral_sub hI (integrable_const (∫ g,f g ∂μ))
    change (∫ g,r g ∂μ) = _ at h
    rw [h,integral_const,probReal_univ,one_smul,sub_self]
  · let c := φ b
    let F := fun g => f g-c
    have hFL : MemLp F 2 μ := hL.sub (memLp_const _)
    have hV : (∫ g,r g^2 ∂μ) ≤ ∫ g,F g^2 ∂μ := by
      have he := variance_sub_const hL.aestronglyMeasurable c
      change variance F μ = variance f μ at he
      rw [variance_eq_integral hL.aemeasurable,variance_eq_sub hFL] at he
      change (∫ g, (F g)^2 ∂μ)-(∫ g, F g ∂μ)^2 = ∫ g,(r g)^2 ∂μ at he
      rw [← he]
      exact sub_le_self _ (sq_nonneg _)
    refine hV.trans ?_
    have hA : Integrable (fun g => (rowLinear a g)^2) μ :=
      (rowLinear_memLp a 2 (by norm_num)).integrable_sq
    have h := integral_mono hFL.integrable_sq hA (fun g => by
      have h := hφ.dist_le_mul (b+rowLinear a g) b
      rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,add_sub_cancel_left] at h
      have hs := pow_le_pow_left₀ (abs_nonneg _) h 2
      simpa only [sq_abs] using hs)
    exact h.trans_eq (rowLinear_square_integral a)

end
end NeuralGeneralization.Agnostic
