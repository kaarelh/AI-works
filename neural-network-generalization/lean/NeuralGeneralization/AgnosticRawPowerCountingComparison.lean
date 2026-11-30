import NeuralGeneralization.AgnosticRawCountingTrace
import NeuralGeneralization.AgnosticSharedRawPowerStack

/-! Conditional comparison on the counting stack with the normalized power readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 4300000
set_option backward.isDefEq.respectTransparency false

def sharedRawPowerOutput {d N r : ℕ} (p : ℝ) (w : SharedRawLatents d N r) (x : RealInput d) : ℝ :=
  normalizedPowerReadout p (w.1.2,w.2) (sharedRawHiddenOutput w.1.1 x)

theorem sharedRawPowerOutput_measurable {d N r : ℕ} {p : ℝ} (hp : 1 < p) :
    Measurable (fun wx : SharedRawLatents d N r × RealInput d => sharedRawPowerOutput p wx.1 wx.2) := by
  let h (wx : SharedRawLatents d N r × RealInput d) := sharedRawHiddenOutput wx.1.1.1 wx.2
  have hH : Measurable h := measurable_sharedRawHiddenOutput
    (measurable_fst.comp (measurable_fst.comp measurable_fst)) measurable_snd
  change Measurable (fun wx : SharedRawLatents d N r × RealInput d => wx.1.2 0+
    ∑ i, ((normalizedGamma wx.1.1.2 i)^(powerReadoutExponent p)*wx.1.2 i.succ)*h wx i)
  apply ((measurable_pi_apply 0).comp (measurable_snd.comp measurable_fst)).add
  apply Finset.measurable_sum
  intro i _
  apply Measurable.mul _ ((measurable_pi_apply i).comp hH)
  apply Measurable.mul _ ((measurable_pi_apply i.succ).comp (measurable_snd.comp measurable_fst))
  exact (Real.continuous_rpow_const (powerReadoutExponent_pos hp).1.le).measurable.comp
    ((measurable_normalizedGamma i).comp (measurable_snd.comp (measurable_fst.comp measurable_fst)))

theorem shared_raw_power_counting_comparison {ν a θ p : ℝ} (hν : 1 < ν) (ha : 0 < a)
    (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hp : 1 < p) :
    ∃ (C : SharedRawWindowConstants) (q : ℝ), 0 < q ∧ ∀ {d N r : ℕ} (P : RawCountingTrace d r),
      (∀ j, 0 < P.width j) → (∀ j, P.width j ≤ N) →
      ∀ (gain δ : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
        (B ε : Fin (r+1) → ℝ) (er : ℝ),
      let T := P.markerTeacher gain v b
      let μ := sharedRawPowerPrior d N r ν a θ p
      let L := sharedRawPowerWindowMass C ν θ p q T B ε er
        ((2:ℝ)^p*((2:ℝ)^(p-1)*(readoutVariation v)^p+|b|^p))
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
        (∀ᵐ w ∂ρ, ∀ x : RealInput d, |sharedRawPowerOutput p w x| ≤ E+(|b|+readoutVariation v)) ∧
        ∀ᵐ w ∂ρ, ∀ x : Cube d,
          |sharedRawPowerOutput p w (fun j => labelReal (x j))-P.idealReadout v b x| ≤ E+readoutVariation v*δ := by
  obtain ⟨C,q,hq,hC⟩ := shared_raw_power_stack_window_mass hν ha hθ hθ₁ hp
  refine ⟨C,q,hq,?_⟩
  intro d N r P hm hmN gain δ v b B ε er T μ L E hGain hExp hB hCap₀ hCapb hCapx hε her
    hNoise₀ hNoise hF₀ hF
  let U := ⋃ z : SharedRawPlacements T N, sharedRawStackPowerWindows T
    (sharedRawPlacementEmbedding T hm z) p C.hiddenBackground C.readoutBackground ε er
  have hU : MeasurableSet U := MeasurableSet.iUnion fun _ => sharedRawStackPowerWindows_measurable hp _ _ _ _ _ _
  have hN := (hm 0).trans_le (hmN 0)
  letI : IsProbabilityMeasure μ := sharedRawPowerPrior_probability hN (zero_lt_one.trans hν) hθ hp.le
  obtain ⟨hL,hLu⟩ := hC T hm hmN B ε hB hCap₀ hCapb hCapx hε er her
  change L ≤ μ.real U at hLu
  have hU₀ : μ U ≠ 0 := by
    intro h
    have hPos := hL.trans_le hLu
    rw [Measure.real,h,ENNReal.toReal_zero] at hPos
    exact hPos.false
  let ρ := cond μ U
  letI : IsProbabilityMeasure ρ := cond_isProbabilityMeasure hU₀
  have hStable (w : SharedRawLatents d N r) (z : SharedRawPlacements T N)
      (hz : w ∈ sharedRawStackPowerWindows T (sharedRawPlacementEmbedding T hm z) p
        C.hiddenBackground C.readoutBackground ε er) (x : RealInput d) :
      |sharedRawPowerOutput p w x-(b+∑ j, v j*sharedRawHiddenOutput w.1.1 x
        (sharedRawPlacementEmbedding T hm z (Fin.last r) j))| ≤ E :=
    biased_variation_power_stability hp (hm _) _ v b C.readoutBackground er her.1 her.2 hz.2.2
      _ (sharedRawHiddenOutput_bounded _ _)
  refine ⟨ρ,inferInstance,?_,?_,?_⟩
  · rw [RobustPosterior.klDiv_cond_eq μ U hU hU₀]
    exact ENNReal.ofReal_le_ofReal (neg_le_neg (Real.log_le_log hL hLu))
  · filter_upwards [ae_cond_mem (μ := μ) hU] with w hw
    obtain ⟨z,hz⟩ := mem_iUnion.mp hw
    intro x
    let y := b+∑ j, v j*sharedRawHiddenOutput w.1.1 x
      (sharedRawPlacementEmbedding T hm z (Fin.last r) j)
    have hy : |y| ≤ |b|+readoutVariation v := by
      unfold y
      apply (abs_add_le _ _).trans
      refine add_le_add le_rfl ((Finset.abs_sum_le_sum_abs _ _).trans ?_)
      exact Finset.sum_le_sum fun j _ => by
        rw [abs_mul]
        exact mul_le_of_le_one_right (abs_nonneg _) (sharedRawHiddenOutput_bounded _ _ _)
    simpa only [sub_zero] using (abs_sub_le (sharedRawPowerOutput p w x) y 0).trans
      (add_le_add (hStable w z hz x) (show |y-0| ≤ |b|+readoutVariation v by simpa only [sub_zero] using hy))
  · filter_upwards [ae_cond_mem (μ := μ) hU] with w hw
    obtain ⟨z,hz⟩ := mem_iUnion.mp hw
    let e := sharedRawPlacementEmbedding T hm z
    intro x
    have hNear := raw_counting_trace_bits_from_hidden_windows P e B ε hGain hExp
      (fun j => (hε j).2.trans (by norm_num)) hNoise₀ hNoise hF₀ hF
      (fun s i j => hCapx s (i,j)) w hz.1 hz.2.1 x (Fin.last r)
    simp only [sharedRawHiddenPrefix_last] at hNear
    let y := fun k => labelReal (x k)
    let f := fun j => sharedRawHiddenOutput w.1.1 y (e (Fin.last r) j)
    apply (abs_sub_le _ (b+∑ j, v j*f j) _).trans
    apply add_le_add (hStable w z hz y)
    unfold RawCountingTrace.idealReadout
    rw [add_sub_add_left_eq_sub,← Finset.sum_sub_distrib]
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    unfold readoutVariation
    rw [Finset.sum_mul]
    exact Finset.sum_le_sum fun j _ => by
      rw [← mul_sub,abs_mul]
      exact mul_le_mul_of_nonneg_left (hNear j) (abs_nonneg _)

end
end NeuralGeneralization.Agnostic
