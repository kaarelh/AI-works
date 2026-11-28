import NeuralGeneralization.AgnosticRawFixedTemperatureNative
import NeuralGeneralization.AgnosticRawFixedTemperatureConfidenceCutoff

/-! The same physical posterior satisfies the confidence bound at the
fixed likelihood temperature, with confidence entering only the proof cutoff. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ProbabilityTheory ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3500000

theorem shared_raw_fixed_temperature_confidence {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C > (0:ℝ), ∀ {d N H n : ℕ}, 0 < N → 0 < n → ∀ {ν τ : ℝ}, 0 < ν →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
        (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
      ∀ {s T B K : ℝ}, 0 ≤ s → 8*s+1 ≤ T → 0 ≤ B → 1 ≤ K →
      RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
      ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ B) →
      let μ := sharedRawPrior d N H ν τ θ
      let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
      let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
      let R₀ := ∫ z,z.2^2 ∂(P ⊗ₘ κ)
      ∀ (ρ : Measure (SharedRawLatents d N H)) [IsProbabilityMeasure ρ],
      klDiv ρ μ ≠ ∞ → (klDiv ρ μ).toReal ≤ K →
      (∀ᵐ w ∂ρ, ∀ x, |f w x-f₀ x| ≤ 7*B) → (7*B)^2 ≤ T →
      (∫ x,∫ w,(f w x-f₀ x)^2 ∂ρ ∂P) ≤ ((n:ℝ)^4)⁻¹ →
      let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) T
      ∀ {δ : ℝ}, 0 < δ → δ < 1/2 →
      let η := Real.log (4/δ)
      (iid D n).real {S | R₀+C*(K+η)*(T+K+rawSampleLog n+B^2+η)/n <
        ∫ w,risk D (f w) ∂π S} ≤ δ := by
  obtain ⟨L,a,hL,ha,hTail⟩ := shared_raw_fixed_temperature_square_tail hθ hθ₁
  obtain ⟨c,hc,hCut⟩ := raw_fixed_temperature_cutoff_schedule hL ha
  let γ := Real.exp (5/4)-1
  let C := (2*(2+4*c)+1)*(2+γ)^2
  have hγ : 0 ≤ γ := sub_nonneg.mpr (Real.one_le_exp (by norm_num))
  refine ⟨C,by unfold C; positivity,?_⟩
  intro d N H n hN hn ν τ hν P _ κ _ s T B K hs hT hB hK hκ hCenter f₀ hf₀ hF μ f D R₀
    ρ _ hKL hKLK hE hBT hV π δ hδ hδ₁ η
  let U := sharedRawEnvelope (d := d) (N := N) (r := H)
  let e (w : SharedRawLatents d N H) (x : RawInputCube d) := f w x-f₀ x
  let Q := P ⊗ₘ κ
  let I := iid Q n
  let p (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss e S) T
  have hη : 0 ≤ η := Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hδ₁]))
  have hT₁ : 1 ≤ T := by linarith only [hs,hT]
  have hT₀ : 0 < T := zero_lt_one.trans_le hT₁
  have hsT : 8*s < T := by linarith only [hT]
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  obtain ⟨M,hBM,hM,hML⟩ := hCut n hK hB hη
  obtain ⟨hU₂,hTailI⟩ := hTail (d := d) (H := H) (τ := τ) hN hν hB hBM
  have hf : Measurable (fun z : SharedRawLatents d N H × RawInputCube d => f z.1 z.2) :=
    sharedRawCubeOutput_measurable (d := d) (N := N) (r := H)
  have he : Measurable (fun z : SharedRawLatents d N H × RawInputCube d => e z.1 z.2) :=
    hf.sub (hf₀.comp measurable_snd)
  have hU : ∀ w x, |e w x| ≤ U w+B := fun w x =>
    (abs_sub _ _).trans (add_le_add (sharedRawOutput_le_envelope w x.val) (hF x))
  have hUi : Measurable U := sharedRawEnvelope_measurable
  let k := (klDiv ρ μ).toReal
  let v := ∫ x,∫ w,(e w x)^2 ∂ρ ∂P
  let z := ∫ w,if M < U w then (U w+B)^2 else 0 ∂μ
  let E := Real.exp (k+(n:ℝ)*((Real.exp (3/2)-1)*v/T))*z
  let ℓ := (((n:ℝ)+2)^2)⁻¹
  have hℓ : 0 < ℓ := by unfold ℓ; positivity
  have hz₀ : 0 ≤ z := integral_nonneg fun w => by split_ifs <;> positivity
  have hv' : (n:ℝ)*(v/T) ≤ 1 := raw_fixed_temperature_sample_mismatch hn hT₁ hV
  have hE' : E ≤ ℓ*Real.exp (-η) := by
    let q := Real.exp (3/2)-1
    have hq : 0 ≤ q := sub_nonneg.mpr (Real.one_le_exp (by norm_num))
    have hB : k+(n:ℝ)*(q*v/T) ≤ K+q := by
      have h := mul_le_mul_of_nonneg_left hv' hq
      change k ≤ K at hKLK
      simp only [div_eq_mul_inv] at *
      nlinarith only [hKLK,h]
    calc
      E ≤ Real.exp (K+q)*z := mul_le_mul_of_nonneg_right (Real.exp_le_exp.mpr hB) hz₀
      _ ≤ Real.exp (K+q)*(L*Real.exp (-a*M^2)) :=
        mul_le_mul_of_nonneg_left hTailI (Real.exp_nonneg _)
      _ ≤ _ := by rw [← mul_assoc,mul_comm ℓ]; exact hML.trans_eq (div_eq_mul_inv _ _)
  have hBound := raw_fixed_temperature_confidence_cutoff μ ρ P κ hκ hs hT₀ hsT hn he hUi (M := M)
    hU hU₂ hBT hE hKL hℓ hE'
  have hRate := raw_fixed_temperature_numeric_confidence_rate hn hT₁ hK hsT.le hB hBM hc hη hM hKLK hV
  let L₀ := C*(K+η)*(T+K+rawSampleLog n+B^2+η)/n
  have hProb : I.real {S | L₀ < ∫ w,∫ x,(e w x)^2 ∂P ∂p S} ≤ 3*Real.exp (-η) :=
    (measureReal_mono (fun _ h => lt_of_le_of_lt hRate h)).trans hBound
  let F (S : Fin n → RawInputCube d × ℝ) := fun i => rawFixedShiftLabel f₀ (S i)
  have hFm : Measurable F := measurable_pi_lambda _ fun i =>
    (raw_fixed_shift_label_measurable hf₀).comp (measurable_pi_apply i)
  have hMap : I.map F = iid D n := raw_fixed_shift_label_iid Q hf₀ n
  letI : IsProbabilityMeasure D := Measure.isProbabilityMeasure_map
    (raw_fixed_shift_label_measurable hf₀).aemeasurable
  have hRisk : Measurable (fun w => risk D (f w)) := adaptive_risk_measurable D f hf
  let R (S : Fin n → RawInputCube d × ℝ) := ∫ w,risk D (f w) ∂π S
  have hRpost : Measurable R := measurable_gibbs_integral μ (measurable_rawSampleLoss hf n)
    (fun _ => Finset.sum_nonneg fun _ _ => sq_nonneg _) (hRisk.comp measurable_fst) hT₀
  have hNoise := raw_conditional_noise_square_integrable P κ hκ
  have hFinal (S : Fin n → RawInputCube d × ℝ) :
      R (F S) = R₀+∫ w,∫ x,(e w x)^2 ∂P ∂p S :=
    raw_fixed_posterior_risk_shift μ P κ hNoise hCenter hf hf₀ hU hU₂ hT₀ S
  let A := {S | R₀+L₀ < R S}
  have hA : MeasurableSet A := measurableSet_lt measurable_const hRpost
  change (iid D n).real A ≤ δ
  rw [← hMap,MeasureTheory.measureReal_def,Measure.map_apply hFm hA,← MeasureTheory.measureReal_def]
  have hSet : F ⁻¹' A = {S | L₀ < ∫ w,∫ x,(e w x)^2 ∂P ∂p S} := by
    ext S
    change R₀+L₀ < R (F S) ↔ _
    rw [hFinal,add_lt_add_iff_left]
    rfl
  rw [hSet]
  apply hProb.trans
  have hη' : Real.exp (-η) = δ/4 := by
    unfold η
    rw [Real.exp_neg,Real.exp_log (by positivity),inv_div]
  rw [hη']
  linarith only [hδ]

end
end NeuralGeneralization.Agnostic
