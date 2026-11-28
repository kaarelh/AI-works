import NeuralGeneralization.AgnosticGaussianResidualFeature
import NeuralGeneralization.AgnosticGaussianMeanTail

/-! Conditional Gaussian concentration for a fixed vector of residual
feature coefficients. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 2800000
set_option backward.isDefEq.respectTransparency false

variable {I J X : Type*} [Fintype I] [Fintype J] [MeasurableSpace X]

theorem sqrt_integral_sq_triangle {Y : Type*} [MeasurableSpace Y] (ξ : Measure Y)
    [IsProbabilityMeasure ξ] (f g : Y → ℝ) (hf : MemLp f 2 ξ) (hg : MemLp g 2 ξ) :
    Real.sqrt (∫ x, (f x+g x)^2 ∂ξ) ≤
      Real.sqrt (∫ x, (f x)^2 ∂ξ)+Real.sqrt (∫ x, (g x)^2 ∂ξ) := by
  apply (Real.sqrt_le_sqrt (integral_sq_add_le ξ f g hf hg)).trans_eq
  rw [Real.sqrt_sq (by positivity)]

theorem sqrt_integral_sq_reverse_triangle {Y : Type*} [MeasurableSpace Y] (ξ : Measure Y)
    [IsProbabilityMeasure ξ] (f g : Y → ℝ) (hf : MemLp f 2 ξ) (hg : MemLp g 2 ξ) :
    |Real.sqrt (∫ x, (f x)^2 ∂ξ)-Real.sqrt (∫ x, (g x)^2 ∂ξ)| ≤
      Real.sqrt (∫ x, (f x-g x)^2 ∂ξ) := by
  have h₁ := sqrt_integral_sq_triangle ξ g (fun x => f x-g x) hg (hf.sub hg)
  have h₂ := sqrt_integral_sq_triangle ξ f (fun x => g x-f x) hf (hg.sub hf)
  simp only [add_sub_cancel] at h₁ h₂
  rw [show (fun x => (g x-f x)^2) = fun x => (f x-g x)^2 by funext x; ring] at h₂
  exact abs_le.mpr ⟨by linarith only [h₂],by linarith only [h₁]⟩

def gaussianResidualNorm (ξ : Measure X) (φ : ℝ → ℝ) (A : X → J → ℝ) (b : I → X → ℝ)
    (g : I × J → ℝ) (c : I → ℝ) : ℝ :=
  Real.sqrt (∫ x, (gaussianResidualSum φ A b g c x)^2 ∂ξ)

theorem gaussianResidualNorm_measurable (ξ : Measure X) [IsProbabilityMeasure ξ]
    (φ : ℝ → ℝ) (hφ : Measurable φ) (A : X → J → ℝ) (hA : ∀ j, Measurable (fun x => A x j))
    (b : I → X → ℝ) (hb : ∀ i, Measurable (b i)) (c : I → ℝ) :
    Measurable (fun g => gaussianResidualNorm ξ φ A b g c) := by
  have hf := gaussianResidualSum_measurable φ hφ A hA b hb c
  exact Real.continuous_sqrt.measurable.comp ((hf.pow_const 2).stronglyMeasurable.integral_prod_right'.measurable)

theorem gaussian_residual_norm_fixed_tail (ξ : Measure X) [IsProbabilityMeasure ξ]
    (hN : 0 < Fintype.card I)
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hBound : ∀ v, |φ v| ≤ 1)
    (A : X → J → ℝ) (hA : ∀ j, Measurable (fun x => A x j))
    (b : I → X → ℝ) (hb : ∀ i, Measurable (b i))
    {τ a : ℝ} (hτ : 0 ≤ τ) (ha : 0 < a)
    (hQ : ∀ x, squareEnergy (A x) ≤ τ^2)
    (hV : ∀ v : J → ℝ, (∫ x, (rowLinear (A x) v)^2 ∂ξ) ≤ a^2*squareEnergy v)
    (c : I → ℝ) (hc : squareEnergy c ≤ 1) {t : ℝ} (ht : 0 ≤ t) :
    (isotropic 1).real {g | 2*τ/Real.sqrt (Fintype.card I)+t < gaussianResidualNorm ξ φ A b g c} ≤
      2*Real.exp (-((Fintype.card I:ℝ)*t^2)/(4*a^2)) := by
  let μ := isotropic (I := I × J) 1
  let N := (Fintype.card I:ℝ)
  let F (g : I × J → ℝ) := gaussianResidualNorm ξ φ A b g c
  let f (g : I × J → ℝ) (x : X) := gaussianResidualSum φ A b g c x
  let B := 2*(∑ i, |c i|)/Real.sqrt N
  let m := τ/Real.sqrt N
  let s := a/Real.sqrt N
  have hN₀ : 0 < N := Nat.cast_pos.mpr hN
  have hs : 0 < s := by unfold s; positivity
  have hm : 0 ≤ m := by unfold m; positivity
  have hB : 0 ≤ B := by unfold B; positivity
  have hf : Measurable (fun p : (I × J → ℝ) × X => f p.1 p.2) :=
    gaussianResidualSum_measurable φ hφ.continuous.measurable A hA b hb c
  have hF : Measurable F := gaussianResidualNorm_measurable ξ φ hφ.continuous.measurable A hA b hb c
  have hf₀ (g : I × J → ℝ) (x : X) : |f g x| ≤ B := gaussianResidualSum_abs_le φ hBound A b g c x
  have hf₂ (g : I × J → ℝ) (x : X) : (f g x)^2 ≤ B^2 := by
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hf₀ g x) 2
  have hJoint : Integrable (fun p : (I × J → ℝ) × X => (f p.1 p.2)^2) (μ.prod ξ) := by
    apply (integrable_const (B^2)).mono' (hf.pow_const _).aestronglyMeasurable
    exact ae_of_all _ (fun p => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hf₂ p.1 p.2)
  have hL (g : I × J → ℝ) : MemLp (f g) 2 ξ :=
    gaussianResidualSum_memLp ξ φ hφ.continuous.measurable hBound A hA b hb g c
  have hSq (g : I × J → ℝ) : (F g)^2 = ∫ x, (f g x)^2 ∂ξ :=
    Real.sq_sqrt (integral_nonneg fun _ => sq_nonneg _)
  have hFI₂ : Integrable (fun g => (F g)^2) μ := by simp_rw [hSq]; exact hJoint.integral_prod_left
  have hFV (g : I × J → ℝ) : 0 ≤ F g := Real.sqrt_nonneg _
  have hFI : Integrable F μ := by
    apply (hFI₂.add (integrable_const (1:ℝ))).mono' hF.aestronglyMeasurable
    exact ae_of_all _ (fun g => by
      rw [Real.norm_of_nonneg (hFV g)]
      change F g ≤ (F g)^2+1
      nlinarith only [sq_nonneg (F g-1)])
  have hMean : (∫ g,F g ∂μ) ≤ m := by
    apply (sq_le_sq₀ (integral_nonneg hFV) hm).mp
    apply (sq_integral_le_integral_sq μ F hFI hFI₂).trans
    simp_rw [hSq]
    rw [integral_integral_swap hJoint]
    have hPt (x : X) : (∫ g,(f g x)^2 ∂μ) ≤ τ^2/N := by
      have h := gaussian_residual_sum_point_second_moment φ hφ hBound A b c x
      exact h.trans (div_le_div_of_nonneg_right
        ((mul_le_mul hc (hQ x) (squareEnergy_nonneg _) zero_le_one).trans_eq (one_mul _)) hN₀.le)
    have h := integral_mono hJoint.integral_prod_right (integrable_const (τ^2/N)) hPt
    unfold m
    rw [div_pow,Real.sq_sqrt hN₀.le]
    simpa only [integral_const,probReal_univ,one_smul] using h
  have hVI (v : J → ℝ) : Integrable (fun x => (rowLinear (A x) v)^2) ξ := by
    have hm : Measurable (fun x => (rowLinear (A x) v)^2) := by
      unfold rowLinear
      exact (Finset.measurable_sum _ (fun j _ => (hA j).mul_const _)).pow_const _
    apply (integrable_const (τ^2*squareEnergy v)).mono' hm.aestronglyMeasurable
    exact ae_of_all _ fun x => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      exact (Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (A x) v).trans
        (mul_le_mul_of_nonneg_right (hQ x) (squareEnergy_nonneg _))
  have hLip (g g' : I × J → ℝ) : (F g-F g')^2 ≤ s^2*(∑ i, (g i-g' i)^2) := by
    have h := sqrt_integral_sq_reverse_triangle ξ (f g) (f g') (hL g) (hL g')
    have h' := pow_le_pow_left₀ (abs_nonneg _) h 2
    rw [sq_abs,Real.sq_sqrt (integral_nonneg fun _ => sq_nonneg _)] at h'
    apply h'.trans
    apply (gaussian_residual_sum_squared_norm_difference ξ φ hφ hBound A hA b hb hV hVI c g g').trans
    have hC := mul_le_mul_of_nonneg_left hc (sq_nonneg a)
    have he := mul_le_mul_of_nonneg_right hC
      (squareEnergy_nonneg (fun i => g i-g' i))
    unfold s
    rw [div_pow,Real.sq_sqrt hN₀.le]
    apply (div_le_div_of_nonneg_right he hN₀.le).trans_eq
    simp only [mul_one,squareEnergy]
    ring
  have h := gaussian_product_nonnegative_mean_tail F hF hFV hFI hm hs hMean hLip ht
  change μ.real {g | 2*τ/Real.sqrt N+t < F g} ≤ _
  rw [show 2*τ/Real.sqrt N = 2*m by unfold m; ring]
  apply h.trans_eq
  congr 1
  congr 1
  unfold s
  rw [div_pow,Real.sq_sqrt hN₀.le]
  field_simp
  ring

end
end NeuralGeneralization.Agnostic
