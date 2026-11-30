import NeuralGeneralization.AgnosticBoundedReadoutNoise
import NeuralGeneralization.AgnosticRawFixedTemperatureData

/-! The actual raw bounded-readout posterior has a fixed-temperature
expected-risk oracle under conditional sub-Gaussian noise. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped ENNReal ProbabilityTheory

noncomputable section
set_option maxHeartbeats 7000000
set_option backward.isDefEq.respectTransparency false

theorem bounded_prediction_noisy_update {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (D : Measure ℝ) [IsProbabilityMeasure D]
    (f : W → ℝ) (hf : Measurable f) (hF : ∀ᵐ w ∂μ, |f w| ≤ 2)
    {s T b : ℝ} (hs : 0 ≤ s) (hT : 1024*(1+s) ≤ T) (hb : |b| ≤ 1)
    (hY : Integrable (fun y : ℝ => y^2) D)
    (h : ∀ t : ℝ, Integrable (fun y => Real.exp (t*y)) D ∧
      (∫ y,Real.exp (t*y) ∂D) ≤ Real.exp (s*t^2/2)) :
    (∫ y,((∫ w,f w ∂μ)-(b+y))^2 ∂D) ≤
      ∫ y,(∫ w,(f w-(b+y))^2 ∂gibbs μ (fun w => (f w-(b+y))^2) T) ∂D := by
  let m := ∫ w,f w ∂μ
  let v := ∫ w,(f w-m)^2 ∂μ
  let A (y : ℝ) := (m-(b+y))^2
  let L (p : W × ℝ) := (f p.1-(b+p.2))^2
  let B (y : ℝ) := ∫ w,L (w,y) ∂gibbs μ (fun w => L (w,y)) T
  let P (y : ℝ) := boundedReadoutUpdatePenalty T (b+y)
  have hT₀ : 0 < T := (by positivity : 0 < 1024*(1+s)).trans_le hT
  have hL : Measurable L := ((hf.comp measurable_fst).sub (measurable_snd.const_add b)).pow_const 2
  have hm : |m| ≤ 2 := by
    have h := norm_integral_le_of_norm_le_const (μ := μ) (f := f) (C := 2)
      (hF.mono (fun _ hw => by simpa only [Real.norm_eq_abs] using hw))
    simpa only [Real.norm_eq_abs,probReal_univ,mul_one] using h
  have hBnd (a y : ℝ) (ha : |a| ≤ 2) : (a-(b+y))^2 ≤ 18+2*y^2 := by
    have he : |a-b| ≤ 3 := (abs_sub _ _).trans (by linarith only [ha,hb])
    have h := pow_le_pow_left₀ (abs_nonneg _) he 2
    rw [sq_abs] at h
    nlinarith only [h,sq_nonneg (a-b+y)]
  have hD : Integrable (fun y : ℝ => 18+2*y^2) D := (integrable_const (18:ℝ)).add (hY.const_mul 2)
  have hAI : Integrable A D := hD.mono' (by unfold A; fun_prop)
    (ae_of_all _ fun y => by
      change ‖(m-(b+y))^2‖ ≤ _
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      exact hBnd m y hm)
  have hBm : Measurable B := measurable_gibbs_integral μ hL (fun _ => sq_nonneg _) hL hT₀
  have hBI : Integrable B D := hD.mono' hBm.aestronglyMeasurable (ae_of_all _ fun y => by
    let π := gibbs μ (fun w => L (w,y)) T
    letI : IsProbabilityMeasure π := gibbs_probability μ
      (hL.comp (measurable_id.prodMk measurable_const)) (fun _ => sq_nonneg _) hT₀
    have hA : π ≪ μ := withDensity_absolutelyContinuous _ _
    have hπ : ∀ᵐ w ∂π, |f w| ≤ 2 := hA.ae_le hF
    have hp : ∀ᵐ w ∂π, ‖L (w,y)‖ ≤ 18+2*y^2 := hπ.mono (fun w hw => by
      change ‖(f w-(b+y))^2‖ ≤ _
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      exact hBnd _ _ hw)
    simpa only [probReal_univ,mul_one] using norm_integral_le_of_norm_le_const hp)
  obtain ⟨hPI,hP⟩ := bounded_readout_update_penalty_noise D hs hT hb h
  have hv : 0 ≤ v := integral_nonneg (fun _ => sq_nonneg _)
  have hJ : Integrable (fun y => (1-P y)*v) D := ((integrable_const (1:ℝ)).sub hPI).mul_const v
  have hc : (∫ y,A y+(1-P y)*v ∂D) ≤ ∫ y,B y ∂D := by
    apply integral_mono (hAI.add hJ) hBI
    intro y
    exact bounded_prediction_gibbs_update_variance μ f hf (by norm_num) hT₀ hF (b+y)
  rw [integral_add hAI hJ,integral_mul_const,integral_sub (integrable_const (1:ℝ)) hPI,
    integral_const,probReal_univ,one_smul] at hc
  exact (le_add_of_nonneg_right (mul_nonneg (sub_nonneg.mpr hP) hv)).trans hc

theorem bounded_prior_conditional_noise_update {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (μ : Measure W) [IsProbabilityMeasure μ] (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ] (f : W → X → ℝ)
    (hf : Measurable (fun wx : W × X => f wx.1 wx.2)) (hB : ∀ᵐ w ∂μ, ∀ x, |f w x| ≤ 2)
    {f₀ : X → ℝ} (hf₀ : Measurable f₀) (hF : ∀ x, |f₀ x| ≤ 1)
    {s T : ℝ} (hs : 0 ≤ s) (hT : 1024*(1+s) ≤ T) (hκ : RawConditionalSubGaussian P κ s) :
    let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
    (∫ z,((∫ w,f w z.1 ∂μ)-z.2)^2 ∂D) ≤
      ∫ z,(∫ w,(f w z.1-z.2)^2 ∂gibbs μ (fun w => (f w z.1-z.2)^2) T) ∂D := by
  intro D
  let hMe := raw_fixed_shift_label_measurable hf₀
  let μ' := P ⊗ₘ κ
  let L (wz : W × (X × ℝ)) := (f wz.1 wz.2.1-wz.2.2)^2
  let A (z : X × ℝ) := ((∫ w,f w z.1 ∂μ)-z.2)^2
  let B (z : X × ℝ) := ∫ w,L (w,z) ∂gibbs μ (fun w => L (w,z)) T
  have hT₀ : 0 < T := (by positivity : 0 < 1024*(1+s)).trans_le hT
  have hL : Measurable L := ((hf.comp (measurable_fst.prodMk
    (measurable_fst.comp measurable_snd))).sub (measurable_snd.comp measurable_snd)).pow_const 2
  have hAm : Measurable A := by
    have hm : Measurable (fun z : X × ℝ => ∫ w,f w z.1 ∂μ) :=
      (hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).stronglyMeasurable.integral_prod_left'.measurable
    exact (hm.sub measurable_snd).pow_const 2
  have hBm : Measurable B := measurable_gibbs_integral μ hL (fun _ => sq_nonneg _) hL hT₀
  change (∫ z,A z ∂D) ≤ ∫ z,B z ∂D
  rw [integral_map hMe.aemeasurable hAm.aestronglyMeasurable,
    integral_map hMe.aemeasurable hBm.aestronglyMeasurable]
  have hN := raw_conditional_noise_square_integrable P κ hκ
  have hV : Integrable (fun z : X × ℝ => 18+2*z.2^2) μ' := (integrable_const (18:ℝ)).add (hN.const_mul 2)
  have hBnd (a : ℝ) (z : X × ℝ) (ha : |a| ≤ 2) :
      (a-(rawFixedShiftLabel f₀ z).2)^2 ≤ 18+2*z.2^2 := by
    have h₃ : |a-f₀ z.1| ≤ 3 := (abs_sub a (f₀ z.1)).trans (by linarith only [ha,hF z.1])
    have h := pow_le_pow_left₀ (abs_nonneg _) h₃ 2
    rw [sq_abs] at h
    unfold rawFixedShiftLabel
    nlinarith only [h,sq_nonneg (a-f₀ z.1+z.2)]
  have hAI : Integrable (A ∘ rawFixedShiftLabel f₀) μ' := hV.mono' (hAm.comp hMe).aestronglyMeasurable
    (ae_of_all _ fun z => by
      have hm : |(∫ w,f w z.1 ∂μ)| ≤ 2 := by
        have hh : ∀ᵐ w ∂μ, ‖f w z.1‖ ≤ 2 :=
          hB.mono (fun w hw => by simpa only [Real.norm_eq_abs] using hw z.1)
        simpa only [Real.norm_eq_abs,probReal_univ,mul_one] using norm_integral_le_of_norm_le_const hh
      change ‖((∫ w,f w z.1 ∂μ)-(rawFixedShiftLabel f₀ z).2)^2‖ ≤ _
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      exact hBnd _ z hm)
  have hBI : Integrable (B ∘ rawFixedShiftLabel f₀) μ' := hV.mono' (hBm.comp hMe).aestronglyMeasurable
    (ae_of_all _ fun z => by
      let z' := rawFixedShiftLabel f₀ z
      let π := gibbs μ (fun w => L (w,z')) T
      letI : IsProbabilityMeasure π := gibbs_probability μ
        (hL.comp (measurable_id.prodMk measurable_const)) (fun _ => sq_nonneg _) hT₀
      have hA : π ≪ μ := withDensity_absolutelyContinuous _ _
      have hπ : ∀ᵐ w ∂π, ∀ x, |f w x| ≤ 2 := hA.ae_le hB
      have hp : ∀ᵐ w ∂π, ‖L (w,z')‖ ≤ 18+2*z.2^2 := hπ.mono (fun w hw => by
        change ‖(f w z.1-z'.2)^2‖ ≤ _
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        exact hBnd _ _ (hw z.1))
      change ‖∫ w,L (w,z') ∂π‖ ≤ _
      simpa only [probReal_univ,mul_one] using norm_integral_le_of_norm_le_const hp)
  change (∫ z,(A ∘ rawFixedShiftLabel f₀) z ∂μ') ≤ ∫ z,(B ∘ rawFixedShiftLabel f₀) z ∂μ'
  rw [Measure.integral_compProd hAI,Measure.integral_compProd hBI]
  apply integral_mono_ae hAI.integral_compProd hBI.integral_compProd
  have hYN := ((Measure.integrable_compProd_iff hN.aestronglyMeasurable).1 hN).1
  filter_upwards [hκ,hYN] with x hx hy
  exact bounded_prediction_noisy_update μ (κ x) (fun w => f w x)
    (hf.comp (measurable_id.prodMk measurable_const)) (hB.mono (fun w hw => hw x))
    hs hT (hF x) hy hx

theorem bounded_prior_conditional_expected_oracle {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (μ ρ : Measure W) [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    (P : Measure X) [IsProbabilityMeasure P] (κ : Kernel X ℝ) [IsMarkovKernel κ]
    (f : W → X → ℝ) (hf : Measurable (fun wx : W × X => f wx.1 wx.2))
    (hB : ∀ᵐ w ∂μ, ∀ x, |f w x| ≤ 2)
    {f₀ : X → ℝ} (hf₀ : Measurable f₀) (hF : ∀ x, |f₀ x| ≤ 1)
    {s T : ℝ} (hs : 0 ≤ s) (hT : 1024*(1+s) ≤ T) (hκ : RawConditionalSubGaussian P κ s)
    (hKL : klDiv ρ μ ≠ ∞) (n : ℕ) :
    let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
    (∫ S,risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n) ≤
      (∫ w,risk D (f w) ∂ρ)+T/(n+1)*(klDiv ρ μ).toReal := by
  intro D
  have hm := raw_fixed_shift_label_measurable hf₀
  letI : IsProbabilityMeasure D := Measure.isProbabilityMeasure_map hm.aemeasurable
  have hN := raw_conditional_noise_square_integrable P κ hκ
  have hY : Integrable (fun z : X × ℝ => z.2^2) D := by
    apply (integrable_map_measure (measurable_snd.pow_const 2).aestronglyMeasurable hm.aemeasurable).2
    apply ((integrable_const (2:ℝ)).add (hN.const_mul 2)).mono'
      ((measurable_snd.pow_const 2).comp hm).aestronglyMeasurable
    exact ae_of_all _ (fun z => by
      change ‖(f₀ z.1+z.2)^2‖ ≤ 2+2*z.2^2
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      have h := pow_le_pow_left₀ (abs_nonneg _) (hF z.1) 2
      rw [sq_abs,one_pow] at h
      nlinarith only [h,sq_nonneg (f₀ z.1-z.2)])
  have hT₀ : 0 < T := (by positivity : 0 < 1024*(1+s)).trans_le hT
  have h := bounded_prior_leave_one_out_integrated μ ρ D f hf (by norm_num) hT₀ hB hY hKL
    (fun _ => 0) (integrable_const _) (fun Q _ hQ => by
      simpa only [add_zero] using bounded_prior_conditional_noise_update Q P κ f hf hQ hf₀ hF hs hT hκ) n
  simpa only [integral_zero,add_zero] using h

end
end NeuralGeneralization.Agnostic
