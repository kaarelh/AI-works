import NeuralGeneralization.AgnosticRawFixedTemperatureCenteredRisk

/-! Add the conditional mean back to the observed labels. The posterior
computed in centered coordinates equals the physical raw posterior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators ProbabilityTheory

noncomputable section
set_option maxHeartbeats 1500000
set_option backward.isDefEq.respectTransparency false

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

def rawFixedShiftLabel (f₀ : X → ℝ) (z : X × ℝ) : X × ℝ := (z.1,f₀ z.1+z.2)

theorem raw_fixed_shift_label_measurable {f₀ : X → ℝ} (hf₀ : Measurable f₀) :
    Measurable (rawFixedShiftLabel f₀) :=
  measurable_fst.prodMk ((hf₀.comp measurable_fst).add measurable_snd)

theorem raw_fixed_shift_label_iid (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {f₀ : X → ℝ} (hf₀ : Measurable f₀) (n : ℕ) :
    (iid D n).map (fun S : Fin n → X × ℝ => fun i => rawFixedShiftLabel f₀ (S i)) =
      iid (D.map (rawFixedShiftLabel f₀)) n := by
  unfold iid
  exact Measure.pi_map_pi (f := fun _ => rawFixedShiftLabel f₀)
    (fun _ => (raw_fixed_shift_label_measurable hf₀).aemeasurable)

omit [MeasurableSpace W] [MeasurableSpace X] in
theorem raw_fixed_sample_loss_shift (f : W → X → ℝ) (f₀ : X → ℝ)
    {n : ℕ} (S : Fin n → X × ℝ) (w : W) :
    rawSampleLoss f (fun i => rawFixedShiftLabel f₀ (S i)) w =
      rawSampleLoss (fun v x => f v x-f₀ x) S w := by
  unfold rawSampleLoss
  apply Finset.sum_congr rfl
  intro i _
  unfold rawFixedShiftLabel
  ring

theorem raw_fixed_risk_shift (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ]
    (hN : Integrable (fun z : X × ℝ => z.2^2) (P ⊗ₘ κ))
    (hCenter : ∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0)
    {f f₀ : X → ℝ} (hf : Measurable f) (hf₀ : Measurable f₀) {U : ℝ} (hU : 0 ≤ U)
    (hE : ∀ x, |f x-f₀ x| ≤ U) :
    let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
    risk D f = (∫ z,z.2^2 ∂(P ⊗ₘ κ))+∫ x,(f x-f₀ x)^2 ∂P := by
  intro D
  let e x := f x-f₀ x
  have he : Measurable e := hf.sub hf₀
  have hv : Measurable (fun x => (e x)^2) := he.pow_const 2
  obtain ⟨hC,hPop⟩ := raw_fixed_comparison_population_centered P κ hN hCenter he hv hU
    (ae_of_all _ fun _ => le_rfl) (ae_of_all _ fun x => by
      rw [← sq_abs (e x)]
      exact pow_le_pow_left₀ (abs_nonneg _) (hE x) _)
  have hS : Measurable (rawFixedShiftLabel f₀) := raw_fixed_shift_label_measurable hf₀
  have hJ : Measurable (fun z : X × ℝ => (f z.1-z.2)^2) :=
    ((hf.comp measurable_fst).sub measurable_snd).pow_const 2
  unfold risk D
  rw [integral_map hS.aemeasurable hJ.aestronglyMeasurable]
  have hEq (z : X × ℝ) : (f (rawFixedShiftLabel f₀ z).1-(rawFixedShiftLabel f₀ z).2)^2 =
      rawFixedComparisonLoss e (fun x => (e x)^2) z+z.2^2 := by
    unfold rawFixedShiftLabel rawFixedComparisonLoss e
    ring
  simp_rw [hEq]
  rw [integral_add hC hN,hPop,add_comm]

theorem raw_fixed_posterior_risk_shift (μ : Measure W) [IsProbabilityMeasure μ]
    (P : Measure X) [IsProbabilityMeasure P] (κ : Kernel X ℝ) [IsMarkovKernel κ]
    (hN : Integrable (fun z : X × ℝ => z.2^2) (P ⊗ₘ κ))
    (hCenter : ∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0)
    {f : W → X → ℝ} (hf : Measurable (fun z : W × X => f z.1 z.2))
    {f₀ : X → ℝ} (hf₀ : Measurable f₀) {U : W → ℝ}
    (hU : ∀ w x, |f w x-f₀ x| ≤ U w) (hU₂ : Integrable (fun w => (U w)^2) μ)
    {T : ℝ} (hT : 0 < T) {n : ℕ} (S : Fin n → X × ℝ) :
    let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
    let F (i : Fin n) := rawFixedShiftLabel f₀ (S i)
    let e w x := f w x-f₀ x
    let R₀ := ∫ z,z.2^2 ∂(P ⊗ₘ κ)
    (∫ w,risk D (f w) ∂gibbs μ (rawSampleLoss f F) T) =
      R₀+∫ w,∫ x,(e w x)^2 ∂P ∂gibbs μ (rawSampleLoss e S) T := by
  intro D F e R₀
  have hL : rawSampleLoss f F = rawSampleLoss e S := funext (raw_fixed_sample_loss_shift f f₀ S)
  rw [hL]
  let p := gibbs μ (rawSampleLoss e S) T
  have he : Measurable (fun z : W × X => e z.1 z.2) := hf.sub (hf₀.comp measurable_snd)
  have hm : Measurable (rawSampleLoss e S) :=
    (measurable_rawSampleLoss he n).comp (measurable_id.prodMk measurable_const)
  have h₀ (w : W) : 0 ≤ rawSampleLoss e S w := Finset.sum_nonneg fun _ _ => sq_nonneg _
  letI : IsProbabilityMeasure p := gibbs_probability μ hm h₀ hT
  let J w := ∫ x,(e w x)^2 ∂P
  change (∫ w,risk D (f w) ∂p) = R₀+∫ w,J w ∂p
  have hEW (w : W) : Measurable (e w) := he.comp (measurable_const.prodMk measurable_id)
  have hJ : Measurable J := (he.pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hJI : Integrable J μ := hU₂.mono' hJ.aestronglyMeasurable (ae_of_all _ fun w => by
    rw [Real.norm_of_nonneg (integral_nonneg fun _ => sq_nonneg _)]
    exact (raw_fixed_temperature_square_le_envelope P (hEW w) (hU w)).2)
  have hJp : Integrable J p := integrable_gibbs μ hm h₀ hT hJI
  have hR (w : W) : risk D (f w) = R₀+J w := by
    have hFw : Measurable (f w) := hf.comp (measurable_const.prodMk measurable_id)
    have hUw : 0 ≤ U w := by
      obtain ⟨x⟩ : Nonempty X := nonempty_of_isProbabilityMeasure P
      exact (abs_nonneg _).trans (hU w x)
    exact raw_fixed_risk_shift P κ hN hCenter hFw hf₀ hUw (hU w)
  simp_rw [hR]
  rw [integral_add (integrable_const R₀) hJp,integral_const,probReal_univ,one_smul]

theorem raw_fixed_shift_label_square_integrable (Q : Measure (X × ℝ)) [IsProbabilityMeasure Q]
    (hN : Integrable (fun z => z.2^2) Q)
    {f₀ : X → ℝ} (hf₀ : Measurable f₀) {B : ℝ} (hB : ∀ x, |f₀ x| ≤ B) :
    Integrable (fun z => z.2^2) (Q.map (rawFixedShiftLabel f₀)) := by
  have hF := raw_fixed_shift_label_measurable hf₀
  rw [integrable_map_measure (measurable_snd.pow_const 2).aestronglyMeasurable hF.aemeasurable]
  apply ((hN.add (integrable_const (B^2))).const_mul 2).mono'
    ((measurable_snd.pow_const 2).comp hF).aestronglyMeasurable
  apply ae_of_all
  intro z
  change ‖(f₀ z.1+z.2)^2‖ ≤ 2*(z.2^2+B^2)
  rw [Real.norm_of_nonneg (sq_nonneg _)]
  have h := pow_le_pow_left₀ (abs_nonneg _) (hB z.1) 2
  rw [sq_abs] at h
  nlinarith only [h,sq_nonneg (f₀ z.1-z.2)]

theorem raw_fixed_clip_conditional_version (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ] {f₀ : X → ℝ} (hf₀ : Measurable f₀) {B : ℝ}
    (hB : 0 ≤ B) (hF : ∀ᵐ x ∂P, |f₀ x| ≤ B) :
    let g := clip B ∘ f₀
    Measurable g ∧ (∀ x, |g x| ≤ B) ∧ g =ᵐ[P] f₀ ∧
      (P ⊗ₘ κ).map (rawFixedShiftLabel g) = (P ⊗ₘ κ).map (rawFixedShiftLabel f₀) := by
  intro g
  have hu : Measurable g := measurable_const.max (measurable_const.min hf₀)
  have hb (x : X) : |g x| ≤ B := by
    apply abs_le.mpr
    unfold g clip
    exact ⟨le_max_left _ _,max_le (by linarith only [hB]) (min_le_left _ _)⟩
  have he : g =ᵐ[P] f₀ := hF.mono fun x hx => by
    change max (-B) (min B (f₀ x)) = f₀ x
    obtain ⟨h₁,h₂⟩ := abs_le.mp hx
    rw [min_eq_right h₂,max_eq_right h₁]
  refine ⟨hu,hb,he,Measure.map_congr ?_⟩
  have hMap := Measure.fst_compProd P κ
  change (P ⊗ₘ κ).map Prod.fst = P at hMap
  rw [← hMap] at he
  exact (ae_of_ae_map measurable_fst.aemeasurable he).mono fun z hz => by unfold rawFixedShiftLabel; rw [hz]

end
end NeuralGeneralization.Agnostic
