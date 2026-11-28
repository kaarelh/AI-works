import NeuralGeneralization.AgnosticRawFixedTemperatureCompilerLaws
import NeuralGeneralization.AgnosticRawFixedTemperatureNativeConfidence

/-! The fixed-temperature theorem with the compiler supplied as a
comparison law. Both bounds use the same raw posterior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ProbabilityTheory ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4800000

def RawRealizableFixedTemperatureBound (d N H n : ℕ) (ν a θ T B K C : ℝ)
    (P : Measure (RawInputCube d)) (κ : Kernel (RawInputCube d) ℝ) (f₀ : RawInputCube d → ℝ) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
  let R₀ := ∫ z,z.2^2 ∂(P ⊗ₘ κ)
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) T
  let R (S : Fin n → RawInputCube d × ℝ) := ∫ w,risk D (f w) ∂π S
  (∀ S,risk D (rawMean (π S) f) ≤ R S) ∧
    (∫ S,R S ∂iid D n) ≤ R₀+C*K*(T+K+rawSampleLog n+B^2)/n ∧
    ∀ {δ : ℝ}, 0 < δ → δ < 1/2 →
      let η := Real.log (4/δ)
      (iid D n).real {S | R₀+C*(K+η)*(T+K+rawSampleLog n+B^2+η)/n < R S} ≤ δ

theorem shared_raw_realizable_from_comparison {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C > (0:ℝ), ∀ {d N H n : ℕ}, 0 < N → 0 < n → ∀ {ν a : ℝ}, 0 < ν →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
        (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
      ∀ {s T B K : ℝ}, 0 ≤ s → 8*s+1 ≤ T → (7*B)^2 ≤ T → 0 ≤ B → 1 ≤ K →
        RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
        ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ B) →
        RawRealizableComparisonLaw d N H n ν a θ B K P f₀ →
        RawRealizableFixedTemperatureBound d N H n ν a θ T B K C P κ f₀ := by
  obtain ⟨C₁,hC₁,hExpected⟩ := shared_raw_fixed_temperature_expected hθ hθ₁
  obtain ⟨C₂,hC₂,hConfidence⟩ := shared_raw_fixed_temperature_confidence hθ hθ₁
  let C := max C₁ C₂
  refine ⟨C,hC₁.trans_le (le_max_left _ _),?_⟩
  intro d N H n hN hn ν a hν P _ κ _ s T B K hs hT hTB hB hK hκ hCenter f₀ hf₀ hF hLaw
  obtain ⟨ρ,hρ,hKL,hKLK,hE,hApp⟩ := hLaw
  letI : IsProbabilityMeasure ρ := hρ
  let μ := sharedRawPrior d N H ν a θ
  let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  let R₀ := ∫ z,z.2^2 ∂(P ⊗ₘ κ)
  let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) T
  let R (S : Fin n → RawInputCube d × ℝ) := ∫ w,risk D (f w) ∂π S
  have hT₀ : 0 < T := by linarith only [hs,hT]
  have hQ : 0 ≤ T+K+rawSampleLog n+B^2 := by linarith only [hT₀,hK,raw_sample_log_ge_one n,sq_nonneg B]
  have hK₀ : 0 ≤ K := zero_le_one.trans hK
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  letI : IsProbabilityMeasure D := Measure.isProbabilityMeasure_map
    (raw_fixed_shift_label_measurable hf₀).aemeasurable
  have hf : Measurable (fun p : SharedRawLatents d N H × RawInputCube d => f p.1 p.2) :=
    sharedRawCubeOutput_measurable (d := d) (N := N) (r := H)
  have hMean (S : Fin n → RawInputCube d × ℝ) : risk D (rawMean (π S) f) ≤ R S := by
    let L (z : SharedRawLatents d N H × (Fin n → RawInputCube d × ℝ)) := rawSampleLoss f z.2 z.1
    have hL : Measurable L := measurable_rawSampleLoss hf n
    let ψ (w : SharedRawLatents d N H) := (w,S)
    have hψ : Measurable ψ := measurable_id.prodMk measurable_const
    have hLS : Measurable (rawSampleLoss f S) := by
      change Measurable (L ∘ ψ)
      exact hL.comp hψ
    have hLS₀ (w : SharedRawLatents d N H) : 0 ≤ rawSampleLoss f S w :=
      Finset.sum_nonneg fun _ _ => sq_nonneg _
    letI : IsProbabilityMeasure (π S) := gibbs_probability μ hLS hLS₀ hT₀
    let U := sharedRawEnvelope (d := d) (N := N) (r := H)
    obtain ⟨A,hA,hMom⟩ := sharedRawEnvelope_uniform_moments hθ hθ₁
    have hUI : Integrable (fun w => (U w)^2) μ := by
      simpa only [Nat.mul_one] using
        (hMom (d := d) (N := N) (r := H) hN (α := ν) (a := a) hν (k := 1) (by decide)).1
    have hUP : Integrable (fun w => (U w)^2) (π S) := integrable_gibbs μ hLS hLS₀ hT₀ hUI
    have hY := raw_fixed_shift_label_square_integrable (P ⊗ₘ κ)
      (raw_conditional_noise_square_integrable P κ hκ) hf₀ hF
    have hJ := (raw_sieve_prior_risk_integrable (π S) D hY f hf U
      (fun w x => sharedRawOutput_le_envelope w x.val) hUP).1
    exact (rawMean_le_expected_risk_joint (π S) D f hf hJ).2
  refine ⟨hMean,?_,?_⟩
  · have h := hExpected hN hn (τ := a) hν P κ hs hT hB hK hκ hCenter hf₀ hF ρ hKL hKLK hE hTB hApp
    apply h.trans
    apply add_le_add_right
    exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_right (le_max_left _ _) hK₀) hQ) (Nat.cast_nonneg _)
  · intro δ hδ hδ₁ η
    have hη : 0 ≤ η := Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hδ₁]))
    have h := hConfidence hN hn (τ := a) hν P κ hs hT hB hK hκ hCenter hf₀ hF ρ hKL hKLK hE hTB hApp hδ hδ₁
    have hBound : R₀+C₂*(K+η)*(T+K+rawSampleLog n+B^2+η)/n ≤
        R₀+C*(K+η)*(T+K+rawSampleLog n+B^2+η)/n := by
      apply add_le_add_right
      exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right
        (mul_le_mul_of_nonneg_right (le_max_right _ _) (add_nonneg hK₀ hη)) (add_nonneg hQ hη))
        (Nat.cast_nonneg _)
    exact (measureReal_mono (fun S hS => lt_of_le_of_lt hBound hS)).trans h

end
end NeuralGeneralization.Agnostic
