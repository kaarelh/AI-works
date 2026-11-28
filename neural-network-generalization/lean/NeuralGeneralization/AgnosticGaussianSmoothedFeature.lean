import Mathlib.Probability.Distributions.Gaussian.Real
import NeuralGeneralization.TanhQuadraticRemainder
import NeuralGeneralization.AgnosticRawRisk
import NeuralGeneralization.Activation

/-! Gaussian-smoothed tanh and squared-tanh features. Their dependence on
variance remains Lipschitz down to zero. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory TanhDifferential
open ConcreteModel (tanh_lipschitzWith)
open scoped NNReal ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2800000

def gaussianSmoothedFeature (f : ℝ → ℝ) (m : ℝ) (v : ℝ≥0) : ℝ :=
  ∫ z, f (m+z) ∂gaussianReal 0 v

private theorem integrable_bounded_feature {X : Type*} [MeasurableSpace X]
    (μ : Measure X) [IsFiniteMeasure μ] (f : X → ℝ) (hf : Measurable f)
    {B : ℝ} (hB : ∀ x, |f x| ≤ B) : Integrable f μ :=
  (integrable_const B).mono' hf.aestronglyMeasurable
    (ae_of_all _ fun x => by rw [Real.norm_eq_abs]; exact hB x)

private theorem gaussian_smoothed_mean_step (f df : ℝ → ℝ) (hf : Measurable f)
    {B C : ℝ} (hB : ∀ x, |f x| ≤ B)
    (hRem : ∀ x y, |f (x+y)-f x-df x*y| ≤ C*y^2)
    (x : ℝ) (v : ℝ≥0) : |gaussianSmoothedFeature f x v-f x| ≤ C*v := by
  let μ := gaussianReal 0 v
  let F (z : ℝ) := f (x+z)
  let R (z : ℝ) := F z-f x-df x*z
  have hF := integrable_bounded_feature μ F (hf.comp (measurable_const.add measurable_id)) (fun z => hB _)
  have hGaussian : MemLp (fun z : ℝ => z) 2 μ := memLp_id_gaussianReal' 2 (by norm_num)
  have hZ := hGaussian.integrable (by norm_num)
  have hZ₂ := hGaussian.integrable_sq
  have hR : Integrable R μ := (hF.sub (integrable_const _)).sub (hZ.const_mul _)
  have hEq : (∫ z,R z ∂μ) = gaussianSmoothedFeature f x v-f x := by
    unfold R
    have h := integral_sub (hF.sub (integrable_const (f x))) (hZ.const_mul (df x))
    change (∫ z, F z-f x-df x*z ∂μ) = (∫ z,F z-f x ∂μ)-(∫ z,df x*z ∂μ) at h
    rw [h, integral_sub hF (integrable_const _),integral_const,probReal_univ,one_smul,
      integral_const_mul,integral_id_gaussianReal,mul_zero,sub_zero]
    rfl
  have hE₂ : (∫ z : ℝ, z^2 ∂μ) = v := by
    have h := variance_id_gaussianReal (μ := 0) (v := v)
    rw [variance_of_integral_eq_zero measurable_id.aemeasurable integral_id_gaussianReal] at h
    exact h
  rw [← hEq]
  refine abs_integral_le_integral_abs.trans ?_
  have hA := integral_mono hR.abs (hZ₂.const_mul C) (fun z => hRem x z)
  rw [integral_const_mul,hE₂] at hA
  exact hA

theorem gaussian_smoothed_feature_lipschitz (f df : ℝ → ℝ)
    {B L C : ℝ} (hf : Measurable f) (hB : ∀ x, |f x| ≤ B)
    (hLip : ∀ x y, |f x-f y| ≤ L*|x-y|)
    (hRem : ∀ x y, |f (x+y)-f x-df x*y| ≤ C*y^2)
    (m m' : ℝ) (v v' : ℝ≥0) :
    |gaussianSmoothedFeature f m v-gaussianSmoothedFeature f m' v'| ≤
      L*|m-m'|+C*|(v:ℝ)-(v':ℝ)| := by
  have hMean (x y : ℝ) (u : ℝ≥0) :
      |gaussianSmoothedFeature f x u-gaussianSmoothedFeature f y u| ≤ L*|x-y| := by
    have hI (m : ℝ) := integrable_bounded_feature (gaussianReal 0 u) (fun z => f (m+z))
      (hf.comp (measurable_const.add measurable_id)) (fun z => hB _)
    unfold gaussianSmoothedFeature
    rw [← integral_sub (hI x) (hI y)]
    apply abs_integral_le_integral_abs.trans
    apply (integral_mono ((hI x).sub (hI y)).abs (integrable_const (L*|x-y|)) (fun z => ?_)).trans_eq (by simp)
    have h := hLip (x+z) (y+z)
    rwa [show x+z-(y+z) = x-y by ring] at h
  have hComp (x : ℝ) (u w : ℝ≥0) :
      |gaussianSmoothedFeature f x (u+w)-gaussianSmoothedFeature f x u| ≤ C*w := by
    let μ := gaussianReal 0 u
    let ν := gaussianReal 0 w
    let F (z : ℝ × ℝ) := f (x+(z.1+z.2))
    have hF := integrable_bounded_feature (μ.prod ν) F
      (hf.comp (measurable_const.add (measurable_fst.add measurable_snd))) (fun z => hB _)
    have hMap : (μ.prod ν).map (fun z => z.1+z.2) = gaussianReal 0 (u+w) := by
      change μ ∗ ν = _
      unfold μ ν
      rw [gaussianReal_conv_gaussianReal,zero_add]
    have hEq : gaussianSmoothedFeature f x (u+w) = ∫ z, gaussianSmoothedFeature f (x+z) w ∂μ := by
      unfold gaussianSmoothedFeature
      have hp : Measurable (fun z : ℝ × ℝ => z.1+z.2) := measurable_fst.add measurable_snd
      have hm : Measurable (fun z : ℝ => f (x+z)) := hf.comp (measurable_const.add measurable_id)
      rw [← hMap,integral_map hp.aemeasurable hm.aestronglyMeasurable]
      change (∫ z, F z ∂μ.prod ν) = _
      rw [integral_prod _ hF]
      simp_rw [F,ν,add_assoc]
    have hI := integrable_bounded_feature μ (fun z => f (x+z))
      (hf.comp (measurable_const.add measurable_id)) (fun z => hB _)
    have hII : Integrable (fun z => gaussianSmoothedFeature f (x+z) w) μ := by
      have he (z : ℝ) : gaussianSmoothedFeature f (x+z) w = ∫ y, F (z,y) ∂ν := by
        simp only [gaussianSmoothedFeature,F,ν,← add_assoc]
      simp_rw [he]
      exact hF.integral_prod_left
    rw [hEq,show gaussianSmoothedFeature f x u = (∫ z, f (x+z) ∂μ) by rfl,← integral_sub hII hI]
    apply abs_integral_le_integral_abs.trans
    apply (integral_mono (hII.sub hI).abs (integrable_const (C*(w:ℝ))) (fun z => ?_)).trans_eq (by simp)
    exact gaussian_smoothed_mean_step f df hf hB hRem (x+z) w
  have hVariance (x : ℝ) (u w : ℝ≥0) :
      |gaussianSmoothedFeature f x u-gaussianSmoothedFeature f x w| ≤ C*|(u:ℝ)-(w:ℝ)| := by
    rcases le_total w u with h | h
    · obtain ⟨r,hr⟩ := exists_add_of_le h
      rw [hr,NNReal.coe_add,add_sub_cancel_left,abs_of_nonneg r.coe_nonneg]
      exact hComp x w r
    · obtain ⟨r,hr⟩ := exists_add_of_le h
      rw [abs_sub_comm,hr,NNReal.coe_add,show (u:ℝ)-((u:ℝ)+r) = -(r:ℝ) by ring,
        abs_neg,abs_of_nonneg r.coe_nonneg]
      exact hComp x u r
  exact (abs_sub_le _ (gaussianSmoothedFeature f m' v) _).trans (add_le_add (hMean m m' v) (hVariance m' v v'))

theorem gaussian_tanh_mean_lipschitz (m m' : ℝ) (v v' : ℝ≥0) :
    |gaussianSmoothedFeature Real.tanh m v-gaussianSmoothedFeature Real.tanh m' v'| ≤
      |m-m'|+|(v:ℝ)-(v':ℝ)|/2 := by
  have h := gaussian_smoothed_feature_lipschitz Real.tanh tanhFirst tanh_lipschitzWith.continuous.measurable
    (fun x => (Real.abs_tanh_lt_one x).le)
    (L := 1) (C := 1/2) (fun x y => by
      have h := tanh_lipschitzWith.dist_le_mul x y
      simpa only [Real.dist_eq,NNReal.coe_one,one_mul] using h)
    (fun x y => (quadratic_remainder x y).trans_eq (by ring)) m m' v v'
  simpa only [one_mul,div_eq_mul_inv,mul_comm ((2:ℝ)⁻¹)] using h

theorem gaussian_tanh_square_lipschitz (m m' : ℝ) (v v' : ℝ≥0) :
    |gaussianSmoothedFeature (fun x => (Real.tanh x)^2) m v-
      gaussianSmoothedFeature (fun x => (Real.tanh x)^2) m' v'| ≤
      2*|m-m'|+2*|(v:ℝ)-(v':ℝ)| := by
  have hOne (x : ℝ) : |Real.tanh x| ≤ 1 := (Real.abs_tanh_lt_one _).le
  have hDiff (x y : ℝ) : |Real.tanh x-Real.tanh y| ≤ |x-y| := by
    have h := tanh_lipschitzWith.dist_le_mul x y
    simpa only [Real.dist_eq,NNReal.coe_one,one_mul] using h
  apply gaussian_smoothed_feature_lipschitz _ (fun x => 2*Real.tanh x*tanhFirst x)
    (B := 1) (tanh_lipschitzWith.continuous.measurable.pow_const 2) _ _ _ m m' v v'
  · intro x
    rw [abs_pow]
    exact (pow_le_pow_left₀ (abs_nonneg _) (hOne x) 2).trans_eq (by norm_num)
  · intro x y
    rw [sq_sub_sq,abs_mul]
    have h := (abs_add_le (Real.tanh x) (Real.tanh y)).trans
      (show |Real.tanh x|+|Real.tanh y| ≤ 2 by linarith only [hOne x,hOne y])
    exact mul_le_mul h (hDiff x y) (abs_nonneg _) (by norm_num : (0:ℝ) ≤ 2)
  · intro x y
    let r := Real.tanh (x+y)-Real.tanh x-tanhFirst x*y
    have hr : |r| ≤ y^2/2 := quadratic_remainder x y
    have h : (Real.tanh (x+y)-Real.tanh x)^2 ≤ y^2 := by
      have hh := pow_le_pow_left₀ (abs_nonneg _) (hDiff (x+y) x) 2
      simpa only [sq_abs,add_sub_cancel_left] using hh
    rw [show Real.tanh (x+y)^2-Real.tanh x^2-(2*Real.tanh x*tanhFirst x)*y =
      (2*Real.tanh x)*r+(Real.tanh (x+y)-Real.tanh x)^2 by unfold r; ring]
    apply (abs_add_le _ _).trans
    rw [abs_mul,abs_mul,abs_of_nonneg (show 0 ≤ (2:ℝ) by norm_num),
      abs_of_nonneg (sq_nonneg (Real.tanh (x+y)-Real.tanh x))]
    have hP := mul_le_mul (hOne x) hr (abs_nonneg r) zero_le_one
    nlinarith only [hP,h]

theorem gaussian_tanh_smoothed_ranges (m : ℝ) (v : ℝ≥0) :
    let ψ := gaussianSmoothedFeature Real.tanh m v
    let χ := gaussianSmoothedFeature (fun x => (Real.tanh x)^2) m v
    |ψ| ≤ 1 ∧ ψ^2 ≤ χ ∧ χ ≤ 1 := by
  intro ψ χ
  let μ := gaussianReal 0 v
  let f (z : ℝ) := Real.tanh (m+z)
  have hf : Measurable f := tanh_lipschitzWith.continuous.measurable.comp (measurable_const.add measurable_id)
  have hU (z : ℝ) : |f z| ≤ 1 := (Real.abs_tanh_lt_one _).le
  have hL (z : ℝ) : (f z)^2 ≤ 1 := by
    simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hU z) 2
  have hI := integrable_bounded_feature μ f hf hU
  have hI₂ := integrable_bounded_feature μ (fun z => (f z)^2) (hf.pow_const 2)
    (fun z => by rw [abs_of_nonneg (sq_nonneg _)]; exact hL z)
  refine ⟨?_,sq_integral_le_integral_sq μ f hI hI₂,?_⟩
  · exact abs_integral_le_integral_abs.trans ((integral_mono hI.abs (integrable_const 1) hU).trans_eq (by simp))
  · exact (integral_mono hI₂ (integrable_const 1) hL).trans_eq (by simp)

theorem gaussian_tanh_smoothed_mean_lipschitzWith :
    LipschitzWith 2 (fun p : ℝ × ℝ≥0 => gaussianSmoothedFeature Real.tanh p.1 p.2) := by
  apply LipschitzWith.of_dist_le_mul
  intro x y
  have h := gaussian_tanh_mean_lipschitz x.1 y.1 x.2 y.2
  rw [Real.dist_eq,Prod.dist_eq,Real.dist_eq,NNReal.dist_eq]
  change _ ≤ (2:ℝ)*max |x.1-y.1| |(x.2:ℝ)-(y.2:ℝ)|
  have h₁ := le_max_left |x.1-y.1| |(x.2:ℝ)-(y.2:ℝ)|
  have h₂ := le_max_right |x.1-y.1| |(x.2:ℝ)-(y.2:ℝ)|
  linarith only [h,h₁,h₂,abs_nonneg (x.1-y.1)]

theorem gaussian_tanh_smoothed_square_lipschitzWith :
    LipschitzWith 4 (fun p : ℝ × ℝ≥0 => gaussianSmoothedFeature (fun x => (Real.tanh x)^2) p.1 p.2) := by
  apply LipschitzWith.of_dist_le_mul
  intro x y
  have h := gaussian_tanh_square_lipschitz x.1 y.1 x.2 y.2
  rw [Real.dist_eq,Prod.dist_eq,Real.dist_eq,NNReal.dist_eq]
  change _ ≤ (4:ℝ)*max |x.1-y.1| |(x.2:ℝ)-(y.2:ℝ)|
  have h₁ := le_max_left |x.1-y.1| |(x.2:ℝ)-(y.2:ℝ)|
  have h₂ := le_max_right |x.1-y.1| |(x.2:ℝ)-(y.2:ℝ)|
  linarith only [h,h₁,h₂]

theorem gaussian_smoothed_feature_zero (f : ℝ → ℝ) (m : ℝ) :
    gaussianSmoothedFeature f m 0 = f m := by
  simp [gaussianSmoothedFeature,gaussianReal_zero_var]

end
end NeuralGeneralization.Agnostic
