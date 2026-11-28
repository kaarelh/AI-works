import NeuralGeneralization.AgnosticAllScaleTail
import NeuralGeneralization.AgnosticAdaptiveLearner

/-! The all-scale Gibbs and raw-mean certificate from a local
statistical inequality and width-uniform prior estimates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set InformationTheory
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 2900000

theorem all_scale_raw_certificate_at_cutoff {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (μ : Measure W) [IsProbabilityMeasure μ] (L K : W → ℝ)
    (hL : Measurable L) (hK : Measurable K)
    (hL0 : ∀ w, 0 ≤ L w) (hK0 : ∀ w, 0 ≤ K w)
    (hLI : Integrable L μ) (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (f : W → X → ℝ) (hf : Measurable (fun p : W × X => f p.1 p.2))
    (hF : ∀ w, Integrable (fun z : X × ℝ => (f w z.1-z.2)^2) D)
    {H n : ℕ} (hn : 0 < n) {R₀ V₀ ω l B_H b : ℝ} (hR₀ : 0 < R₀)
    (hω : 1 ≤ ω) (hl : 0 < l)
    (hExp : Integrable (fun w => Real.exp ((ω/32)*K w)) μ)
    (hMgf : Real.log (∫ w, Real.exp ((ω/32)*K w) ∂μ) ≤ ω*B_H)
    (hbCut : allScaleTailCutoff H n R₀ V₀ ≤ b) :
    let R := fun w => risk D (f w)
    let t := 2*l/ω
    let F := freeEnergy μ L t
    let π := gibbs μ L t
    let u := 2*F+l*b
    Integrable R μ → (∫ w, R w ∂μ) ≤ R₀ →
    Integrable (fun w => (R w)^2) μ → (∫ w, (R w)^2 ∂μ) ≤ V₀ →
    (∀ k ≥ 128, μ.real {w | k < K w} ≤ ((H:ℝ)+1)*Real.exp (-ω*k/16)) →
    (∀ w, L w+l*K w/16 ≤ u → R w ≤ L w+l*K w/16) →
    (∫ w, R w ∂π) ≤ F+2*B_H*l+((n:ℝ)^3)⁻¹ ∧
      risk D (rawMean π f) ≤ F+2*B_H*l+((n:ℝ)^3)⁻¹ := by
  intro R t F π u hRI hRM hRsq hV hTail hLocal
  have hω0 : 0 < ω := zero_lt_one.trans_le hω
  have ht : 0 < t := by unfold t; positivity
  have hR : Measurable R := adaptive_risk_measurable D f hf
  have hR0 (w : W) : 0 ≤ R w := integral_nonneg (fun _ => sq_nonneg _)
  have hKm : Integrable K μ := by
    apply (hExp.const_mul (32/ω)).mono' hK.aestronglyMeasurable
    refine ae_of_all _ fun w => ?_
    rw [Real.norm_of_nonneg (hK0 w)]
    have hv : (ω/32)*K w ≤ Real.exp ((ω/32)*K w) := by linarith only [Real.add_one_le_exp ((ω/32)*K w)]
    have h := mul_le_mul_of_nonneg_left hv (show 0 ≤ 32/ω by positivity)
    have he : (32/ω)*((ω/32)*K w) = K w := by field_simp
    rwa [he] at h
  letI : IsProbabilityMeasure π := gibbs_probability μ hL hL0 ht
  have hLπ : Integrable L π := integrable_gibbs μ hL hL0 ht hLI
  have hKπ : Integrable K π := integrable_gibbs μ hL hL0 ht hKm
  have hRπ : Integrable R π := integrable_gibbs μ hL hL0 ht hRI
  obtain ⟨hKL,hFE⟩ := freeEnergy_eq_gibbs μ hL hL0 hLI ht
  change F = (∫ w, L w ∂π)+t*(klDiv π μ).toReal at hFE
  have hEnt := entropy_lower_bound μ π (f := fun w => (ω/32)*K w) hKL
    (hKπ.const_mul _) hExp
  rw [integral_const_mul] at hEnt
  have hKcost : (l/16)*(∫ w, K w ∂π) ≤ 2*l/ω*(klDiv π μ).toReal+2*B_H*l := by
    have h := mul_le_mul_of_nonneg_left
      (show (ω/32)*(∫ w, K w ∂π) ≤ (klDiv π μ).toReal+ω*B_H by linarith only [hEnt,hMgf])
      (show 0 ≤ 2*l/ω by positivity)
    have h₁ : (2*l/ω)*(ω/32) = l/16 := by field_simp; ring
    have h₂ : (2*l/ω)*(ω*B_H) = 2*B_H*l := by field_simp
    rwa [← mul_assoc,h₁,mul_add,h₂] at h
  let G := {w | L w+l*K w/16 ≤ u}
  have hG : MeasurableSet G := measurableSet_le (hL.add ((hK.const_mul l).div_const 16)) measurable_const
  have hT := all_scale_joint_tail_at_cutoff μ L K R hL hK hR hL0 hR0 hn hR₀ hω hl hRI hRM hRsq hV hTail hbCut
  have hT' : (∫ w in Gᶜ, R w ∂π) ≤ ((n:ℝ)^3)⁻¹ := by
    simpa only [G,compl_setOf,not_le] using hT
  have h := all_scale_certificate π L K R G hG hLπ hKπ hRπ hl
    (ae_of_all _ hL0) (ae_of_all _ hK0) hLocal hT' hKcost hFE
  refine ⟨h,?_⟩
  let J (p : W × (X × ℝ)) := (f p.1 p.2.1-p.2.2)^2
  have hJ : Measurable J := (((hf.comp (measurable_fst.prodMk
    (measurable_fst.comp measurable_snd))).sub (measurable_snd.comp measurable_snd)).pow_const 2)
  have hJI : Integrable J (π.prod D) := by
    apply (integrable_prod_iff hJ.aestronglyMeasurable).mpr
    refine ⟨ae_of_all _ hF,?_⟩
    have he : (fun w => ∫ z, ‖J (w,z)‖ ∂D) = R := by
      funext w
      apply integral_congr_ae
      exact ae_of_all _ (fun z => Real.norm_of_nonneg (sq_nonneg _))
    rwa [he]
  exact (rawMean_le_expected_risk_joint π D f hf hJI).2.trans h

theorem all_scale_raw_certificate_from_local {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (μ : Measure W) [IsProbabilityMeasure μ] (L K : W → ℝ)
    (hL : Measurable L) (hK : Measurable K)
    (hL0 : ∀ w, 0 ≤ L w) (hK0 : ∀ w, 0 ≤ K w)
    (hLI : Integrable L μ) (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (f : W → X → ℝ) (hf : Measurable (fun p : W × X => f p.1 p.2))
    (hF : ∀ w, Integrable (fun z : X × ℝ => (f w z.1-z.2)^2) D)
    {H n : ℕ} (hn : 0 < n) {R₀ V₀ ω l B_H : ℝ} (hR₀ : 0 < R₀)
    (hω : 1 ≤ ω) (hl : 0 < l)
    (hExp : Integrable (fun w => Real.exp ((ω/32)*K w)) μ)
    (hMgf : Real.log (∫ w, Real.exp ((ω/32)*K w) ∂μ) ≤ ω*B_H) :
    let R := fun w => risk D (f w)
    let t := 2*l/ω
    let F := freeEnergy μ L t
    let π := gibbs μ L t
    let b := allScaleTailCutoff H n R₀ V₀
    let u := 2*F+l*b
    Integrable R μ → (∫ w, R w ∂μ) ≤ R₀ →
    Integrable (fun w => (R w)^2) μ → (∫ w, (R w)^2 ∂μ) ≤ V₀ →
    (∀ k ≥ 128, μ.real {w | k < K w} ≤ ((H:ℝ)+1)*Real.exp (-ω*k/16)) →
    (∀ w, L w+l*K w/16 ≤ u → R w ≤ L w+l*K w/16) →
    (∫ w, R w ∂π) ≤ F+2*B_H*l+((n:ℝ)^3)⁻¹ ∧
      risk D (rawMean π f) ≤ F+2*B_H*l+((n:ℝ)^3)⁻¹ :=
  all_scale_raw_certificate_at_cutoff μ L K hL hK hL0 hK0 hLI D f hf hF hn hR₀ hω hl hExp hMgf le_rfl

end
end NeuralGeneralization.Agnostic
