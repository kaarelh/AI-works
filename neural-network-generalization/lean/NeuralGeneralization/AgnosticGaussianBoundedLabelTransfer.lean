import NeuralGeneralization.AgnosticGaussianUnivariateLabelTransfer
import NeuralGeneralization.AgnosticRawDensityAffineOracle
import NeuralGeneralization.AgnosticGaussianWideBounded
import NeuralGeneralization.AgnosticGaussianBoundedOnEvent
import NeuralGeneralization.AgnosticUnivariateScaledActivation

/-! A bounded shallow activation admits label normalization at a fixed
physical prior. The sample event is pulled back to the original labels. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 15500000

theorem gibbs_scaled_square_loss {W : Type*} [MeasurableSpace W] (μ : Measure W)
    (F : W → ℝ) {M T : ℝ} (hM : 0 < M) (hT : 0 < T) :
    gibbs μ (fun w => (M^2)⁻¹*F w) T = gibbs μ F (M^2*T) := by
  have he : lossWeight (fun w => (M^2)⁻¹*F w) T = lossWeight F (M^2*T) := by
    funext w
    unfold lossWeight
    congr 1
    field_simp
  unfold gibbs partition
  rw [he]

theorem empiricalRisk_normalized_on_label_event {X : Type*} {n : ℕ}
    (S : Fin n → X × ℝ) (f : X → ℝ) {M : ℝ}
    (hY : ∀ i, |(S i).2| ≤ M) :
    empiricalRisk (fun i => gaussianWidthNormalizeLabel M (S i)) (fun x => M⁻¹*f x) =
      (M^2)⁻¹*empiricalRisk S f := by
  have he (i : Fin n) :
      (M⁻¹*f (gaussianWidthNormalizeLabel M (S i)).1-(gaussianWidthNormalizeLabel M (S i)).2)^2 =
        (M^2)⁻¹*(f (S i).1-(S i).2)^2 := by
    have hi : clip M (S i).2 = (S i).2 := by
      unfold clip
      rw [min_eq_right (abs_le.mp (hY i)).2,max_eq_right (abs_le.mp (hY i)).1]
    simp only [gaussianWidthNormalizeLabel,hi,← mul_sub,mul_pow,inv_pow]
  unfold empiricalRisk
  simp only [he,← Finset.mul_sum,mul_div_assoc]

theorem shallow_gaussian_bounded_marginal_from_normalized_event {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hx : ∀ᵐ z ∂D, ∀ i, |z.1 i| ≤ 1) {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    {φ : ℝ → ℝ} (hφ : Continuous φ) {K : ℝ} (hK : 0 ≤ K) (hB : ∀ x, |φ x| ≤ K)
    (v : Weights d k 0) {l b : ℝ} (hl : 0 < l) (hb : 0 ≤ b) (eligible : ℕ → Prop) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let D' := D.map (gaussianWidthNormalizeLabel M)
    let φ' := fun x => M⁻¹*φ x
    (∃ E' : Set (Fin n → RealInput d × ℝ), MeasurableSet E' ∧ (iid D' n).real E' ≤ 3*δ/4 ∧
      ∀ S' ∉ E', ∀ {N : ℕ}, 0 < N → eligible N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f' := output (d := d) (N := N) (r := 0) φ'
        let π' := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S' (f' w)) (2*l*ν/N)
        (∫ w,risk D' (f' w) ∂π') ≤ risk D' (output φ' v)+b) →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 0 < N → eligible N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := d) (N := N) (r := 0) φ
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M^2*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ (Real.sqrt (risk D (output φ v)+M^2*b)+2*u)^2 := by
  intro M u D' φ' hEv'
  let a := M⁻¹
  let g := output φ v
  let g' := output φ' v
  have hM : 1 ≤ M := le_max_left _ _
  have hMp : 0 < M := zero_lt_one.trans_le hM
  have ha : 0 < a := inv_pos.mpr hMp
  have ha₁ : a ≤ 1 := inv_le_one_of_one_le₀ hM
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  letI : IsProbabilityMeasure D' := Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hY' := (gaussian_width_normalized_unitData D hx hMp).mono fun _ hz => hz.2
  have hY := marginal_gaussian_second_moment D hs hTail
  have hTI := (marginal_gaussian_clip_moment D hs hMp.le hTail).1
  have hTU := (gaussian_width_label_cap_tail D hs hTail hn hδ hδ₁).1
  obtain ⟨E',hE',hPr,hGood⟩ := hEv'
  obtain ⟨E,hE,hProb,hEv⟩ := gaussian_normalized_sample_event hn D hx hs hδ hδ₁ hTail E' hE' hPr
  have hC : Continuous φ' := hφ.const_mul _
  have hC' (x : ℝ) : |φ' x| ≤ K := by
    change |a*φ x| ≤ K
    rw [abs_mul,abs_of_nonneg ha.le]
    exact (mul_le_of_le_one_left (abs_nonneg _) ha₁).trans (hB x)
  have hPred {N : ℕ} (w : Weights d N 0) (x : RealInput d) :
      |output φ w x| ≤ K*Real.sqrt (weightedSquaredNorm w) := by
    have h := shallow_bounded_output_sq_le_energy hK hB w x
    apply (sq_le_sq₀ (abs_nonneg _) (by positivity)).1
    rwa [sq_abs,mul_pow,Real.sq_sqrt (weightedSquaredNorm_nonneg _)]
  have hLoss : Integrable (fun z => (g z.1-z.2)^2) D :=
    bounded_prediction_loss_integrable D g (continuous_output_input hφ v).measurable (hPred v) hY
  have hWidth : M^2*risk D' g' ≤ (Real.sqrt (risk D g)+u)^2 := by
    rw [show g' = (fun x => a*g x) from funext (shallow_scaled_activation_output a φ v)]
    exact gaussian_normalized_comparator_risk D g
      (continuous_output_input hφ v).measurable hLoss hMp hu hTI hTU
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN hEligible ν hν hν₁ f π
  let σ := Real.sqrt (ν/N)
  let T := 2*l*ν/N
  let μ := smallPrior d N 0 σ
  let S' (i : Fin n) := gaussianWidthNormalizeLabel M (S i)
  let f' := output (d := d) (N := N) (r := 0) φ'
  let F (w : Weights d N 0) := empiricalRisk S (f w)
  let F' (w : Weights d N 0) := empiricalRisk S' (f' w)
  let π' := gibbs μ F' T
  have hσ : 0 < σ := by unfold σ; positivity
  have hT : 0 < T := by unfold T; positivity
  obtain ⟨hSLabels,_,hS'⟩ := hEv S hS
  have hf' (w : Weights d N 0) (x : RealInput d) : f' w x = M⁻¹*f w x :=
    shallow_scaled_activation_output a φ w x
  have hF : F' = fun w => (M^2)⁻¹*F w := by
    funext w
    unfold F' F S'
    rw [show f' w = (fun x => M⁻¹*f w x) from funext (hf' w)]
    exact empiricalRisk_normalized_on_label_event S (f w) hSLabels
  have hPost : π' = π := by
    have he : M^2*T = 2*(M^2*l)*ν/N := by unfold T; ring
    unfold π'
    rw [hF,gibbs_scaled_square_loss μ F hMp hT,he]
  have hPostR := hGood S' hS' hN hEligible hν hν₁
  change (∫ w,risk D' (f' w) ∂π') ≤ risk D' g'+b at hPostR
  rw [hPost] at hPostR
  have hF'm : Measurable F' := (Finset.measurable_sum _ fun i _ =>
    ((continuous_output_weights hC (S' i).1).measurable.sub_const _).pow_const 2).div_const _
  have hF'₀ (w : Weights d N 0) : 0 ≤ F' w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  haveI : IsProbabilityMeasure π' := gibbs_probability μ hF'm hF'₀ hT
  letI : IsProbabilityMeasure π := hPost ▸ inferInstanceAs (IsProbabilityMeasure π')
  have hQI' : Integrable weightedSquaredNorm π' :=
    integrable_gibbs μ hF'm hF'₀ hT (gaussian_bounded_prior_energy_integrable hd hN hσ)
  have hQI : Integrable weightedSquaredNorm π := hPost ▸ hQI'
  have hClip₂ : Integrable (fun z => (clip M z.2)^2) D := by
    have hC : Measurable (fun z : RealInput d × ℝ => clip M z.2) :=
      measurable_const.max (measurable_const.min measurable_snd)
    apply (integrable_const (M^2)).mono' (hC.pow_const 2).aestronglyMeasurable
    exact ae_of_all _ fun z => by
      rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs (clip M z.2)]
      exact pow_le_pow_left₀ (abs_nonneg _) (abs_le.mpr ⟨le_max_left _ _,
        max_le (by linarith only [hMp.le]) (min_le_left _ _)⟩) 2
  have hClip (w : Weights d N 0) : Integrable (fun z => (f w z.1-clip M z.2)^2) D := by
    have hTm : Measurable (fun z : RealInput d × ℝ => f w z.1) :=
      (continuous_output_input hφ w).measurable.comp measurable_fst
    have hFSq : MemLp (fun z : RealInput d × ℝ => f w z.1) 2 D :=
      (memLp_const (K*Real.sqrt (weightedSquaredNorm w))).mono' hTm.aestronglyMeasurable
        (ae_of_all _ (fun z => by rw [Real.norm_eq_abs]; exact hPred w z.1))
    have hCm : Measurable (fun z : RealInput d × ℝ => clip M z.2) :=
      measurable_const.max (measurable_const.min measurable_snd)
    have hCSq := (memLp_two_iff_integrable_sq hCm.aestronglyMeasurable).2 hClip₂
    exact (hFSq.sub hCSq).integrable_sq
  have hRI := (gaussian_bounded_population_integrable hC hK hC' D'
    (gaussian_bounded_label_second_moment D' hY').1 π hQI).1
  change Integrable (fun w => risk D' (f' w)) π at hRI
  have hfEq (w : Weights d N 0) : f' w = fun x => M⁻¹*f w x := funext (hf' w)
  simp_rw [hfEq] at hRI hPostR
  obtain ⟨hMean,hR⟩ := gaussian_normalized_original_risk_transfer D π f
    (continuous_output_joint hφ).measurable hMp hClip hu hTI hTU hRI
  refine ⟨hMean,hR.trans ?_⟩
  have hW : M*Real.sqrt (risk D' g'+b) ≤ Real.sqrt (risk D g+M^2*b)+u := by
    have hR₀ : 0 ≤ risk D g := integral_nonneg fun _ => sq_nonneg _
    have hR'₀ : 0 ≤ risk D' g' := integral_nonneg fun _ => sq_nonneg _
    simpa only [one_mul,Real.sqrt_one] using normalized_comparison_sqrt_bound hMp.le hu
      zero_le_one hb hR₀ hR'₀ hWidth
  have h := mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt hPostR) hMp.le
  have hInner : Real.sqrt (M^2*(∫ w,risk D' (fun x => M⁻¹*f w x) ∂π))+u ≤
      Real.sqrt (risk D g+M^2*b)+2*u := by
    rw [Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq hMp.le]
    linarith only [h,hW]
  exact pow_le_pow_left₀ (by positivity) hInner 2

end
end NeuralGeneralization.Agnostic
