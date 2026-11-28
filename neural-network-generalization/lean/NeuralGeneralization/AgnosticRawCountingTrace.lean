import NeuralGeneralization.AgnosticSharedRawStackMass
import NeuralGeneralization.AgnosticCountingLayers

/-! A rectangular counting program can be followed along the selected
coordinates of the actual native hierarchical tanh network. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous CountingGate Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 5100000
set_option backward.isDefEq.respectTransparency false

structure RawCountingTrace (d r : ℕ) where
  width : Fin (r+1) → ℕ
  first : Fin (width 0) → CountingGate (Fin d)
  internal : (s : Fin r) → Fin (width s.succ) → CountingGate (Fin (width s.castSucc))

namespace RawCountingTrace
variable {d r : ℕ}

def bits (P : RawCountingTrace d r) (x : Cube d) (j : Fin (r+1)) : Fin (P.width j) → Bool :=
  Fin.induction (motive := fun j => Fin (P.width j) → Bool)
    (countLayer P.first x) (fun s h => countLayer (P.internal s) h) j

theorem bits_zero (P : RawCountingTrace d r) (x : Cube d) : P.bits x 0 = countLayer P.first x :=
  Fin.induction_zero _ _

theorem bits_succ (P : RawCountingTrace d r) (x : Cube d) (s : Fin r) :
    P.bits x s.succ = countLayer (P.internal s) (P.bits x s.castSucc) :=
  Fin.induction_succ _ _ _

def markerTeacher (P : RawCountingTrace d r) (gain : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ) :
    SharedRawMarkerTeacher d r where
  width := P.width
  first := firstCountingCoefficients P.first gain
  bias s i := -gain*(P.internal s i).offset
  hidden s p := gain*(P.internal s p.1).coefficient p.2
  readout := v
  readoutBias := b

def idealReadout (P : RawCountingTrace d r) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ) (x : Cube d) : ℝ :=
  b+∑ i, v i*labelReal (P.bits x (Fin.last r) i)

end RawCountingTrace

def sharedRawHiddenPrefix {d N r : ℕ} (w : RawHiddenLatents d N r) (x : RealInput d) (j : Fin (r+1)) :
    Fin N → ℝ :=
  ((List.finRange r).take j.val).foldl (fun h s => sharedRawLayerOutput h (w.2 s)) (sharedRawFirstOutput w.1 x)

theorem sharedRawHiddenPrefix_zero {d N r : ℕ} (w : RawHiddenLatents d N r) (x : RealInput d) :
    sharedRawHiddenPrefix w x 0 = sharedRawFirstOutput w.1 x := by
  simp [sharedRawHiddenPrefix]

theorem sharedRawHiddenPrefix_succ {d N r : ℕ} (w : RawHiddenLatents d N r) (x : RealInput d) (s : Fin r) :
    sharedRawHiddenPrefix w x s.succ = sharedRawLayerOutput (sharedRawHiddenPrefix w x s.castSucc) (w.2 s) := by
  unfold sharedRawHiddenPrefix
  have h : s.val < (List.finRange r).length := by simpa only [List.length_finRange] using s.prop
  rw [Fin.val_succ,Fin.val_castSucc,List.take_succ_eq_append_getElem h,List.foldl_append,List.foldl_cons,
    List.foldl_nil]
  have he : (List.finRange r)[s.val] = s := by simp [List.getElem_finRange]
  rw [he]

theorem sharedRawHiddenPrefix_last {d N r : ℕ} (w : RawHiddenLatents d N r) (x : RealInput d) :
    sharedRawHiddenPrefix w x (Fin.last r) = sharedRawHiddenOutput w x := by
  rw [sharedRawHiddenOutput_fold,sharedRawHiddenPrefix,Fin.val_last,
    List.take_of_length_le (by simp only [List.length_finRange]; exact le_rfl)]

theorem sharedRawHiddenPrefix_bounded {d N r : ℕ} (w : RawHiddenLatents d N r) (x : RealInput d)
    (j : Fin (r+1)) (i : Fin N) : |sharedRawHiddenPrefix w x j i| ≤ 1 := by
  refine Fin.cases ?_ (fun s => ?_) j
  · rw [sharedRawHiddenPrefix_zero,sharedRawFirstOutput_eq]
    exact (Real.abs_tanh_lt_one _).le
  · rw [sharedRawHiddenPrefix_succ,sharedRawLayerOutput_eq]
    exact (Real.abs_tanh_lt_one _).le

theorem raw_counting_trace_bits_from_hidden_windows {d N r : ℕ} (P : RawCountingTrace d r)
    (e : (j : Fin (r+1)) → Fin (P.width j) ↪ Fin N)
    {gain δ K : ℝ} (B ε : Fin (r+1) → ℝ) (hGain : 0 ≤ gain)
    (hExp : 2*Real.exp (-(3/2)*gain) ≤ δ) (hε : ∀ j, ε j ≤ 1)
    (hNoise₀ : ((d:ℝ)+1)*ε 0 ≤ gain/8)
    (hNoise : ∀ s : Fin r, internalHiddenErrorCap (P.width s.castSucc) (P.width s.succ) (B s.succ) K*
      ε s.succ ≤ gain/8)
    (hF₀ : ∀ i, ((P.first i).fanIn:ℝ)*δ ≤ 1/8)
    (hF : ∀ s i, ((P.internal s i).fanIn:ℝ)*δ ≤ 1/8)
    (hB : ∀ s i j, |gain*(P.internal s i).coefficient j| ≤ B s.succ)
    (w : SharedRawLatents d N r)
    (hW₀ : w.1.1.1 ∈ initialHiddenWindow (e 0) (firstCountingCoefficients P.first gain) (ε 0))
    (hW : ∀ s : Fin r, w.1.1.2 s ∈ internalHiddenWindow (e s.castSucc) (e s.succ)
      (fun i => -gain*(P.internal s i).offset)
      (fun p => gain*(P.internal s p.1).coefficient p.2) K (ε s.succ)) (x : Cube d) :
    ∀ j i, |sharedRawHiddenPrefix w.1.1 (fun k => labelReal (x k)) j (e j i)-labelReal (P.bits x j i)| ≤ δ := by
  intro j
  refine Fin.induction ?_ (fun s ih i => ?_) j
  · intro i
    rw [sharedRawHiddenPrefix_zero,RawCountingTrace.bits_zero]
    exact initial_hidden_counting_restores (e 0) P.first hGain hNoise₀ hExp hF₀ hW₀ x i
  · rw [sharedRawHiddenPrefix_succ,RawCountingTrace.bits_succ]
    exact internal_hidden_counting_restores (e s.castSucc) (e s.succ) (P.internal s) hGain
      (hε s.succ) (hB s) (hNoise s) hExp (hF s) (hW s) _ (sharedRawHiddenPrefix_bounded _ _ _)
      (P.bits x s.castSucc) ih i


theorem raw_counting_trace_bits {d N r : ℕ} (P : RawCountingTrace d r)
    (e : (j : Fin (r+1)) → Fin (P.width j) ↪ Fin N) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    {gain δ K Kread er : ℝ} (B ε : Fin (r+1) → ℝ) (hGain : 0 ≤ gain)
    (hExp : 2*Real.exp (-(3/2)*gain) ≤ δ) (hε : ∀ j, ε j ≤ 1)
    (hNoise₀ : ((d:ℝ)+1)*ε 0 ≤ gain/8)
    (hNoise : ∀ s : Fin r, internalHiddenErrorCap (P.width s.castSucc) (P.width s.succ) (B s.succ) K*
      ε s.succ ≤ gain/8)
    (hF₀ : ∀ i, ((P.first i).fanIn:ℝ)*δ ≤ 1/8)
    (hF : ∀ s i, ((P.internal s i).fanIn:ℝ)*δ ≤ 1/8)
    (hB : ∀ s i j, |gain*(P.internal s i).coefficient j| ≤ B s.succ)
    (w : SharedRawLatents d N r)
    (hw : w ∈ sharedRawStackWindows (P.markerTeacher gain v b) e K Kread ε er) (x : Cube d) :
    ∀ j i, |sharedRawHiddenPrefix w.1.1 (fun k => labelReal (x k)) j (e j i)-labelReal (P.bits x j i)| ≤ δ := by
  exact raw_counting_trace_bits_from_hidden_windows P e B ε hGain hExp hε hNoise₀ hNoise hF₀ hF hB
    w hw.1 hw.2.1 x

theorem raw_counting_trace_error {d N r : ℕ} (P : RawCountingTrace d r)
    (e : (j : Fin (r+1)) → Fin (P.width j) ↪ Fin N) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    {gain δ K Kread er : ℝ} {ε : Fin (r+1) → ℝ}
    (hm : 0 < P.width (Fin.last r)) (her : 0 < er) (her₁ : er ≤ 1/(4*(P.width (Fin.last r):ℝ)))
    (w : SharedRawLatents d N r)
    (hw : w ∈ sharedRawStackWindows (P.markerTeacher gain v b) e K Kread ε er)
    (x : Cube d)
    (hBits : ∀ i, |sharedRawHiddenOutput w.1.1 (fun k => labelReal (x k)) (e (Fin.last r) i)-
      labelReal (P.bits x (Fin.last r) i)| ≤ δ) :
    |sharedRawOutput w (fun k => labelReal (x k))-P.idealReadout v b x| ≤
      variationReadoutErrorCap (P.width (Fin.last r)) (readoutVariation v) Kread*er+readoutVariation v*δ := by
  let y := fun k => labelReal (x k)
  let f := fun i => sharedRawHiddenOutput w.1.1 y (e (Fin.last r) i)
  have hA := sharedRawOutput_readout_stability hm (e (Fin.last r)) v b Kread er her her₁ w hw.2.2 y
  apply (abs_sub_le _ (b+∑ i, v i*f i) _).trans
  apply add_le_add hA
  unfold RawCountingTrace.idealReadout
  rw [add_sub_add_left_eq_sub,← Finset.sum_sub_distrib]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  unfold readoutVariation
  rw [Finset.sum_mul]
  exact Finset.sum_le_sum fun i _ => by
    rw [← mul_sub,abs_mul]
    exact mul_le_mul_of_nonneg_left (hBits i) (abs_nonneg _)

theorem shared_raw_stack_readout_envelope {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : (j : Fin (r+1)) → Fin (T.width j) ↪ Fin N) {K Kread er : ℝ} {ε : Fin (r+1) → ℝ}
    (hm : 0 < T.width (Fin.last r)) (her : 0 < er) (her₁ : er ≤ 1/(4*(T.width (Fin.last r):ℝ)))
    (w : SharedRawLatents d N r) (hw : w ∈ sharedRawStackWindows T e K Kread ε er) (x : RealInput d) :
    |sharedRawOutput w x| ≤ variationReadoutErrorCap (T.width (Fin.last r)) (readoutVariation T.readout) Kread*er+
      (|T.readoutBias|+readoutVariation T.readout) := by
  let y := T.readoutBias+∑ i, T.readout i*sharedRawHiddenOutput w.1.1 x (e (Fin.last r) i)
  have hS := sharedRawOutput_readout_stability hm (e (Fin.last r)) T.readout T.readoutBias Kread er her her₁ w
    hw.2.2 x
  have hB : |y| ≤ |T.readoutBias|+readoutVariation T.readout := by
    unfold y
    apply (abs_add_le _ _).trans
    refine add_le_add le_rfl ((Finset.abs_sum_le_sum_abs _ _).trans ?_)
    exact Finset.sum_le_sum fun i _ => by
      rw [abs_mul]
      exact mul_le_of_le_one_right (abs_nonneg _) (sharedRawHiddenOutput_bounded _ _ _)
  have h := abs_sub_le (sharedRawOutput w x) y (0:ℝ)
  simp only [sub_zero] at h
  exact h.trans (add_le_add hS hB)

end
end NeuralGeneralization.Agnostic
