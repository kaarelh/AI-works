import NeuralGeneralization.AgnosticRawQuantizedComparisonLaw
import NeuralGeneralization.AgnosticRawComparisonPopulation
import NeuralGeneralization.AgnosticSharedRawTemperature

/-! The deterministic-temperature oracle uses the native quantized
comparison law and its proved population approximation. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory InformationTheory Set
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7600000

theorem shared_raw_quantized_expected_comparison {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ (C : SharedRawWindowConstants) (m₀ Ctail : ℝ), 0 < m₀ ∧ 0 < Ctail ∧ m₀ = sharedRawSqrtScale hθ hθ₁ hK ∧
    ∀ {d J r S N n : ℕ}, 0 < d → 0 < n →
      ∀ (P : RawCountingTrace (d*J) r) (sh : RealInput d),
      (∀ i, |sh i| ≤ 1/2) →
      d*(J+1) ≤ S+1 → (∀ j, 0 < P.width j ∧ P.width j ≤ S+1) → S+1 ≤ N →
      (∀ i, (P.first i).fanIn ≤ S ∧ (P.first i).threshold ≤ S+1) →
      (∀ j i, (P.internal j i).fanIn ≤ S ∧ (P.internal j i).threshold ≤ S+1) →
      ∀ (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ) {ρ ζ M : ℝ},
      0 < ρ → ρ ≤ 1/4 → 0 < ζ → ζ ≤ 1 → 1 ≤ M → |b|+readoutVariation v ≤ 3*M →
      4*M ≤ Real.sqrt (m₀*Real.sqrt n) →
      let τ := rawQuantizerScale J ρ
      let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
      let S' := rawQuantizedProxySize S τ k
      let ζ' := rawQuantizedProxyTolerance τ ζ
      let H := rawQuantizedDepth J r
      let T := rawQuantizedMarkerTeacher P sh τ k (rawCountingGain S ζ) v b
      let μ := sharedRawPrior d N H ν a θ
      let z := fun w (x : RawInputCube d) => sharedRawOutput w x.val
      let temp := 256*m₀*Real.sqrt n
      let Λ := rawCountingWindowLog C ν θ d S' ζ' M
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p, Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        ∀ (g : RawInputCube d → ℝ), Measurable g → Integrable (fun p => (g p.1-p.2)^2) D →
        (∀ x, |g x| ≤ M) →
        ∀ (E : Set (RawInputCube d)) (u ξ : ℝ), MeasurableSet E → 0 ≤ u →
        E ⊆ rawQuantizerGoodSet J sh ρ → D.real (Prod.fst ⁻¹' E)ᶜ ≤ ξ →
        (∀ x ∈ E, |P.idealReadout v b (rawQuantizedCube J sh x.val)-g x| ≤ u) →
        (∫ S₀, risk D (rawMean (gibbs μ (rawSampleLoss z S₀) temp) z) ∂iid D n) ≤
          (Real.sqrt (risk D g)+Real.sqrt ((M*ζ/4+u)^2+25*M^2*ξ))^2+
            temp/(n+1)*(3*(sharedRawMarkerCount T:ℝ)*Λ+18*M^2)+Ctail/(n+1)^2 := by
  obtain ⟨C,hLaw⟩ := shared_raw_quantized_comparison_law hν ha hθ hθ₁
  let m₀ := sharedRawSqrtScale hθ hθ₁ hK
  obtain ⟨Ctail,hm₀,hTail,hOracle⟩ := (sharedRaw_supported_at_sqrt_temperature hθ hθ₁ hK).choose_spec
  refine ⟨C,m₀,Ctail,hm₀,hTail,rfl,?_⟩
  intro d J r S N n hd hn P sh hSh hAN hPN hN hF₀ hF v b ρ ζ M hρ hρ₁ hζ hζ₁ hM hVar hCut
    τ k S' ζ' H T μ z temp Λ D _ hY hY₂ g hg hgI hG E u ξ hE hu hSet hMass hApprox
  obtain ⟨π,hπ,hKL,hCap,hAp⟩ := hLaw hd P sh hSh hAN hPN hN hF₀ hF v b
    hρ hρ₁ hζ hζ₁ hM hVar D g hg hG E u ξ hE hu hSet hMass hApprox
  letI : IsProbabilityMeasure π := hπ
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have h₂ := (square_exponential_label_tail D hK hY hY₂ hM₀).1
  have hPop := (raw_comparison_law_population π D h₂ z sharedRawCubeOutput_measurable g hg hgI
    (A := (M*ζ/4+u)^2+25*M^2*ξ) (show 0 ≤ 4*M by positivity) hCap hAp).2
  have hKL₀ := ne_top_of_le_ne_top ENNReal.ofReal_ne_top hKL
  have hC : ∀ᵐ w ∂π, w ∈ sharedRawCubeCutoff (Real.sqrt (m₀*Real.sqrt n)) :=
    hCap.mono (fun _ hw x => (hw x).trans hCut)
  have hn' : 0 < N := (hPN 0).1.trans_le ((hPN 0).2.trans hN)
  have hh := hOracle hn' (zero_lt_one.trans hν) π D hY hY₂ hn hC hKL₀
  obtain ⟨hτ,_,_,_,_,_,_,_⟩ := rawQuantizer_calibration hρ hρ₁
    (rawQuantizedBitTolerance_properties J S hρ hζ).1
    (rawQuantizedBitTolerance_properties J S hρ hζ).2.2
  obtain ⟨_,hζ',hζ'_ζ,_,_⟩ := rawQuantizedProxy_bounds S (k := k) hτ hζ hζ₁
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S' hζ' (hζ'_ζ.trans hζ₁) hM₀).1
  have hCost : 0 ≤ 3*(sharedRawMarkerCount T:ℝ)*Λ+18*M^2 := by positivity
  have hPay := ENNReal.toReal_mono ENNReal.ofReal_ne_top hKL
  rw [ENNReal.toReal_ofReal hCost] at hPay
  exact hh.trans (add_le_add (add_le_add hPop
    (mul_le_mul_of_nonneg_left hPay (show 0 ≤ temp/(n+1) by unfold temp; positivity))) le_rfl)

end
end NeuralGeneralization.Agnostic
