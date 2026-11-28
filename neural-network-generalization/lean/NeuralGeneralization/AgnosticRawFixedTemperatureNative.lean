import NeuralGeneralization.AgnosticRawFixedTemperatureSchedule
import NeuralGeneralization.AgnosticRawFixedTemperatureData
import NeuralGeneralization.AgnosticAdaptiveLearner

/-! The expected fixed-temperature risk bound for the unmodified
Student-hidden prior and the original observed labels. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ProbabilityTheory ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2900000

theorem shared_raw_fixed_temperature_expected {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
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
      (∫ S,∫ w,risk D (f w) ∂π S ∂iid D n) ≤
        R₀+C*K*(T+K+rawSampleLog n+B^2)/n := by
  obtain ⟨L,a,hL,ha,hTail⟩ := shared_raw_fixed_temperature_square_tail hθ hθ₁
  obtain ⟨c,hc,hCut⟩ := raw_fixed_temperature_cutoff_schedule hL ha
  refine ⟨2*(2+4*c)+1,by linarith only [hc],?_⟩
  intro d N H n hN hn ν τ hν P _ κ _ s T B K hs hT hB hK hκ hCenter f₀ hf₀ hF μ f D R₀
    ρ _ hKL hKLK hE hBT hV π
  let U := sharedRawEnvelope (d := d) (N := N) (r := H)
  let e (w : SharedRawLatents d N H) (x : RawInputCube d) := f w x-f₀ x
  let Q := P ⊗ₘ κ
  let I := iid Q n
  let p (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss e S) T
  have hT₁ : 1 ≤ T := by linarith only [hs,hT]
  have hT₀ : 0 < T := zero_lt_one.trans_le hT₁
  have hsT : 8*s < T := by linarith only [hT]
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  obtain ⟨M,hBM,hM,hML⟩ := hCut n hK hB (le_rfl : (0:ℝ) ≤ 0)
  rw [add_zero] at hM
  rw [neg_zero,Real.exp_zero] at hML
  obtain ⟨hU₂,hTailI⟩ := hTail (d := d) (H := H) (τ := τ) hN hν hB hBM
  have hf : Measurable (fun z : SharedRawLatents d N H × RawInputCube d => f z.1 z.2) :=
    sharedRawCubeOutput_measurable (d := d) (N := N) (r := H)
  have he : Measurable (fun z : SharedRawLatents d N H × RawInputCube d => e z.1 z.2) :=
    hf.sub (hf₀.comp measurable_snd)
  have hU : ∀ w x, |e w x| ≤ U w+B := fun w x =>
    (abs_sub _ _).trans (add_le_add (sharedRawOutput_le_envelope w x.val) (hF x))
  have hUi : Measurable U := sharedRawEnvelope_measurable
  obtain ⟨hI,hBnd⟩ := raw_fixed_temperature_expected_cutoff μ ρ P κ hκ hs hT₀ hsT hCenter hn he
    hUi (M := M) hU hU₂ (show 0 ≤ 7*B by positivity) hBT hE hKL
  let k := (klDiv ρ μ).toReal
  let v := ∫ x,∫ w,(e w x)^2 ∂ρ ∂P
  let z := ∫ w,if M < U w then (U w+B)^2 else 0 ∂μ
  let E := Real.exp (k+(n:ℝ)*((Real.exp (3/2)-1)*v/T))*z
  have hz₀ : 0 ≤ z := integral_nonneg fun w => by split_ifs <;> positivity
  have hv' : (n:ℝ)*(v/T) ≤ 1 := raw_fixed_temperature_sample_mismatch hn hT₁ hV
  have hE' : E ≤ (((n:ℝ)+2)^2)⁻¹ := by
    let γ := Real.exp (3/2)-1
    have hγ : 0 ≤ γ := sub_nonneg.mpr (Real.one_le_exp (by norm_num))
    have hB : k+(n:ℝ)*(γ*v/T) ≤ K+γ := by
      have h := mul_le_mul_of_nonneg_left hv' hγ
      change k ≤ K at hKLK
      simp only [div_eq_mul_inv] at *
      nlinarith only [hKLK,h]
    calc
      E ≤ Real.exp (K+γ)*z := mul_le_mul_of_nonneg_right (Real.exp_le_exp.mpr hB) hz₀
      _ ≤ Real.exp (K+γ)*(L*Real.exp (-a*M^2)) :=
        mul_le_mul_of_nonneg_left hTailI (Real.exp_nonneg _)
      _ ≤ _ := by rw [← mul_assoc]; simpa only [one_div] using hML
  have hRate := raw_fixed_temperature_numeric_rate hn hT₁ hK hsT.le hB hBM hc hM hKLK hV hE'
  have hR : (∫ S,∫ w,∫ x,(e w x)^2 ∂P ∂p S ∂I) ≤
      (2*(2+4*c)+1)*K*(T+K+rawSampleLog n+B^2)/n := hBnd.trans hRate
  let F (S : Fin n → RawInputCube d × ℝ) := fun i => rawFixedShiftLabel f₀ (S i)
  have hFm : Measurable F := measurable_pi_lambda _ fun i =>
    (raw_fixed_shift_label_measurable hf₀).comp (measurable_pi_apply i)
  have hMap : I.map F = iid D n := raw_fixed_shift_label_iid Q hf₀ n
  letI : IsProbabilityMeasure D := Measure.isProbabilityMeasure_map
    (raw_fixed_shift_label_measurable hf₀).aemeasurable
  have hRisk : Measurable (fun w => risk D (f w)) := adaptive_risk_measurable D f hf
  have hRpost : Measurable (fun S => ∫ w,risk D (f w) ∂π S) :=
    measurable_gibbs_integral μ (measurable_rawSampleLoss hf n)
      (fun _ => Finset.sum_nonneg fun _ _ => sq_nonneg _) (hRisk.comp measurable_fst) hT₀
  have hNoise := raw_conditional_noise_square_integrable P κ hκ
  have hFinal (S : Fin n → RawInputCube d × ℝ) :
      (∫ w,risk D (f w) ∂π (F S)) = R₀+∫ w,∫ x,(e w x)^2 ∂P ∂p S :=
    raw_fixed_posterior_risk_shift μ P κ hNoise hCenter hf hf₀ hU hU₂ hT₀ S
  rw [← hMap,integral_map hFm.aemeasurable hRpost.aestronglyMeasurable]
  change (∫ S,∫ w,risk D (f w) ∂π (F S) ∂I) ≤ _
  simp_rw [hFinal]
  have hI' : Integrable (fun S => ∫ w,∫ x,(e w x)^2 ∂P ∂p S) I := hI
  rw [integral_add (integrable_const _) hI',integral_const,probReal_univ,one_smul]
  exact add_le_add_right hR R₀

end
end NeuralGeneralization.Agnostic
