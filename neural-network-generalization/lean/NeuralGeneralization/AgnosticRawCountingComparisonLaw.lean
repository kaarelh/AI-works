import NeuralGeneralization.AgnosticRawCountingTrace

/-! The complete selected Boolean counting stack is supported by a
literal conditional law of the native prior, with width-independent KL. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 4300000
set_option backward.isDefEq.respectTransparency false

theorem shared_raw_counting_comparison {ν a θ : ℝ} (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C : SharedRawWindowConstants, ∀ {d N r : ℕ} (P : RawCountingTrace d r),
      (∀ j, 0 < P.width j) → (∀ j, P.width j ≤ N) →
      ∀ (gain δ : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
        (B ε : Fin (r+1) → ℝ) (er : ℝ),
      let T := P.markerTeacher gain v b
      let μ := sharedRawPrior d N r ν a θ
      let L := sharedRawBalancedWindowMass C ν θ T B ε er
      let E := variationReadoutErrorCap (P.width (Fin.last r)) (readoutVariation v) C.readoutBackground*er
      0 ≤ gain → 2*Real.exp (-(3/2)*gain) ≤ δ →
      (∀ j, 0 ≤ B j) → (∀ p, |T.first p| ≤ B 0) →
      (∀ s i, |T.bias s i| ≤ B s.succ) → (∀ s p, |T.hidden s p| ≤ B s.succ) →
      (∀ j, ε j ∈ Ioc (0:ℝ) (1/4)) → er ∈ Ioc (0:ℝ) (1/(4*(P.width (Fin.last r):ℝ))) →
      (((d:ℝ)+1)*ε 0 ≤ gain/8) →
      (∀ s : Fin r, internalHiddenErrorCap (P.width s.castSucc) (P.width s.succ) (B s.succ)
        C.hiddenBackground*ε s.succ ≤ gain/8) →
      (∀ i, ((P.first i).fanIn:ℝ)*δ ≤ 1/8) →
      (∀ s i, ((P.internal s i).fanIn:ℝ)*δ ≤ 1/8) →
      ∃ ρ : Measure (SharedRawLatents d N r), IsProbabilityMeasure ρ ∧
        klDiv ρ μ ≤ ENNReal.ofReal (-Real.log L) ∧
        (∀ᵐ w ∂ρ, ∀ x : RealInput d, |sharedRawOutput w x| ≤ E+(|b|+readoutVariation v)) ∧
        ∀ᵐ w ∂ρ, ∀ x : Cube d,
          |sharedRawOutput w (fun j => labelReal (x j))-P.idealReadout v b x| ≤ E+readoutVariation v*δ := by
  obtain ⟨C,hC⟩ := shared_raw_stack_window_mass hν ha hθ hθ₁
  refine ⟨C,?_⟩
  intro d N r P hm hmN gain δ v b B ε er T μ L E hGain hExp hB hCap₀ hCapb hCapx hε her
    hNoise₀ hNoise hF₀ hF
  let U := sharedRawBalancedStackWindows (N := N) T hm C.hiddenBackground C.readoutBackground ε er
  have hU : MeasurableSet U := sharedRawBalancedStackWindows_measurable _ _ _ _ _ _
  have hN := (hm 0).trans_le (hmN 0)
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN (zero_lt_one.trans hν) hθ
  obtain ⟨hL,hLu⟩ := hC T hm hmN B ε hB hCap₀ hCapb hCapx hε er her
  change L ≤ μ.real U at hLu
  have hU₀ : μ U ≠ 0 := by
    intro h
    have hPos := hL.trans_le hLu
    rw [Measure.real,h,ENNReal.toReal_zero] at hPos
    exact hPos.false
  let ρ := cond μ U
  letI : IsProbabilityMeasure ρ := cond_isProbabilityMeasure hU₀
  refine ⟨ρ,inferInstance,?_,?_,?_⟩
  · rw [RobustPosterior.klDiv_cond_eq μ U hU hU₀]
    exact ENNReal.ofReal_le_ofReal (neg_le_neg (Real.log_le_log hL hLu))
  · filter_upwards [ae_cond_mem (μ := μ) hU] with w hw
    obtain ⟨z,hz⟩ := mem_iUnion.mp hw
    exact fun x => shared_raw_stack_readout_envelope T _ (hm _) her.1 her.2 w hz x
  · filter_upwards [ae_cond_mem (μ := μ) hU] with w hw
    obtain ⟨z,hz⟩ := mem_iUnion.mp hw
    let e := sharedRawPlacementEmbedding T hm z
    intro x
    have hNear := raw_counting_trace_bits P e v b B ε hGain hExp (fun j => (hε j).2.trans (by norm_num))
      hNoise₀ hNoise hF₀ hF (fun s i j => hCapx s (i,j)) w hz x (Fin.last r)
    simp only [sharedRawHiddenPrefix_last] at hNear
    exact raw_counting_trace_error P e v b (hm _) her.1 her.2 w hz x hNear

end
end NeuralGeneralization.Agnostic
