import NeuralGeneralization.AgnosticSharedRawBoundedStack
import NeuralGeneralization.AgnosticRawSelectedAffineTrace

/-! Readout approximation after any checked selected hidden trace. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4700000

theorem shared_raw_selected_bounded_readout_approx {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ j, Fin (T.width j) ↪ Fin N) {K er : ℝ} {ε : Fin (r+1) → ℝ}
    (hV : ∀ j, 0 ≤ T.readout j) (hL : (∑ j,T.readout j) < 1)
    (hm : 0 < T.width (Fin.last r)) (her : 0 < er) (her₁ : er ≤ 1/(4*(T.width (Fin.last r):ℝ)))
    (w : SharedRawLatents d N r) (hw : w ∈ sharedRawStackBoundedWindows T e K ε er)
    (x : RealInput d) (v : Fin (T.width (Fin.last r)) → ℝ) {δ : ℝ}
    (hv : ∀ i, |sharedRawSelectedTrace e w.1.1 x (Fin.last r) i-v i| ≤ δ) :
    |sharedRawBoundedReadoutOutput w x-(T.readoutBias+∑ i, T.readout i*v i)| ≤
      (2*(T.width (Fin.last r):ℝ)+5)*er+
        readoutVariation T.readout*δ := by
  let f := sharedRawSelectedTrace e w.1.1 x (Fin.last r)
  let y := T.readoutBias+∑ i, T.readout i*f i
  have hA : |sharedRawBoundedReadoutOutput w x-y| ≤
      (2*(T.width (Fin.last r):ℝ)+5)*er := by
    have h := bounded_readout_window_stability hm (e (Fin.last r)) T.readout T.readoutBias er hV hL her her₁
      (w.1.2,w.2) hw.2.2 (sharedRawHiddenOutput w.1.1 x) (sharedRawHiddenOutput_bounded _ _)
    simpa only [y,f,sharedRawSelectedTrace,sharedRawHiddenPrefix_last,sharedRawBoundedReadoutOutput] using h
  apply (abs_sub_le _ y _).trans
  apply add_le_add hA
  unfold y
  rw [add_sub_add_left_eq_sub,← Finset.sum_sub_distrib]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  unfold readoutVariation
  rw [Finset.sum_mul]
  exact Finset.sum_le_sum fun i _ => by rw [← mul_sub,abs_mul]; exact mul_le_mul_of_nonneg_left (hv i) (abs_nonneg _)

end
end NeuralGeneralization.Agnostic
