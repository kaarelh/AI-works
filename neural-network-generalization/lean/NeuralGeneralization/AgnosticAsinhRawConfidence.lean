import NeuralGeneralization.AgnosticAsinhConfidenceSchedule
import NeuralGeneralization.AgnosticAsinhRawSquaredTail
import NeuralGeneralization.AgnosticRawCappedLabelGibbs

/-! The unrestricted sinh-normal learner on the original data, with a
simultaneous comparison bound under a marginal label-tail assumption. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 14000000

theorem raw_asinh_confidence_relative_algebra {η u v τ s : ℝ}
    (hη : 0 < η) (hη₁ : η ≤ 1/2) (hv : 0 ≤ v) (hτ : 0 ≤ τ) (hs : 0 ≤ s)
    (h : (1-η/8)*u ≤ (1+η/8)*v+4*τ+2*s) :
    u ≤ (1+η/2)*v+8*τ+4*s := by
  let a := 1-η/8
  have ha : (1:ℝ)/2 ≤ a := by unfold a; linarith only [hη₁]
  have ha' : 0 < a := (show (0:ℝ) < 1/2 by norm_num).trans_le ha
  have hC : 1+η/8 ≤ a*(1+η/2) := by
    unfold a
    nlinarith only [hη,mul_le_mul_of_nonneg_left hη₁ hη.le]
  have hV := mul_le_mul_of_nonneg_right hC hv
  have hA := mul_le_mul_of_nonneg_right ha (by positivity : 0 ≤ 8*τ)
  have hS := mul_le_mul_of_nonneg_right ha (by positivity : 0 ≤ 4*s)
  apply le_of_mul_le_mul_left _ ha'
  change a*u ≤ _
  change a*u ≤ _ at h
  nlinarith only [h,hV,hA,hS]

theorem shared_asinh_raw_confidence_oracle {K q : ℝ} (hK : 0 < K) (hq : 0 ≤ q) :
    ∃ C > (0:ℝ), ∀ {d N H n : ℕ}, 0 < N → 0 < n →
    ∀ {ν a θ : ℝ}, 0 < ν → 0 < θ →
    ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
    Integrable (fun p => Real.exp (p.2^2/K^2)) D → (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
    ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → RawConditionalMean D f₀ →
    ∀ {δ η : ℝ}, 0 < δ → δ ≤ 1/2 → (n:ℝ)^(-q) ≤ δ → 0 < η → η ≤ 1/2 →
    let μ := sharedRawPrior d N H ν a θ
    let U := sharedAsinhRawEnvelope (d := d) (N := N) (H := H)
    let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedAsinhRawOutput w x.val
    let M := rawAsinhCutoff (rawAsinhConfidenceScale K q) n
    let T := rawAsinhConfidenceTemperature K q n η
    let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) T
    let R (S : Fin n → RawInputCube d × ℝ) := ∫ w,risk D (f w) ∂π S
    let R₀ := risk D f₀
    (∀ S,risk D (rawMean (π S) f) ≤ R S) ∧
      ∃ G : Set (Fin n → RawInputCube d × ℝ), MeasurableSet G ∧ (iid D n).real Gᶜ ≤ δ ∧
        ∀ S ∈ G, ∀ (ρ : Measure (SharedRawLatents d N H)) [IsProbabilityMeasure ρ],
          (∀ᵐ w ∂ρ,U w ≤ M) → klDiv ρ μ ≠ ∞ →
          R S ≤ R₀+(1+η/2)*((∫ w,risk D (f w) ∂ρ)-R₀)+
            4*T/n*((klDiv ρ μ).toReal+Real.log (6/δ))+C/((n:ℝ)+1)^2 := by
  let A := rawAsinhConfidenceScale K q
  let C := 8*(32*A^2+20*K^2)+16*A^2+4*K^2
  have hC : 0 < C := by unfold C; positivity
  refine ⟨C,hC,?_⟩
  intro d N H n hN hn ν a θ hν hθ D _ hY hY₂ f₀ hf₀ hMean δ η hδ hδ₁ hδn hη hη₁ μ U f M T π R R₀
  let B := rawAsinhConfidenceRange K n δ
  let E := {w : SharedRawLatents d N H | U w ≤ M}
  let β := η/8
  let ξ := Real.log (6/δ)
  let τ := (4*(M^2+B^2)+20*K^2)*Real.exp (-B^2/(2*K^2))
  have hξ : 0 ≤ ξ := Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hδ₁]))
  obtain ⟨hB,hA,hFit,hMV,hT,hVT,hβT⟩ := raw_asinh_confidence_schedule hK hq hn hδ hδ₁ hδn hη hη₁
  have hB₀ : 0 ≤ B := zero_le_one.trans hB
  have hM₀ : 0 ≤ M := (mul_nonneg (by norm_num : (0:ℝ) ≤ 4) hB₀).trans hFit
  have hA₀ : 0 ≤ A := (by norm_num : (0:ℝ) ≤ 1536).trans hA
  have hβ : 0 ≤ β := by unfold β; positivity
  have hβ₁ : β ≤ 1 := by unfold β; linarith only [hη₁]
  obtain ⟨hExp,hLabels⟩ := raw_asinh_confidence_label_exponents hK (n := n) hδ hδ₁
  obtain ⟨h₂,hYM,_,_⟩ := square_exponential_label_tail D hK hY hY₂ hB₀
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  have hU : Measurable U := sharedAsinhRawEnvelope_measurable
  have hE : MeasurableSet E := measurableSet_le hU measurable_const
  have hμE : μ E ≠ 0 := by
    have hMass := (shared_asinh_raw_tail_at_log_cutoff (d := d) (H := H) (a := a) hN hν hθ hA n).1
    have hEq : Eᶜ = {w | M < U w} := by ext w; simp [E,not_le]
    rw [← hEq] at hMass
    intro h
    have he := measure_compl hE (measure_ne_top μ E)
    rw [h,measure_univ,tsub_zero] at he
    rw [measureReal_def,he,ENNReal.toReal_one] at hMass
    exact not_le_of_gt (pow_lt_one₀ (by norm_num : 0 ≤ (1/16:ℝ)) (by norm_num) (by omega)) hMass
  let μE := μ[|E]
  letI : IsProbabilityMeasure μE := cond_isProbabilityMeasure hμE
  have hf : Measurable (fun z : SharedRawLatents d N H × RawInputCube d => f z.1 z.2) :=
    sharedAsinhRawCubeOutput_measurable
  have hEnv (w : SharedRawLatents d N H) (x : RawInputCube d) : |f w x| ≤ U w :=
    sharedAsinhRawOutput_le_envelope w x.val
  have hF : ∀ᵐ w ∂μE,∀ x,|f w x| ≤ M := by
    filter_upwards [ae_cond_mem (μ := μ) hE] with w hw
    exact fun x => (hEnv w x).trans hw
  have hUI : Integrable (fun w => (U w)^2) μ := by
    simpa only [Nat.mul_one] using
      (shared_asinh_envelope_moment (d := d) (H := H) (a := a) hN (k := 1) (by decide) hν hθ).1
  let V w := risk D (f w)
  have hVm (w : SharedRawLatents d N H) : Measurable (f w) := by
    let φ : RawInputCube d → SharedRawLatents d N H × RawInputCube d := fun x => (w,x)
    have hφ : Measurable φ := measurable_const.prodMk measurable_id
    change Measurable ((fun z : SharedRawLatents d N H × RawInputCube d => f z.1 z.2) ∘ φ)
    exact hf.comp hφ
  have hAm (w : SharedRawLatents d N H) : 0 ≤ V w-R₀ := by
    have hI := bounded_prediction_loss_integrable D (f w) (hVm w) (hEnv w) h₂
    have hR := (raw_conditional_mean_risk D h₂ hf₀ hMean (f w) (hVm w) hI).2.2
    change V w = R₀+_ at hR
    rw [hR,add_sub_cancel_left]
    exact integral_nonneg fun _ => sq_nonneg _
  have hRI (ρ : Measure (SharedRawLatents d N H)) [IsProbabilityMeasure ρ]
      (hE : ∀ᵐ w ∂ρ,U w ≤ M) : Integrable V ρ := by
    have hUρ : Integrable (fun w => (U w)^2) ρ := (integrable_const (M^2)).mono'
      (hU.pow_const 2).aestronglyMeasurable (hE.mono fun w hw => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        exact pow_le_pow_left₀ (sharedAsinhRawEnvelope_nonneg w) hw 2)
    exact (raw_sieve_prior_risk_integrable ρ D h₂ f hf U hEnv hUρ).1.integral_prod_left
  have hMeasLoss (S : Fin n → RawInputCube d × ℝ) : Measurable (rawSampleLoss f S) := by
    let ψ : SharedRawLatents d N H → SharedRawLatents d N H × (Fin n → RawInputCube d × ℝ) := fun w => (w,S)
    have hψ : Measurable ψ := measurable_id.prodMk measurable_const
    change Measurable ((fun z : SharedRawLatents d N H × (Fin n → RawInputCube d × ℝ) =>
      rawSampleLoss f z.2 z.1) ∘ ψ)
    exact (measurable_rawSampleLoss hf n).comp hψ
  have hLoss₀ (S : Fin n → RawInputCube d × ℝ) (w : SharedRawLatents d N H) : 0 ≤ rawSampleLoss f S w :=
    Finset.sum_nonneg fun _ _ => sq_nonneg _
  have hMeanBound (S : Fin n → RawInputCube d × ℝ) : risk D (rawMean (π S) f) ≤ R S := by
    letI : IsProbabilityMeasure (π S) := gibbs_probability μ (hMeasLoss S) (hLoss₀ S) hT
    have hUI' := integrable_gibbs μ (hMeasLoss S) (hLoss₀ S) hT hUI
    exact (rawMean_le_expected_risk_joint (π S) D f hf
      (raw_sieve_prior_risk_integrable (π S) D h₂ f hf U hEnv hUI').1).2
  obtain ⟨G,hG,hGfail,hOracle⟩ := raw_capped_label_gibbs_oracle μE D hK hB₀ hM₀ hT
    hβ hβ₁ hβT hY hY₂ hf₀ hMean hf hF hn ξ
  have hGfail' : (iid D n).real Gᶜ ≤ δ := by
    have hx : 2*Real.exp (-ξ) = δ/3 := by
      unfold ξ
      rw [Real.exp_neg,Real.exp_log (by positivity),inv_div]
      ring
    rw [hx] at hGfail
    linarith only [hGfail,hLabels,hδ]
  have hτ₀ : 0 ≤ τ := by unfold τ; positivity
  have hτ : τ ≤ (32*A^2+20*K^2)/((n:ℝ)+1)^2 := by
    let x := (n:ℝ)+1
    have hx₁ : 1 ≤ x := le_add_of_nonneg_left (Nat.cast_nonneg _)
    have hM₂ := pow_le_pow_left₀ hM₀ (show M ≤ 2*A*x from hMV) 2
    have hB₂ := pow_le_pow_left₀ hB₀ (show B ≤ M by linarith only [hB₀,hFit]) 2
    have hC : 4*(M^2+B^2)+20*K^2 ≤ (32*A^2+20*K^2)*x^2 := by
      rw [mul_pow,mul_pow] at hM₂
      have h := mul_le_mul_of_nonneg_right (one_le_pow₀ (n := 2) hx₁)
        (show 0 ≤ 20*K^2 by positivity)
      nlinarith only [hM₂,hB₂,h]
    have hD : x^4 ≤ ((n:ℝ)+2)^6 :=
      (pow_le_pow_left₀ (zero_le_one.trans hx₁) (by unfold x; linarith) 4).trans
        (pow_le_pow_right₀ (by linarith only [Nat.cast_nonneg (α := ℝ) n]) (by norm_num))
    unfold τ
    calc
      _ ≤ ((32*A^2+20*K^2)*x^2)*((n:ℝ)+2)⁻¹^6 :=
        mul_le_mul hC hExp (Real.exp_nonneg _) (by positivity)
      _ ≤ ((32*A^2+20*K^2)*x^2)/x^4 := by
        rw [inv_pow,← div_eq_mul_inv]
        exact div_le_div_of_nonneg_left (by positivity) (pow_pos (zero_lt_one.trans_le hx₁) _) hD
      _ = _ := by change _ = (32*A^2+20*K^2)/x^2; field_simp
  refine ⟨hMeanBound,G,hG,hGfail',?_⟩
  intro S hS ρ _ hρ hKL
  let p := gibbs μE (rawSampleLoss f S) T
  letI : IsProbabilityMeasure p := gibbs_probability μE (hMeasLoss S) (hLoss₀ S) hT
  have hAC : p ≪ μE := withDensity_absolutelyContinuous _ _
  have hπE : ∀ᵐ w ∂p,U w ≤ M := hAC.ae_le (ae_cond_mem (μ := μ) hE)
  obtain ⟨hFin,hCost⟩ := supported_comparison_kl μ ρ hE hμE hρ hKL
  have hCost' : (klDiv ρ μE).toReal ≤ (klDiv ρ μ).toReal := by
    have hU : μ.real E ≤ 1 := by rw [← probReal_univ (μ := μ)]; exact measureReal_mono (subset_univ _)
    have hE₀ : 0 ≤ μ.real E := ENNReal.toReal_nonneg
    have h := Real.log_nonpos hE₀ hU
    change (klDiv ρ μE).toReal = _ at hCost
    linarith only [hCost,h]
  obtain ⟨hGood,hCompare⟩ := hOracle S hS
  have hRisk := hCompare ρ hFin
  change (1-β)*(∫ w,V w-R₀ ∂p) ≤ (1+β)*(∫ w,V w-R₀ ∂ρ)+4*τ+
    (T/n)*(2*(klDiv ρ μE).toReal+2*ξ) at hRisk
  rw [integral_sub (hRI p hπE) (integrable_const R₀),integral_sub (hRI ρ hρ) (integrable_const R₀)] at hRisk
  simp only [integral_const,probReal_univ,one_smul] at hRisk
  have hD : 0 ≤ T/(n:ℝ) := div_nonneg hT.le (Nat.cast_nonneg (α := ℝ) n)
  have hBudget : (T/n)*(2*(klDiv ρ μE).toReal+2*ξ) ≤ 2*((T/n)*((klDiv ρ μ).toReal+ξ)) := by
    have h := mul_le_mul_of_nonneg_left hCost' hD
    linarith only [h]
  have hV₀ : 0 ≤ (∫ w,V w ∂ρ)-R₀ := by
    have h : 0 ≤ ∫ w,V w-R₀ ∂ρ := integral_nonneg hAm
    rw [integral_sub (hRI ρ hρ) (integrable_const R₀),integral_const,probReal_univ,one_smul] at h
    exact h
  have hPay : 0 ≤ (T/n)*((klDiv ρ μ).toReal+ξ) := mul_nonneg hD (add_nonneg ENNReal.toReal_nonneg hξ)
  have h := raw_asinh_confidence_relative_algebra (u := (∫ w,V w ∂p)-R₀) hη hη₁ hV₀ hτ₀ hPay (by
    change (1-β)*_ ≤ (1+β)*_+_+_
    linarith only [hRisk,hBudget])
  have hTail := (shared_asinh_raw_confidence_tail (H := H) (a := a) hN hν hθ hA D h₂ hYM hB₀ hT hVT S hGood).2
  change R S ≤ (∫ w,V w ∂p)+(16*A^2+2*(2*K^2))/((n:ℝ)+1)^2 at hTail
  have hτ' := mul_le_mul_of_nonneg_left hτ (by norm_num : (0:ℝ) ≤ 8)
  change R S ≤ R₀+(1+η/2)*((∫ w,V w ∂ρ)-R₀)+4*T/n*((klDiv ρ μ).toReal+ξ)+C/((n:ℝ)+1)^2
  unfold C
  linear_combination h+hTail+hτ'

end
end NeuralGeneralization.Agnostic
