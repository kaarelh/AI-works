import NeuralGeneralization.AgnosticSharedRawBoundedStack
import NeuralGeneralization.AgnosticSupportedComparison

/-! The comparison measure is the actual native prior conditioned on
the balanced marked windows, independently of the loss and temperature. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6600000

theorem shared_raw_bounded_marker_window_law {ν a θ : ℝ} (hν : 1 < ν) (ha : 0 < a)
    (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C : SharedRawWindowConstants, ∀ {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
      (hm : ∀ j, 0 < T.width j), (∀ j, T.width j ≤ N) →
      ∀ (B ε : Fin (r+1) → ℝ) (er : ℝ),
      let μ := sharedRawBoundedReadoutPrior d N r ν a θ
      let L := sharedRawBoundedWindowMass C ν θ T B ε er
      let U := ⋃ z : SharedRawPlacements T N, sharedRawStackBoundedWindows T
        (sharedRawPlacementEmbedding T hm z) C.hiddenBackground ε er
      (∀ j, 0 ≤ B j) → (∀ p, |T.first p| ≤ B 0) →
      (∀ s i, |T.bias s i| ≤ B s.succ) → (∀ s p, |T.hidden s p| ≤ B s.succ) →
      (∀ j, ε j ∈ Ioc (0:ℝ) (1/4)) → er ∈ Ioc (0:ℝ) (1/(4*(T.width (Fin.last r):ℝ))) →
      (∀ j, 0 ≤ T.readout j) → (∑ j,T.readout j) < 1 → |T.readoutBias|+er ≤ 1 →
      er ≤ (1-∑ j,T.readout j)/(4*(T.width (Fin.last r):ℝ)) →
      ∃ ρ : Measure (SharedRawLatents d N r), IsProbabilityMeasure ρ ∧
        klDiv ρ μ ≤ ENNReal.ofReal (-Real.log L) ∧ ∀ᵐ w ∂ρ, w ∈ U := by
  obtain ⟨C,hC⟩ := shared_raw_bounded_stack_window_mass hν ha hθ hθ₁
  refine ⟨C,?_⟩
  intro d N r T hm hmN B ε er μ L U hB hFirst hBias hWeight hε her hV hSum hb hGap
  have hU : MeasurableSet U := MeasurableSet.iUnion fun _ => sharedRawStackBoundedWindows_measurable _ _ _ _ _
  have hN := (hm 0).trans_le (hmN 0)
  letI : IsProbabilityMeasure μ := sharedRawBoundedReadoutPrior_probability hN (zero_lt_one.trans hν) hθ
  obtain ⟨hL,hLU⟩ := hC T hm hmN B ε hB hFirst hBias hWeight hε hV hSum er her hb hGap
  change L ≤ μ.real U at hLU
  have hU₀ : μ U ≠ 0 := by
    intro he
    have hh := hL.trans_le hLU
    rw [Measure.real,he,ENNReal.toReal_zero] at hh
    exact hh.false
  let ρ := cond μ U
  letI : IsProbabilityMeasure ρ := cond_isProbabilityMeasure hU₀
  refine ⟨ρ,inferInstance,?_,ae_cond_mem (μ := μ) hU⟩
  rw [RobustPosterior.klDiv_cond_eq μ U hU hU₀]
  exact ENNReal.ofReal_le_ofReal (neg_le_neg (Real.log_le_log hL hLU))

end
end NeuralGeneralization.Agnostic
