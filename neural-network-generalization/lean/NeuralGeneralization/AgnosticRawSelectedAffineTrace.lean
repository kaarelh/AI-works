import NeuralGeneralization.AgnosticRawCountingTrace

/-! Every marked native network admits a selected-feature trace with
the intended affine rows and a uniformly bounded additive row error. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 2900000
set_option backward.isDefEq.respectTransparency false

def SharedRawMarkerTeacher.firstAffine {d r : ℕ} (T : SharedRawMarkerTeacher d r)
    (x : RealInput d) (i : Fin (T.width 0)) : ℝ :=
  ∑ j, T.first (i,j)*augmentedInput x j

def SharedRawMarkerTeacher.layerAffine {d r : ℕ} (T : SharedRawMarkerTeacher d r)
    (s : Fin r) (f : Fin (T.width s.castSucc) → ℝ)
    (i : Fin (T.width s.succ)) : ℝ :=
  T.bias s i+∑ j, T.hidden s (i,j)*f j

def sharedRawSelectedTrace {d N r : ℕ} {T : SharedRawMarkerTeacher d r}
    (e : ∀ j, Fin (T.width j) ↪ Fin N) (w : RawHiddenLatents d N r) (x : RealInput d)
    (j : Fin (r+1)) : Fin (T.width j) → ℝ :=
  fun i => sharedRawHiddenPrefix w x j (e j i)

theorem shared_raw_selected_affine_trace_from_hidden_windows {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ j, Fin (T.width j) ↪ Fin N) {K : ℝ} {B ε : Fin (r+1) → ℝ}
    (hε : ∀ j, ε j ≤ 1) (hB : ∀ s p, |T.hidden s p| ≤ B s.succ)
    (w : SharedRawLatents d N r)
    (hW₀ : w.1.1.1 ∈ initialHiddenWindow (e 0) T.first (ε 0))
    (hW : ∀ s, w.1.1.2 s ∈ internalHiddenWindow (e s.castSucc) (e s.succ)
      (T.bias s) (T.hidden s) K (ε s.succ))
    (x : RawInputCube d) :
    let f := sharedRawSelectedTrace e w.1.1 x.val
    ∃ (η₀ : Fin (T.width 0) → ℝ) (η : ∀ s : Fin r, Fin (T.width s.succ) → ℝ),
      (∀ i, |η₀ i| ≤ ((d:ℝ)+1)*ε 0) ∧
      (∀ s i, |η s i| ≤ internalHiddenErrorCap (T.width s.castSucc) (T.width s.succ)
        (B s.succ) K*ε s.succ) ∧
      (∀ i, f 0 i = Real.tanh (T.firstAffine x.val i+η₀ i)) ∧
      ∀ s i, f s.succ i = Real.tanh (T.layerAffine s (f s.castSucc) i+η s i) := by
  intro f
  let F : Fin (T.width 0) → ℝ := fun i =>
    ∑ j, w.1.1.1 (e 0 i,j)*augmentedInput x.val j
  let L (s : Fin r) := w.1.1.2 s
  let A (s : Fin r) (i : Fin (T.width s.succ)) : ℝ :=
    (L s).1 (e s.succ i)+∑ j, (L s).2.2 j*(L s).2.1 (e s.succ i,j)*sharedRawHiddenPrefix w.1.1 x.val s.castSucc j
  refine ⟨fun i => F i - T.firstAffine x.val i,fun s i => A s i - T.layerAffine s (f s.castSucc) i,?_,?_,?_,?_⟩
  · intro i
    exact initial_hidden_affine_error (e 0) T.first w.1.1.1 hW₀ x.val x.prop i
  · intro s i
    exact internal_hidden_affine_error (e s.castSucc) (e s.succ) (T.bias s) (T.hidden s) (hε s.succ)
      (hB s) (hW s) _ (sharedRawHiddenPrefix_bounded _ _ _) i
  · intro i
    rw [add_sub_cancel,show f 0 i = sharedRawHiddenPrefix w.1.1 x.val 0 (e 0 i) from rfl,
      sharedRawHiddenPrefix_zero,sharedRawFirstOutput_eq]
  · intro s i
    rw [add_sub_cancel,show f s.succ i = sharedRawHiddenPrefix w.1.1 x.val s.succ (e s.succ i) from rfl,
      sharedRawHiddenPrefix_succ,sharedRawLayerOutput_eq]

theorem shared_raw_selected_affine_trace {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ j, Fin (T.width j) ↪ Fin N) {K Kread er : ℝ} {B ε : Fin (r+1) → ℝ}
    (hε : ∀ j, ε j ≤ 1) (hB : ∀ s p, |T.hidden s p| ≤ B s.succ)
    (w : SharedRawLatents d N r) (hw : w ∈ sharedRawStackWindows T e K Kread ε er)
    (x : RawInputCube d) :
    let f := sharedRawSelectedTrace e w.1.1 x.val
    ∃ (η₀ : Fin (T.width 0) → ℝ) (η : ∀ s : Fin r, Fin (T.width s.succ) → ℝ),
      (∀ i, |η₀ i| ≤ ((d:ℝ)+1)*ε 0) ∧
      (∀ s i, |η s i| ≤ internalHiddenErrorCap (T.width s.castSucc) (T.width s.succ)
        (B s.succ) K*ε s.succ) ∧
      (∀ i, f 0 i = Real.tanh (T.firstAffine x.val i+η₀ i)) ∧
      ∀ s i, f s.succ i = Real.tanh (T.layerAffine s (f s.castSucc) i+η s i) := by
  exact shared_raw_selected_affine_trace_from_hidden_windows T e hε hB w hw.1 hw.2.1 x

theorem shared_raw_selected_readout_approx {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ j, Fin (T.width j) ↪ Fin N) {K Kread er : ℝ} {ε : Fin (r+1) → ℝ}
    (hm : 0 < T.width (Fin.last r)) (her : 0 < er) (her₁ : er ≤ 1/(4*(T.width (Fin.last r):ℝ)))
    (w : SharedRawLatents d N r) (hw : w ∈ sharedRawStackWindows T e K Kread ε er)
    (x : RealInput d) (v : Fin (T.width (Fin.last r)) → ℝ) {δ : ℝ}
    (hv : ∀ i, |sharedRawSelectedTrace e w.1.1 x (Fin.last r) i-v i| ≤ δ) :
    |sharedRawOutput w x-(T.readoutBias+∑ i, T.readout i*v i)| ≤
      variationReadoutErrorCap (T.width (Fin.last r)) (readoutVariation T.readout) Kread*er+
        readoutVariation T.readout*δ := by
  let f := sharedRawSelectedTrace e w.1.1 x (Fin.last r)
  let y := T.readoutBias+∑ i, T.readout i*f i
  have hA : |sharedRawOutput w x-y| ≤
      variationReadoutErrorCap (T.width (Fin.last r)) (readoutVariation T.readout) Kread*er := by
    have h := sharedRawOutput_readout_stability hm (e (Fin.last r)) T.readout T.readoutBias Kread er her her₁
      w hw.2.2 x
    simpa only [y,f,sharedRawSelectedTrace,sharedRawHiddenPrefix_last] using h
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
