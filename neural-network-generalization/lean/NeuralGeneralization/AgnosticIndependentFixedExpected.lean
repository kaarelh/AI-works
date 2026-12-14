import NeuralGeneralization.AgnosticIndependentFixedCutoff
import NeuralGeneralization.AgnosticRawFixedTemperatureNative

/-! Fixed-temperature population comparison for the actual independent
network prior under conditionally sub-Gaussian centered label noise. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal BigOperators ProbabilityTheory
noncomputable section
set_option backward.isDefEq.respectTransparency false

theorem independent_fixed_temperature_expected {d N H n : ℕ} (hN : 0 < N) (hn : 0 < n) {c p θ : ℝ}
    (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) :
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
        (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
      ∀ {s T B K : ℝ}, 0 ≤ s → 8*s+1 ≤ T → 0 ≤ B → 1 ≤ K →
      RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
      ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ B) →
      let μ := independentNetworkPrior (independentFanIn d N H) N c p θ
      let f (w : IndependentDenseLatents d N H) (x : RawInputCube d) := independentDenseOutput w x.val
      let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
      let R₀ := ∫ z,z.2^2 ∂(P ⊗ₘ κ)
      ∀ (ρ : Measure (IndependentDenseLatents d N H)) [IsProbabilityMeasure ρ],
      klDiv ρ μ ≠ ∞ → (klDiv ρ μ).toReal ≤ K →
      (∀ᵐ w ∂ρ, ∀ x, |f w x-f₀ x| ≤ 7*B) → (7*B)^2 ≤ T →
      (∫ x,∫ w,(f w x-f₀ x)^2 ∂ρ ∂P) ≤ ((n:ℝ)^4)⁻¹ →
      let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) T
      (∫ S,∫ w,risk D (f w) ∂π S ∂iid D n) ≤
        R₀+13*K*(T+(linearFixedCutoff (((2:ℝ)^θ)^4) K B 0 n)^2)/n := by
  intro P _ κ _ s T B K hs hT hB hK hκ hCenter f₀ hf₀ hF μ f D R₀ ρ _ hKL hKLK hE hBT hV π
  let U := independentReadoutEnvelope (d := d) (N := N) (r := H)
  let e (w : IndependentDenseLatents d N H) (x : RawInputCube d) := f w x-f₀ x
  let Q := P ⊗ₘ κ
  let I := iid Q n
  let p (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss e S) T
  have hT₁ : 1 ≤ T := by linarith only [hs,hT]
  have hT₀ : 0 < T := zero_lt_one.trans_le hT₁
  have hsT : 8*s < T := by linarith only [hT]
  letI : IsProbabilityMeasure μ := independent_dense_prior_probability hN hc hp hθ
  let A := ((2:ℝ)^θ)^4
  let M := linearFixedCutoff A K B 0 n
  have hf : Measurable (fun z : IndependentDenseLatents d N H × RawInputCube d => f z.1 z.2) :=
    independent_dense_output_measurable.comp (measurable_fst.prodMk (measurable_subtype_coe.comp measurable_snd))
  have hUi : Measurable U := by unfold U independentReadoutEnvelope; fun_prop
  have h₀ w : 0 ≤ U w := add_nonneg (abs_nonneg _) (Finset.sum_nonneg fun _ _ => abs_nonneg _)
  obtain ⟨hI₀,hExp₀⟩ := independent_native_envelope_mgf (d := d) (r := H) hN hc hp hθ
    (by norm_num : (0:ℝ) ≤ 1/2) (by norm_num : (1/2:ℝ) < 1)
  norm_num only [show (1/(1-1/2):ℝ) = 2 by norm_num] at hExp₀
  obtain ⟨hBM,hU₂,hTail⟩ := linear_fixed_cutoff_tail μ U hUi h₀ (by positivity : 0 < A)
    hI₀ hExp₀ hn hK hB (le_rfl : (0:ℝ) ≤ 0) hKLK hT₁ hV
  have he : Measurable (fun z : IndependentDenseLatents d N H × RawInputCube d => e z.1 z.2) :=
    hf.sub (hf₀.comp measurable_snd)
  have hU : ∀ w x, |e w x| ≤ U w+B := fun w x =>
    (abs_sub _ _).trans (add_le_add (independent_dense_output_bound w x.val) (hF x))
  obtain ⟨hI,hBnd⟩ := raw_fixed_temperature_expected_cutoff μ ρ P κ hκ hs hT₀ hsT hCenter hn he
    hUi (M := M) hU hU₂ (show 0 ≤ 7*B by positivity) hBT hE hKL
  let k := (klDiv ρ μ).toReal
  let v := ∫ x,∫ w,(e w x)^2 ∂ρ ∂P
  let z := ∫ w,if M < U w then (U w+B)^2 else 0 ∂μ
  let E := Real.exp (k+(n:ℝ)*((Real.exp (3/2)-1)*v/T))*z
  have hE' : E ≤ (((n:ℝ)+2)^2)⁻¹ := by simpa only [neg_zero,Real.exp_zero,mul_one] using hTail
  have hRate := raw_fixed_temperature_numeric_cutoff hn hT₁ hK hsT.le hB hBM le_rfl (sq_nonneg M)
    (by simp : M^2 ≤ 1*M^2) hKLK hV hE'
  have hR : (∫ S,∫ w,∫ x,(e w x)^2 ∂P ∂p S ∂I) ≤
      13*K*(T+M^2)/n := hBnd.trans (by norm_num at hRate ⊢; exact hRate)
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
