import NeuralGeneralization.AgnosticReadoutStability
import NeuralGeneralization.RobustPosteriorConditioning

/-! A comparison law for the actual latent prior with the prescribed
normalized readout. Its KL bound is independent of the learner width. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Function Set
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 3900000
set_option backward.isDefEq.respectTransparency false

theorem shared_raw_readout_comparison {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ K c k : ℝ, 0 < K ∧ 0 < c ∧ 0 < k ∧ ∀ {d N r m : ℕ} (hm : 0 < m), m ≤ N →
      ∀ {α σ : ℝ}, 0 < α → ∀ (v : Fin m → ℝ) (b ε : ℝ), 0 < ε → ε ≤ 1/(4*(m:ℝ)) →
      let μ := sharedRawPrior d N r α σ θ
      let B := (k*ε/(2*(m:ℝ)))^m * ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^2/2)^θ)*
          (standardNormalMarker*ε)^(m+1)*Real.exp (-(2*(readoutVariation v)^2+b^2)))
      ∃ ρ : Measure (SharedRawLatents d N r), IsProbabilityMeasure ρ ∧
        klDiv ρ μ ≤ ENNReal.ofReal (-Real.log B) ∧
        ∀ᵐ w ∂ρ, ∃ z : GammaPlacementChoices m N,
          (w.1.2,w.2) ∈ biasedVariationReadoutEvent (gammaPlacementEmbedding hm z) v b K ε ∧
          ∀ x : BatchTwoContinuous.RealInput d,
            |sharedRawOutput w x-(b+∑ j, v j*sharedRawHiddenOutput w.1.1 x (gammaPlacementEmbedding hm z j))| ≤
              variationReadoutErrorCap m (readoutVariation v) K*ε := by
  obtain ⟨K,c,k,hK,hc,hk,hMass⟩ := balanced_variation_readout_mass hθ hθ₁
  refine ⟨K,c,k,hK,hc,hk,?_⟩
  intro d N r m hm hmN α σ hα v b ε hε hεm μ B
  have hN := hm.trans_le hmN
  let f := fun w : SharedRawLatents d N r => (w.1.2,w.2)
  let R := balancedVariationReadoutEvent (N := N) hm v b K ε
  let E := f ⁻¹' R
  have hR : MeasurableSet R := MeasurableSet.iUnion fun _ => biasedVariationReadoutEvent_measurable _ _ _ _ _
  have hF : MeasurePreserving f μ (sharedReadoutPrior N θ) := sharedRawPrior_readout_marginal hN hα hθ
  have hE : MeasurableSet E := hR.preimage hF.measurable
  have hB : 0 < B := by unfold B; positivity [standardNormalMarker_pos]
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hα hθ
  have hM : B ≤ μ.real E := by
    have h := hMass hm hmN v b ε hε hεm
    change B ≤ (sharedReadoutPrior N θ).real R at h
    change B ≤ (μ (f ⁻¹' R)).toReal
    rw [← Measure.map_apply hF.measurable hR,hF.map_eq]
    exact h
  have hE₀ : μ E ≠ 0 := by
    intro h
    have hp := hB.trans_le hM
    rw [Measure.real,h,ENNReal.toReal_zero] at hp
    exact hp.false
  let ρ := cond μ E
  letI : IsProbabilityMeasure ρ := cond_isProbabilityMeasure hE₀
  refine ⟨ρ,inferInstance,?_,?_⟩
  · rw [RobustPosterior.klDiv_cond_eq μ E hE hE₀]
    exact ENNReal.ofReal_le_ofReal (neg_le_neg (Real.log_le_log hB hM))
  filter_upwards [ae_cond_mem (μ := μ) hE] with w hw
  change f w ∈ R at hw
  obtain ⟨z,hz⟩ := mem_iUnion.mp hw
  exact ⟨z,hz,fun x => sharedRawOutput_readout_stability hm _ v b K ε hε hεm w hz x⟩

end
end NeuralGeneralization.Agnostic
