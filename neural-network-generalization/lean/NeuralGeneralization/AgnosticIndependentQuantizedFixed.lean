import NeuralGeneralization.AgnosticIndependentQuantized
import NeuralGeneralization.AgnosticIndependentEntropy
import NeuralGeneralization.AgnosticIndependentFixedExpected
import NeuralGeneralization.AgnosticIndependentFixedConfidence
import NeuralGeneralization.AgnosticRawFixedTemperatureRealizable

/-! Compiler-supplied comparison for fixed-temperature regression with
centered sub-Gaussian noise, including posterior-average and mean risk. -/
namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate BatchTwoContinuous MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal BigOperators ProbabilityTheory
noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2500000

theorem raw_native_mean_risk_le_average {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (μ : Measure W) [IsProbabilityMeasure μ] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun z => z.2^2) D) (f : W → X → ℝ) (hf : Measurable (fun z : W × X => f z.1 z.2))
    (U : W → ℝ) (hUF : ∀ w x, |f w x| ≤ U w) (hU₂ : Integrable (fun w => (U w)^2) μ)
    {n : ℕ} {T : ℝ} (hT : 0 < T) (S : Fin n → X × ℝ) :
    let π := gibbs μ (rawSampleLoss f S) T
    risk D (rawMean π f) ≤ ∫ w,risk D (f w) ∂π := by
  intro π
  let L := fun z : W × (Fin n → X × ℝ) => rawSampleLoss f z.2 z.1
  have hLS : Measurable L := measurable_rawSampleLoss hf n
  have hL : Measurable (rawSampleLoss f S) := by
    change Measurable (L ∘ fun w => (w,S))
    exact hLS.comp (measurable_id.prodMk measurable_const)
  have hL₀ (w) : 0 ≤ rawSampleLoss f S w := Finset.sum_nonneg fun _ _ => sq_nonneg _
  letI : IsProbabilityMeasure π := gibbs_probability μ hL hL₀ hT
  have hUI := integrable_gibbs μ hL hL₀ hT hU₂
  have hJoint := (raw_sieve_prior_risk_integrable π D hY f hf U hUF hUI).1
  exact (rawMean_le_expected_risk_joint π D f hf hJoint).2

theorem independent_quantized_fixed_temperature {c p θ : ℝ} (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) :
    ∃ k g q : ℝ, 0 < k ∧ 0 < g ∧ 0 < q ∧ ∀ {d J r N m : ℕ}, 0 < N →
      ∀ (P : RawCountingTrace (d*J) r) (sh : Fin d → ℝ) {ρ δA δ G M : ℝ},
      (∀ i, |sh i| ≤ 1/2) → 0 < ρ → ρ ≤ 1/4 → 0 < δA →
      δA ≤ ρ/(1000000*(2:ℝ)^J*((J:ℝ)+1)) → δA ≤ δ → δ ≤ 1 → 0 < G →
      2*Real.exp (-(3/2)*G) ≤ δ → (∀ i, ((P.first i).fanIn:ℝ)*δ ≤ 1/8) →
      (∀ s i, ((P.internal s i).fanIn:ℝ)*δ ≤ 1/8) → 1 ≤ M →
      ∀ (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ), |b|+readoutVariation v ≤ 4*M →
      let H := rawQuantizedDepth J r
      let τ := rawQuantizerScale J ρ
      let T := rawQuantizedMarkerTeacher P sh τ (rawQuantizerGain ρ δA) G v b
      let ε := fun s : Fin (H+1) => independentPrecision d m (if s.val ≤ 2*J then τ^3 else G/8)
      let er := independentPrecision 0 m δ
      (∀ s, T.width s ≤ m) → ∀ e : ∀ s, Fin (T.width s) ↪ Fin N,
      ∀ (Pₓ : Measure (RawInputCube d)) [IsProbabilityMeasure Pₓ] (target : RawInputCube d → ℝ),
      Measurable target → (∀ x, |target x| ≤ M) →
      ∀ (E : Set (RawInputCube d)) {u ξ : ℝ}, MeasurableSet E → Pₓ.real Eᶜ ≤ ξ →
      (∀ x ∈ E, x ∈ rawQuantizerGoodSet J sh ρ) →
      (∀ x ∈ E, |P.idealReadout v b (rawQuantizedCube J sh x.val)-target x| ≤ u) →
      let μ := independentNetworkPrior (independentFanIn d N H) N c p θ
      let K := max 1 (independentDenseEntropy k g q c p θ T e ε er)
      ∀ (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ] {s temp : ℝ}, 0 ≤ s →
        RawConditionalSubGaussian Pₓ κ s → (∀ᵐ x ∂Pₓ, (∫ y : ℝ,y ∂κ x) = 0) →
        8*s+1 ≤ temp → (7*M)^2 ≤ temp → ∀ {n : ℕ}, 0 < n →
        (δ+readoutVariation v*δ+u)^2+(7*M)^2*ξ ≤ ((n:ℝ)^4)⁻¹ →
      let D := (Pₓ ⊗ₘ κ).map (rawFixedShiftLabel target)
      let R₀ := ∫ z,z.2^2 ∂(Pₓ ⊗ₘ κ)
      let f := fun (w : IndependentDenseLatents d N H) (x : RawInputCube d) => independentDenseOutput w x.val
      let π := fun S : Fin n → RawInputCube d × ℝ => gibbs μ (rawSampleLoss f S) temp
      let R := fun S => ∫ w,risk D (f w) ∂π S
      (∀ S, risk D (rawMean (π S) f) ≤ R S) ∧
      (∫ S,R S ∂iid D n) ≤ R₀+13*K*(temp+(linearFixedCutoff (((2:ℝ)^θ)^4) K M 0 n)^2)/n ∧
      ∀ {ζ : ℝ}, 0 < ζ → ζ < 1/2 →
        let η := Real.log (4/ζ)
        (iid D n).real {S | R₀+13*(2+(Real.exp (5/4)-1))*(K+η)*
          (temp+(linearFixedCutoff (((2:ℝ)^θ)^4) K M η n)^2)/n < R S} ≤ ζ := by
  obtain ⟨k,g,q,hk,hg,hq,hComp⟩ := independent_quantized_comparison hc hp hθ
  refine ⟨k,g,q,hk,hg,hq,?_⟩
  intro d J r N m hN P sh ρ δA δ G M hSh hρ hρ₁ ha ha₁ haδ hδ₁ hG hExp hFirst hStep hM v b hV
    H τ T ε er hm e Pₓ _ target ht hTarget E u ξ hE hMass hGood hApprox μ K κ _ s temp hs hκ hCenter hT hTB n hn hAcc D R₀ f π R
  letI : IsProbabilityMeasure μ := independent_dense_prior_probability hN hc hp hθ
  letI : IsProbabilityMeasure D := Measure.isProbabilityMeasure_map (raw_fixed_shift_label_measurable ht).aemeasurable
  obtain ⟨law,hl,hKL,hW⟩ := hComp hN P sh hSh hρ hρ₁ ha ha₁ haδ hδ₁ hG hExp hFirst hStep hM v b hV
    hm e Pₓ target ht hTarget E hE hMass hGood hApprox
  letI : IsProbabilityMeasure law := hl
  let U := independentReadoutEnvelope (d := d) (N := N) (r := H)
  have hτ : 0 < τ := (rawQuantizer_calibration (t := J) hρ hρ₁ ha ha₁).1
  have hε (i : Fin (H+1)) : 0 < ε i := by
    apply (independent_precision_bounds _ _ _).1.1
    split <;> positivity
  have her : 0 < er := (independent_precision_bounds _ _ (ha.trans_le haδ)).1.1
  rw [independent_dense_entropy_eq hN hk hg hq hc hθ T e hε her] at hKL
  have hFin := ne_top_of_le_ne_top ENNReal.ofReal_ne_top hKL
  have hK : 1 ≤ K := le_max_left _ _
  have hCost : (klDiv law μ).toReal ≤ K :=
    (ENNReal.toReal_mono ENNReal.ofReal_ne_top (hKL.trans (ENNReal.ofReal_le_ofReal (le_max_right 1 _)))).trans_eq
      (ENNReal.toReal_ofReal (zero_le_one.trans hK))
  have hf : Measurable (fun z : IndependentDenseLatents d N H × RawInputCube d => f z.1 z.2) :=
    independent_dense_output_measurable.comp (measurable_fst.prodMk (measurable_subtype_coe.comp measurable_snd))
  have hU : Measurable U := by unfold U independentReadoutEnvelope; fun_prop
  have hu w : 0 ≤ U w := add_nonneg (abs_nonneg _) (Finset.sum_nonneg (fun _ _ => abs_nonneg _))
  have hBound w (x : RawInputCube d) : |f w x| ≤ U w := independent_dense_output_bound w x.val
  obtain ⟨hi,hInt⟩ := independent_native_envelope_mgf (d := d) (r := H) hN hc hp hθ
    (by norm_num : (0:ℝ) ≤ 1/2) (by norm_num : (1/2:ℝ) < 1)
  norm_num only [show (1/(1-1/2):ℝ) = 2 by norm_num] at hInt
  have hCap : ∀ᵐ w ∂law, ∀ x, |f w x-target x| ≤ 7*M :=
    hW.mono fun w hw x => (abs_sub _ _).trans ((add_le_add ((hBound w x).trans hw.1) (hTarget x)).trans_eq (by ring))
  have hErr : Measurable (fun z : IndependentDenseLatents d N H × RawInputCube d => (f z.1 z.2-target z.2)^2) :=
    (hf.sub (ht.comp measurable_snd)).pow_const 2
  have hiErr : Integrable (fun z : IndependentDenseLatents d N H × RawInputCube d => (f z.1 z.2-target z.2)^2)
      (law.prod Pₓ) := by
    apply (integrable_const ((7*M)^2)).mono' hErr.aestronglyMeasurable
    filter_upwards [Measure.quasiMeasurePreserving_fst.ae hCap] with z hz
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hz z.2) 2
  have hApp : (∫ x,∫ w,(f w x-target x)^2 ∂law ∂Pₓ) ≤ ((n:ℝ)^4)⁻¹ := by
    rw [← integral_integral_swap hiErr]
    exact (integral_mono_ae hiErr.integral_prod_left (integrable_const _) (hW.mono fun w hw => hw.2)).trans
      (by simpa using hAcc)
  have hY := raw_fixed_shift_label_square_integrable (Pₓ ⊗ₘ κ) (raw_conditional_noise_square_integrable Pₓ κ hκ) ht hTarget
  have hT₀ : 0 < temp := by linarith only [hs,hT]
  have hU₂ := (raw_linear_exponential_tail μ U hU hu hi hInt).2.1
  refine ⟨?_,independent_fixed_temperature_expected hN hn hc hp hθ Pₓ κ hs hT (zero_le_one.trans hM) hK hκ hCenter ht hTarget
    law hFin hCost hCap hTB hApp,?_⟩
  · exact raw_native_mean_risk_le_average μ D hY f hf U hBound hU₂ hT₀
  · exact independent_fixed_temperature_confidence hN hn hc hp hθ Pₓ κ hs hT (zero_le_one.trans hM) hK hκ hCenter
      ht hTarget law hFin hCost hCap hTB hApp

end
end NeuralGeneralization.Agnostic
