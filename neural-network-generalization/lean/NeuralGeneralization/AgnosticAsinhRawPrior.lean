import NeuralGeneralization.AgnosticAsinhReadoutMoments

/-! The same Student-hidden law with an independent sinh-normal factor
on every readout wire and a Dirichlet convex combination. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory BatchTwoContinuous Set
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1500000

def sharedAsinhRawOutput {d N H : ℕ} (w : SharedRawLatents d N H) (x : RealInput d) : ℝ :=
  Real.arsinh (w.2 0)+∑ j : Fin N,
    normalizedGamma w.1.2 j*Real.arsinh (w.2 j.succ)*sharedRawHiddenOutput w.1.1 x j

def sharedAsinhRawEnvelope {d N H : ℕ} (w : SharedRawLatents d N H) : ℝ :=
  |Real.arsinh (w.2 0)|+∑ j : Fin N,normalizedGamma w.1.2 j*|Real.arsinh (w.2 j.succ)|

theorem sharedAsinhRawEnvelope_nonneg {d N H : ℕ} (w : SharedRawLatents d N H) :
    0 ≤ sharedAsinhRawEnvelope w :=
  add_nonneg (abs_nonneg _) (Finset.sum_nonneg fun _ _ =>
    mul_nonneg (normalizedGamma_nonneg _ _) (abs_nonneg _))

theorem sharedAsinhRawEnvelope_measurable {d N H : ℕ} :
    Measurable (sharedAsinhRawEnvelope (d := d) (N := N) (H := H)) := by
  unfold sharedAsinhRawEnvelope
  have hU (j : Fin (N+1)) : Measurable (fun w : SharedRawLatents d N H => |Real.arsinh (w.2 j)|) :=
    Real.continuous_arsinh.measurable.abs.comp ((measurable_pi_apply j).comp measurable_snd)
  apply (hU 0).add
  apply Finset.measurable_sum
  intro j _
  exact ((measurable_normalizedGamma j).comp (measurable_snd.comp measurable_fst)).mul (hU j.succ)

theorem sharedAsinhRawOutput_le_envelope {d N H : ℕ} (w : SharedRawLatents d N H) (x : RealInput d) :
    |sharedAsinhRawOutput w x| ≤ sharedAsinhRawEnvelope w := by
  unfold sharedAsinhRawOutput sharedAsinhRawEnvelope
  apply (abs_add_le _ _).trans
  apply add_le_add_right
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  apply Finset.sum_le_sum
  intro j _
  rw [abs_mul,abs_mul,abs_of_nonneg (normalizedGamma_nonneg _ _)]
  exact mul_le_of_le_one_right (mul_nonneg (normalizedGamma_nonneg _ _) (abs_nonneg _))
    (sharedRawHiddenOutput_bounded w.1.1 x j)

theorem sharedAsinhRawOutput_measurable {d N H : ℕ} :
    Measurable (fun p : SharedRawLatents d N H × RealInput d => sharedAsinhRawOutput p.1 p.2) := by
  unfold sharedAsinhRawOutput
  have hU (j : Fin (N+1)) : Measurable (fun p : SharedRawLatents d N H × RealInput d =>
      Real.arsinh (p.1.2 j)) :=
    Real.continuous_arsinh.measurable.comp ((measurable_pi_apply j).comp (measurable_snd.comp measurable_fst))
  apply (hU 0).add
  apply Finset.measurable_sum
  intro j _
  have hg : Measurable (fun p : SharedRawLatents d N H × RealInput d => p.1.1.2) :=
    measurable_snd.comp (measurable_fst.comp measurable_fst)
  have hv : Measurable (fun p : SharedRawLatents d N H × RealInput d => p.1.1.1) :=
    measurable_fst.comp (measurable_fst.comp measurable_fst)
  have hh : Measurable (fun p : SharedRawLatents d N H × RealInput d => sharedRawHiddenOutput p.1.1.1 p.2) :=
    measurable_sharedRawHiddenOutput (d := d) (N := N) (r := H) hv measurable_snd
  exact (((measurable_normalizedGamma j).comp hg).mul (hU j.succ)).mul ((measurable_pi_apply j).comp hh)

theorem sharedAsinhRawCubeOutput_measurable {d N H : ℕ} :
    Measurable (fun p : SharedRawLatents d N H × RawInputCube d => sharedAsinhRawOutput p.1 p.2.val) := by
  let F (z : SharedRawLatents d N H × RawInputCube d) := (z.1,z.2.val)
  have hF : Measurable F := measurable_fst.prodMk (measurable_subtype_coe.comp measurable_snd)
  change Measurable ((fun p : SharedRawLatents d N H × RealInput d => sharedAsinhRawOutput p.1 p.2) ∘ F)
  exact (sharedAsinhRawOutput_measurable (d := d) (N := N) (H := H)).comp hF

end
end NeuralGeneralization.Agnostic
