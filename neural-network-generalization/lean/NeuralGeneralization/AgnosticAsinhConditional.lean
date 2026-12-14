import NeuralGeneralization.AgnosticAsinhWidthTheorem
import NeuralGeneralization.AgnosticBoundedReadoutNoise
import Mathlib.Probability.Kernel.Disintegration.StandardBorel

/-! Convert the conditional noise assumption of the sinh-normal
width theorem into its marginal exponential-square hypothesis. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous
open scoped ProbabilityTheory

noncomputable section

def asinhNoiseScale (s : ℝ) : ℝ := Real.sqrt (16*(1+s))

def ConditionalResidualMGF {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (m : X → ℝ) (s : ℝ) : Prop :=
  ∀ᵐ x ∂D.fst, ∀ t : ℝ,
    Integrable (fun y => Real.exp (t*(y-m x))) (D.condKernel x) ∧
    (∫ y, Real.exp (t*(y-m x)) ∂D.condKernel x) ≤ Real.exp (s*t^2/2)

theorem conditional_residual_label_moment {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] {m : X → ℝ} {s : ℝ}
    (hs : 0 ≤ s) (hm : ∀ᵐ x ∂D.fst, |m x| ≤ 1) (hnoise : ConditionalResidualMGF D m s) :
    let K := asinhNoiseScale s
    Integrable (fun z => Real.exp (z.2^2/K^2)) D ∧ (∫ z,Real.exp (z.2^2/K^2) ∂D) ≤ 2 := by
  intro K
  let a := 4/K^2
  have hK : 0 < K := Real.sqrt_pos.mpr (by positivity)
  have hK₂ : K^2 = 16*(1+s) := Real.sq_sqrt (by positivity)
  have ha : 0 ≤ a := by unfold a; positivity
  have hA : 2*a*s ≤ 1/2 := by
    unfold a
    rw [hK₂]
    have h : 0 < 16*(1+s) := by positivity
    field_simp
    linarith
  let F (z : X × ℝ) := Real.exp (z.2^2/K^2)
  have hF : Measurable F := Real.measurable_exp.comp ((measurable_snd.pow_const 2).div_const _)
  have hCond : ∀ᵐ x ∂D.fst, Integrable (fun y => F (x,y)) (D.condKernel x) ∧
      (∫ y,F (x,y) ∂D.condKernel x) ≤ 2 := by
    filter_upwards [hm,hnoise] with x hx hn
    let μ := D.condKernel x
    let g := fun y : ℝ => y-m x
    have hg : Measurable g := measurable_id.sub_const _
    let μ' := μ.map g
    letI : IsProbabilityMeasure μ' := Measure.isProbabilityMeasure_map hg.aemeasurable
    have hmgf (t : ℝ) : Integrable (fun y => Real.exp (t*y)) μ' ∧
        (∫ y,Real.exp (t*y) ∂μ') ≤ Real.exp (s*t^2/2) := by
      have hMe : AEStronglyMeasurable (fun y : ℝ => Real.exp (t*y)) μ' := (Real.measurable_exp.comp (measurable_id.const_mul t)).aestronglyMeasurable
      exact ⟨(integrable_map_measure hMe hg.aemeasurable).2 (hn t).1,
        (integral_map hg.aemeasurable hMe).trans_le (hn t).2⟩
    obtain ⟨hI,hB⟩ := subgaussian_exp_square_of_mgf μ' hs ha hA hmgf
    have hMe : AEStronglyMeasurable (fun y : ℝ => Real.exp (a*y^2)) μ' := (Real.measurable_exp.comp ((measurable_id.pow_const 2).const_mul a)).aestronglyMeasurable
    let G (y : ℝ) := Real.exp (a*(g y)^2)
    have hGI : Integrable G μ := (integrable_map_measure hMe hg.aemeasurable).1 hI
    have hGB : (∫ y,G y ∂μ) ≤ 2 := (integral_map hg.aemeasurable hMe).symm.trans_le hB
    have hmb : (m x)^2 ≤ 1 := by simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hx 2
    have hSmall : a*(m x)^2 ≤ 1/2 := by
      apply (mul_le_mul_of_nonneg_left hmb ha).trans
      rw [mul_one]
      exact (div_le_iff₀ (sq_pos_of_pos hK)).2 (by rw [hK₂]; linarith only [hs])
    have he := Real.exp_bound_div_one_sub_of_interval (x := 1/2) (by norm_num) (by norm_num)
    have hmExp : Real.exp (a*(m x)^2) ≤ 2 := (Real.exp_le_exp.mpr hSmall).trans (by norm_num at he ⊢; exact he)
    have hPt (y : ℝ) : F (x,y) ≤ (1/2:ℝ)*(2+G y) := by
      have hc := convexOn_exp.2 (mem_univ (a*(m x)^2)) (mem_univ (a*(g y)^2))
        (by norm_num : (0:ℝ) ≤ 1/2) (by norm_num : (0:ℝ) ≤ 1/2) (by norm_num)
      simp only [smul_eq_mul] at hc
      have hAlg : y^2/K^2 ≤ 1/2*(a*(m x)^2)+1/2*(a*(g y)^2) := by
        unfold a g
        field_simp
        nlinarith only [sq_nonneg (y-2*m x)]
      exact (Real.exp_le_exp.mpr hAlg).trans (hc.trans (by unfold G; linarith only [hmExp]))
    have hDom : Integrable (fun y => (1/2:ℝ)*(2+G y)) μ := ((integrable_const 2).add hGI).const_mul _
    have hFI : Integrable (fun y => F (x,y)) μ := hDom.mono'
      (hF.comp (measurable_const.prodMk measurable_id)).aestronglyMeasurable
      (ae_of_all _ fun y => by rw [Real.norm_of_nonneg (Real.exp_nonneg _)]; exact hPt y)
    refine ⟨hFI,(integral_mono hFI hDom hPt).trans ?_⟩
    rw [integral_const_mul,integral_add (integrable_const 2) hGI,integral_const,probReal_univ,one_smul]
    linarith only [hGB]
  have hOuter : Integrable (fun x => ∫ y,‖F (x,y)‖ ∂D.condKernel x) D.fst := by
    apply (integrable_const 2).mono' hF.stronglyMeasurable.norm.integral_kernel_prod_right'.aestronglyMeasurable
    filter_upwards [hCond] with x hx
    simpa only [Real.norm_of_nonneg (Real.exp_nonneg _),
      Real.norm_of_nonneg (integral_nonneg (fun _ => Real.exp_nonneg _)), F] using hx.2
  have hI := (Measure.integrable_compProd_iff hF.aestronglyMeasurable).2 ⟨hCond.mono fun _ h => h.1,hOuter⟩
  have hE : (∫ z,F z ∂D.fst ⊗ₘ D.condKernel) ≤ 2 := by
    rw [Measure.integral_compProd hI]
    simpa using integral_mono_ae hI.integral_compProd (integrable_const 2) (hCond.mono fun _ h => h.2)
  rw [Measure.disintegrate D D.condKernel] at hI hE
  exact ⟨hI,hE⟩

theorem shared_asinh_boolean_width_oracle_conditional {ν a θ s : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hs : 0 ≤ s) :
    let K := asinhNoiseScale s
    ∃ C > (0:ℝ), ∀ {d m r H N n : ℕ}, 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        ∀ f₀ : RawInputCube d → ℝ, Measurable f₀ → RawConditionalMean D f₀ →
        (∀ᵐ x ∂D.fst, |f₀ x| ≤ 1) → ConditionalResidualMGF D f₀ s →
        (∀ᵐ v ∂D, ∃ x : Cube d, v.1 = booleanRawInput x) →
        RawAsinhWidthBound m r N H n ν a θ K C (
          rawSlabOracleResource d 0 (rawBooleanOracleWidth d m (r+1) n) (r+1) (H+1)
            (rawBooleanOraclePrecision n) 1 1 (rawWidthAccuracy n) 1) D := by
  intro K
  have hK : 0 < K := Real.sqrt_pos.mpr (by positivity)
  obtain ⟨C,hC,h⟩ := shared_asinh_boolean_width_oracle hν ha hθ hθ₁ hK
  refine ⟨C,hC,?_⟩
  intro d m r H N n hH hW D inst f₀ hf hMean hBound hNoise hX
  obtain ⟨hI,hM⟩ := conditional_residual_label_moment D hs hBound hNoise
  exact (h hH hW D hI hM hX).2 f₀ hf hMean hBound

theorem shared_asinh_density_width_oracle_conditional {ν a θ s : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hs : 0 ≤ s) :
    let K := asinhNoiseScale s
    ∃ C > (0:ℝ), ∀ {d m r H N n : ℕ}, 0 < d → ∀ {κ : ℝ},
      let ζ := rawWidthAccuracy n
      let J := rawDensityGridExponent d m (r+1) κ ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        ∀ f₀ : RawInputCube d → ℝ, Measurable f₀ → RawConditionalMean D f₀ →
        (∀ᵐ x ∂D.fst, |f₀ x| ≤ 1) → ConditionalResidualMGF D f₀ s →
        RawDensityAtMost (D.map Prod.fst) κ →
        RawAsinhWidthBound m r N H n ν a θ K C (
          rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ 1 ζ 1) D := by
  intro K
  have hK : 0 < K := Real.sqrt_pos.mpr (by positivity)
  obtain ⟨C,hC,h⟩ := shared_asinh_density_width_oracle hν ha hθ hθ₁ hK
  refine ⟨C,hC,?_⟩
  intro d m r H N n hd κ ζ J W hH hW D inst f₀ hf hMean hBound hNoise hX
  obtain ⟨hI,hM⟩ := conditional_residual_label_moment D hs hBound hNoise
  exact (h hd hH hW D hI hM hX).2 f₀ hf hMean hBound

theorem shared_asinh_slab_width_oracle_conditional {ν a θ s : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hs : 0 ≤ s) :
    let K := asinhNoiseScale s
    ∃ C > (0:ℝ), ∀ {d m r H N n : ℕ}, 0 < d → ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α → α ≤ 1 →
      let ζ := rawWidthAccuracy n
      let J := rawSlabGridExponent d m (r+1) κ α ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        ∀ f₀ : RawInputCube d → ℝ, Measurable f₀ → RawConditionalMean D f₀ →
        (∀ᵐ x ∂D.fst, |f₀ x| ≤ 1) → ConditionalResidualMGF D f₀ s →
        RawSlabRegular (D.map Prod.fst) κ α →
        RawAsinhWidthBound m r N H n ν a θ K C (
          rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α ζ 1) D := by
  intro K
  have hK : 0 < K := Real.sqrt_pos.mpr (by positivity)
  obtain ⟨C,hC,h⟩ := shared_asinh_slab_width_oracle hν ha hθ hθ₁ hK
  refine ⟨C,hC,?_⟩
  intro d m r H N n hd κ α hκ hα hα₁ ζ J W hH hW D inst f₀ hf hMean hBound hNoise hX
  obtain ⟨hI,hM⟩ := conditional_residual_label_moment D hs hBound hNoise
  exact (h hd hκ hα hα₁ hH hW D hI hM hX).2 f₀ hf hMean hBound

end
end NeuralGeneralization.Agnostic
