import NeuralGeneralization.AgnosticAdaptiveSubgaussian
import NeuralGeneralization.AgnosticNormalizedPriorMoments

/-! One pullback event for Gaussian networks with a normalized observable.
The raw posterior is exactly the bounded-label posterior at the rescaled
temperature, and every normalized risk estimate transfers on that event. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

theorem adaptive_gaussian_raw_label_event {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hX : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (E' : Set (Fin n → RealInput d × ℝ)) (hE' : MeasurableSet E') :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let D' := D.map (gaussianWidthNormalizeLabel M)
    (iid D' n).real E' ≤ 3*δ/4 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, let S' := fun j => gaussianWidthNormalizeLabel M (S j)
      (∀ j, |(S j).2| ≤ M) ∧ S' ∉ E' ∧ ∀ {r N : ℕ}, 0 < N → ∀ {σ : ℝ}, 0 < σ → (N:ℝ)*σ^2 ≤ 1 →
      ∀ {φ : ℝ → ℝ}, Continuous φ → ∀ {A : ℝ}, 1 ≤ A → (∀ t, |φ t| ≤ A*(1+|t|)) →
      ∀ {T : ℝ}, 0 < T →
      let μ := smallPrior d N r σ
      let f' (w : Weights d N r) (x : RealInput d) := M⁻¹*output φ w x
      let π' := gibbs μ (fun w => empiricalRisk S' (f' w)) T
      let π := gibbs μ (fun w => empiricalRisk S (output φ w)) (M^2*T)
      π' = π ∧ risk D (rawMean π (output φ)) ≤ (∫ w,risk D (output φ w) ∂π) ∧
        ∀ B : ℝ, (∫ w,risk D' (f' w) ∂π') ≤ B →
          (∫ w,risk D (output φ w) ∂π) ≤ (Real.sqrt (M^2*B)+u)^2 := by
  intro M u D' hP
  obtain ⟨E,hE,hδE,hGood⟩ := gaussian_normalized_sample_event hn D hX hs hδ hδ₁ hTail E' hE' hP
  refine ⟨E,hE,hδE,?_⟩
  intro S hS S'
  obtain ⟨hCap,_,hNorm⟩ := hGood S hS
  refine ⟨hCap,hNorm,?_⟩
  intro r N hN σ hσ hScale φ hφ A hA hGrowth T hT μ f' π' π
  have hM₁ : 1 ≤ M := le_max_left _ _
  have hM : 0 < M := zero_lt_one.trans_le hM₁
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  let F (w : Weights d N r) := empiricalRisk S' (f' w)
  have he : F = fun w => (M^2)⁻¹*empiricalRisk S (output φ w) :=
    funext fun w => empiricalRisk_normalized_on_label_event S (output φ w) hCap
  have hπ : π' = π := by
    change gibbs μ F T = _
    rw [he,gibbs_scaled_square_loss _ _ hM hT]
  letI : IsProbabilityMeasure D' := Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hUnit := gaussian_width_normalized_unitData D hX hM
  have hMom := prior_risk_moments_of_pointwise μ D' f' ((continuous_output_joint hφ).measurable.const_mul M⁻¹)
    (hUnit.mono (fun z hz => normalized_gaussian_loss_moments (r := r) hd hN hσ hScale
      (inv_pos.mpr hM) (inv_le_one_of_one_le₀ hM₁) φ hφ hA hGrowth z.1 hz.1 z.2 hz.2))
  have hF : Measurable F := by
    apply Measurable.div_const
    apply Finset.measurable_sum
    intro j _
    exact (((continuous_output_weights hφ (S' j).1).measurable.const_mul M⁻¹ |>.sub_const (S' j).2).pow_const 2)
  have hF₀ w : 0 ≤ F w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)
  have hI : Integrable (fun w => risk D' (f' w)) π' := integrable_gibbs μ hF hF₀ hT hMom.1
  letI : IsProbabilityMeasure π' := gibbs_probability μ hF hF₀ hT
  letI : IsProbabilityMeasure π := hπ ▸ inferInstanceAs (IsProbabilityMeasure π')
  have hClip (w : Weights d N r) : Integrable (fun z => (output φ w z.1-clip M z.2)^2) D := by
    let K : Set (RealInput d) := Set.pi univ (fun _ => Icc (-1) 1)
    have hK : IsCompact K := isCompact_univ_pi (fun _ => isCompact_Icc)
    have hf := continuous_output_input hφ w
    obtain ⟨b,hb⟩ := hK.bddAbove_image hf.abs.continuousOn
    have hm : Measurable (fun z : RealInput d × ℝ => output φ w z.1-clip M z.2) :=
      (hf.measurable.comp measurable_fst).sub (measurable_const.max (measurable_const.min measurable_snd))
    apply (integrable_const ((|b|+M)^2)).mono' (hm.pow_const 2).aestronglyMeasurable
    filter_upwards [hX] with z hz
    have hout : |output φ w z.1| ≤ b := hb (mem_image_of_mem _ (fun i _ => abs_le.mp (hz i)))
    have hclip : |clip M z.2| ≤ M := abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM]) (min_le_left _ _)⟩
    have hdiff := (abs_sub _ _).trans (add_le_add (hout.trans (le_abs_self b)) hclip)
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hdiff 2
  rw [hπ] at hI
  obtain ⟨hj,hBound⟩ := gaussian_normalized_original_risk_transfer D π (output φ) (continuous_output_joint hφ).measurable
    hM hClip hu (marginal_gaussian_clip_moment D hs hM.le hTail).1 (gaussian_width_label_cap_tail D hs hTail hn hδ hδ₁).1 hI
  refine ⟨hπ,hj,?_⟩
  intro B hB
  rw [hπ] at hB
  exact hBound.trans (pow_le_pow_left₀ (add_nonneg (Real.sqrt_nonneg _) hu)
    (add_le_add (Real.sqrt_le_sqrt (mul_le_mul_of_nonneg_left hB (sq_nonneg M))) (le_refl u)) 2)

end
end NeuralGeneralization.Agnostic
