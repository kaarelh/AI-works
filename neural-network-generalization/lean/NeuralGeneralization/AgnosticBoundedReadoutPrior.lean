import NeuralGeneralization.AgnosticSharedRawPrior
import NeuralGeneralization.AgnosticRawUniformCube

/-! The restricted native readout in the fixed-likelihood proposition.
The hidden layers and the raw affine output remain the same model. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3600000

def sharedRawBoundedReadoutPrior (d N r : ℕ) (ν a θ : ℝ) : Measure (SharedRawLatents d N r) :=
  (((Measure.pi fun _ : Fin N × Fin (d+1) => centeredStudent ν a).prod
    (Measure.pi fun _ : Fin r => sharedRawLayerPrior N ν a θ)).prod
      (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)).prod
        (Measure.pi fun _ : Fin (N+1) => rawUniformCoordinate)

theorem sharedRawBoundedReadoutPrior_probability {d N r : ℕ} (hN : 0 < N)
    {ν a θ : ℝ} (hν : 0 < ν) (hθ : 0 < θ) :
    IsProbabilityMeasure (sharedRawBoundedReadoutPrior d N r ν a θ) := by
  letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability hν
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure (sharedRawLayerPrior N ν a θ) := by rw [sharedRawLayerPrior_eq]; infer_instance
  unfold sharedRawBoundedReadoutPrior
  infer_instance

def boundedRawReadout {N : ℕ} (G : Fin N → ℝ) (U : Fin (N+1) → ℝ) (h : Fin N → ℝ) : ℝ :=
  U 0+∑ j, normalizedGamma G j*U j.succ*h j

def sharedRawBoundedReadoutOutput {d N r : ℕ} (w : SharedRawLatents d N r) (x : RealInput d) : ℝ :=
  boundedRawReadout w.1.2 w.2 (sharedRawHiddenOutput w.1.1 x)

theorem sharedRawBoundedReadoutOutput_measurable {d N r : ℕ} :
    Measurable (fun wx : SharedRawLatents d N r × RealInput d => sharedRawBoundedReadoutOutput wx.1 wx.2) := by
  let h (wx : SharedRawLatents d N r × RealInput d) := sharedRawHiddenOutput wx.1.1.1 wx.2
  have hh : Measurable h := measurable_sharedRawHiddenOutput
    (measurable_fst.comp (measurable_fst.comp measurable_fst)) measurable_snd
  change Measurable (fun wx : SharedRawLatents d N r × RealInput d => wx.1.2 0+
    ∑ j, normalizedGamma wx.1.1.2 j*wx.1.2 j.succ*h wx j)
  apply ((measurable_pi_apply 0).comp (measurable_snd.comp measurable_fst)).add
  apply Finset.measurable_sum
  intro j _
  apply Measurable.mul _ ((measurable_pi_apply j).comp hh)
  apply Measurable.mul _ ((measurable_pi_apply j.succ).comp (measurable_snd.comp measurable_fst))
  exact (measurable_normalizedGamma j).comp (measurable_snd.comp (measurable_fst.comp measurable_fst))

theorem boundedRawReadout_l1 {N : ℕ} (hN : 0 < N) (G : Fin N → ℝ) (U : Fin (N+1) → ℝ)
    (hU : ∀ j, |U j| ≤ 1) : (∑ j, |normalizedGamma G j*U j.succ|) ≤ 1 := by
  rw [← normalizedGamma_sum hN G]
  apply Finset.sum_le_sum
  intro j _
  rw [abs_mul,abs_of_nonneg (normalizedGamma_nonneg G j)]
  exact mul_le_of_le_one_right (normalizedGamma_nonneg G j) (hU j.succ)

theorem boundedRawReadout_bounded {N : ℕ} (hN : 0 < N) (G : Fin N → ℝ) (U : Fin (N+1) → ℝ)
    (hU : ∀ j, |U j| ≤ 1) (h : Fin N → ℝ) (hh : ∀ j, |h j| ≤ 1) :
    |boundedRawReadout G U h| ≤ 2 := by
  unfold boundedRawReadout
  have hS : |∑ j, normalizedGamma G j*U j.succ*h j| ≤ ∑ j, |normalizedGamma G j*U j.succ| := by
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    apply Finset.sum_le_sum
    intro j _
    rw [abs_mul]
    exact mul_le_of_le_one_right (abs_nonneg (normalizedGamma G j*U j.succ)) (hh j)
  have hS' := hS.trans (boundedRawReadout_l1 hN G U hU)
  exact (abs_add_le _ _).trans ((add_le_add (hU 0) hS').trans_eq (by norm_num))

theorem sharedRawBoundedReadoutOutput_ae_bounded {d N r : ℕ} (hN : 0 < N)
    {ν a θ : ℝ} (_hν : 0 < ν) (_hθ : 0 < θ) :
    ∀ᵐ w ∂sharedRawBoundedReadoutPrior d N r ν a θ, ∀ x : RealInput d,
      |sharedRawBoundedReadoutOutput w x| ≤ 2 := by
  let F := Measure.pi fun _ : Fin N × Fin (d+1) => centeredStudent ν a
  let H := Measure.pi fun _ : Fin r => sharedRawLayerPrior N ν a θ
  let G := Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1
  let U := Measure.pi fun _ : Fin (N+1) => rawUniformCoordinate
  letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability _hν
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos _hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure (sharedRawLayerPrior N ν a θ) := by rw [sharedRawLayerPrior_eq]; infer_instance
  have hU : ∀ᵐ u ∂U, ∀ j, |u j| ≤ 1 := by
    rw [ae_all_iff]
    intro j
    have hz : ∀ᵐ x ∂rawUniformCoordinate, |x| ≤ 1 :=
      rawUniformCoordinate_ae_supported.mono (fun _ hz => abs_le.mpr hz)
    exact (measurePreserving_eval (fun _ : Fin (N+1) => rawUniformCoordinate) j).quasiMeasurePreserving.ae hz
  have hs : ∀ᵐ w ∂((F.prod H).prod G).prod U, ∀ j, |w.2 j| ≤ 1 :=
    Measure.quasiMeasurePreserving_snd.ae hU
  exact hs.mono (fun w hw x => boundedRawReadout_bounded hN _ _ hw _ (sharedRawHiddenOutput_bounded _ _))

end
end NeuralGeneralization.Agnostic
