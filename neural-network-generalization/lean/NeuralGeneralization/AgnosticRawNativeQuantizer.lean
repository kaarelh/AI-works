import NeuralGeneralization.AgnosticRawQuantizerTrace
import NeuralGeneralization.AgnosticRawSelectedAffineTrace

/-! Recovery of the quantizer's selected digits on the native
hierarchical prior windows, at the end of an analog prefix. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 5200000
set_option backward.isDefEq.respectTransparency false

abbrev rawQuantizerPrefixLayer {t r : ℕ} (h : 2*t ≤ r) (j : Fin t) (advance : Bool) : Fin r :=
  ⟨2*j.val+advance.toNat,by cases advance <;> simp [Bool.toNat] <;> omega⟩

theorem rawQuantizerPrefixLayer_lt {t r : ℕ} (h : 2*t ≤ r) (j : Fin t) (advance : Bool) :
    (rawQuantizerPrefixLayer h j advance).val < 2*t := by
  have hbit : advance.toNat ≤ 1 := by cases advance <;> decide
  have hj := j.isLt
  change 2*j.val+advance.toNat < 2*t
  omega

abbrev rawQuantizerPrefixStage {t r : ℕ} (h : 2*t ≤ r) (j : Fin (2*t+1)) : Fin (r+1) :=
  ⟨j.val,j.isLt.trans_le (Nat.succ_le_succ h)⟩

def rawQuantizerInitialRow {d t : ℕ} (τ : ℝ) (a : Fin d → ℝ)
    (w : RawQuantizerWire d t) : Fin (d+1) → ℝ :=
  Fin.cases (rawQuantizerInitialBias τ a w) (rawQuantizerInitialWeight τ w)

theorem rawQuantizerInitialRow_affine {d t : ℕ} (τ : ℝ) (a x : Fin d → ℝ) (i : Fin d) :
    (∑ u, rawQuantizerInitialRow τ a ((i,none) : RawQuantizerWire d t) u*augmentedInput x u) =
      τ*rawQuantizerInput a x i := by
  rw [Fin.sum_univ_succ]
  simpa only [rawQuantizerInitialRow,Fin.cases_zero,Fin.cases_succ,augmentedInput,mul_one] using
    rawQuantizerInitial_affine (t := t) τ a x i

theorem rawQuantizerInitialRow_coefficients {d t : ℕ} {τ k : ℝ}
    (hτ : 0 < τ) (hk : 0 ≤ k) (a : Fin d → ℝ) (ha : ∀ i, |a i| ≤ 1)
    (w : RawQuantizerWire d t) (u : Fin (d+1)) :
    |rawQuantizerInitialRow τ a w u| ≤ rawQuantizerCoefficientCap τ k := by
  have hR := div_nonneg hk hτ.le
  have hCap : τ ≤ rawQuantizerCoefficientCap τ k := by unfold rawQuantizerCoefficientCap; linarith only [hk,hR]
  have hC : |(0:ℝ)| ≤ rawQuantizerCoefficientCap τ k := by rw [abs_zero]; exact hτ.le.trans hCap
  refine Fin.cases ?_ (fun j => ?_) u
  · simp only [rawQuantizerInitialRow,Fin.cases_zero,rawQuantizerInitialBias]
    split
    · refine le_trans ?_ hCap
      rw [abs_div,abs_mul,abs_of_pos hτ,abs_of_pos (by norm_num : 0 < (4:ℝ))]
      have h := (abs_sub (2:ℝ) (a w.1)).trans (add_le_add (show |(2:ℝ)| ≤ 2 by norm_num) (ha w.1))
      nlinarith only [mul_le_mul_of_nonneg_left h hτ.le,hτ]
    · exact hC
  · simp only [rawQuantizerInitialRow,Fin.cases_succ,rawQuantizerInitialWeight]
    split
    · rw [abs_of_nonneg (by positivity)]
      exact (by linarith only [hτ] : τ/4 ≤ τ).trans hCap
    · exact hC

theorem raw_quantizer_bits_from_affine_trace {d r t : ℕ} (h : 2*t ≤ r) (T : SharedRawMarkerTeacher d r)
    (ι : ∀ j : Fin (2*t+1), RawQuantizerWire d t ≃ Fin (T.width (rawQuantizerPrefixStage h j)))
    (a : Fin d → ℝ) {ρ δ : ℝ} (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/4) (hδ : 0 < δ)
    (hδ₁ : δ ≤ ρ/(1000000*(2:ℝ)^t*((t:ℝ)+1)))
    (hFirst : ∀ i u, T.first (ι 0 i,u) = rawQuantizerInitialRow (rawQuantizerScale t ρ) a i u)
    (hBias : ∀ (j : Fin t) advance w,
      let s := rawQuantizerPrefixLayer h j advance
      T.bias s (ι ⟨s.val+1,Nat.succ_lt_succ (rawQuantizerPrefixLayer_lt h j advance)⟩ w) =
        rawQuantizerStepBias (rawQuantizerScale t ρ) (rawQuantizerGain ρ δ) j advance w)
    (hWeight : ∀ (j : Fin t) advance w z,
      let s := rawQuantizerPrefixLayer h j advance
      T.hidden s (ι ⟨s.val+1,Nat.succ_lt_succ (rawQuantizerPrefixLayer_lt h j advance)⟩ w,
        ι ⟨s.val,(rawQuantizerPrefixLayer_lt h j advance).trans (Nat.lt_succ_self _)⟩ z) =
        rawQuantizerStepWeight (rawQuantizerScale t ρ) (rawQuantizerGain ρ δ) j advance w z)
    (f : (s : Fin (r+1)) → Fin (T.width s) → ℝ)
    (η₀ : Fin (T.width 0) → ℝ) (η : (s : Fin r) → Fin (T.width s.succ) → ℝ)
    (hη₀ : ∀ i, |η₀ i| ≤ (rawQuantizerScale t ρ)^3)
    (hη : ∀ s : Fin r, s.val < 2*t → ∀ i, |η s i| ≤ (rawQuantizerScale t ρ)^3)
    (x : RawInputCube d)
    (hy : ∀ i, rawQuantizerInput a x.val i ∈ Ico (0:ℝ) 1)
    (hGrid : ∀ i, rawAwayFromDyadicGrid (rawQuantizerInput a x.val i) ρ t) :
    (∀ i, f 0 i = Real.tanh (T.firstAffine x.val i+η₀ i)) →
    (∀ s i, f s.succ i = Real.tanh (T.layerAffine s (f s.castSucc) i+η s i)) →
    ∀ i (j : Fin t),
      |f (rawQuantizerPrefixStage h (Fin.last (2*t))) (ι (Fin.last (2*t)) (i,some j))-
        labelReal (rawDyadicBit (rawQuantizerInput a x.val i) j.val)| ≤ δ := by
  intro hInit hLayer
  let τ := rawQuantizerScale t ρ
  let k := rawQuantizerGain ρ δ
  let u (l : ℕ) (i : RawQuantizerWire d t) : ℝ :=
    if hl : l ≤ 2*t then f (rawQuantizerPrefixStage h ⟨l,by omega⟩) (ι ⟨l,by omega⟩ i) else 0
  let ξ (l : ℕ) (i : RawQuantizerWire d t) : ℝ :=
    match l with
    | 0 => η₀ (ι 0 i)
    | s+1 => if hs : s < 2*t then η ⟨s,hs.trans_le h⟩ (ι ⟨s+1,by omega⟩ i) else 0
  have hξ (l : ℕ) (hl : l ≤ 2*t) (i : RawQuantizerWire d t) : |ξ l i| ≤ τ^3 := by
    cases l with
    | zero => exact hη₀ _
    | succ l =>
      have hl' : l < 2*t := by omega
      change |(if hs : l < 2*t then η ⟨l,hs.trans_le h⟩ (ι ⟨l+1,by omega⟩ i) else 0)| ≤ τ^3
      rw [dif_pos hl']
      exact hη _ hl' _
  have hU (l : ℕ) (hl : l ≤ 2*t) (i : RawQuantizerWire d t) :
      u l i = f (rawQuantizerPrefixStage h ⟨l,by omega⟩) (ι ⟨l,by omega⟩ i) := dif_pos hl
  have hI (i : Fin d) : u 0 (i,none) = Real.tanh (τ*rawQuantizerInput a x.val i+ξ 0 (i,none)) := by
    rw [hU _ (Nat.zero_le _)]
    change f 0 (ι 0 (i,none)) = _
    rw [show f 0 (ι 0 (i,none)) = _ from hInit (ι 0 (i,none))]
    unfold SharedRawMarkerTeacher.firstAffine
    simp only [hFirst]
    rw [rawQuantizerInitialRow_affine]
  have hStep (j : Fin t) (advance : Bool) (i : RawQuantizerWire d t) :
      u (2*j.val+advance.toNat+1) i = Real.tanh
        (rawQuantizerStepAffine τ k j advance (u (2*j.val+advance.toNat)) i+ξ (2*j.val+advance.toNat+1) i) := by
    let s := rawQuantizerPrefixLayer h j advance
    have hs : s.val < 2*t := rawQuantizerPrefixLayer_lt h j advance
    change u (s.val+1) i = Real.tanh (rawQuantizerStepAffine τ k j advance (u s.val) i+ξ (s.val+1) i)
    rw [hU _ (by omega)]
    change f s.succ (ι ⟨s.val+1,by omega⟩ i) = _
    rw [show f s.succ (ι ⟨s.val+1,by omega⟩ i) = _ from hLayer s (ι ⟨s.val+1,by omega⟩ i)]
    have hRow : T.layerAffine s (f s.castSucc) (ι ⟨s.val+1,by omega⟩ i) =
        rawQuantizerStepAffine τ k j advance (u s.val) i := by
      unfold SharedRawMarkerTeacher.layerAffine rawQuantizerStepAffine
      rw [hBias j advance i]
      apply congrArg (fun z => rawQuantizerStepBias τ k j advance i+z)
      have hSum := ((ι ⟨s.val,by omega⟩).sum_comp (fun z : Fin (T.width s.castSucc) =>
        T.hidden s (ι ⟨s.val+1,by omega⟩ i,z)*f s.castSucc z)).symm
      refine hSum.trans ?_
      apply Finset.sum_congr rfl
      intro z _
      exact congrArg₂ (·*·) (hWeight j advance i z) (hU _ hs.le z).symm
    rw [hRow]
    change _ = Real.tanh (_+(if hh : s.val < 2*t then η ⟨s.val,hh.trans_le h⟩ (ι ⟨s.val+1,by omega⟩ i) else 0))
    rw [dif_pos hs]
  have hRes := rawQuantizerTrace_recovers_bits (rawQuantizerInput a x.val) hρ hρ₁ hδ hδ₁ hy hGrid u ξ
    hξ hI (fun j i => by
      have hh := hStep j false i
      change u (2*j.val+0+1) i = Real.tanh
        (rawQuantizerStepAffine τ k j false (u (2*j.val+0)) i+ξ (2*j.val+0+1) i) at hh
      simpa only [add_zero] using hh)
    (fun j i => by
      have hh := hStep j true i
      change u (2*j.val+1+1) i = Real.tanh
        (rawQuantizerStepAffine τ k j true (u (2*j.val+1)) i+ξ (2*j.val+1+1) i) at hh
      simpa only [Nat.add_assoc] using hh)
  intro i j
  have hh := hRes i j
  rw [hU (2*t) le_rfl (i,some j)] at hh
  exact hh

theorem raw_native_quantizer_bits_from_hidden_windows {d N r t : ℕ} (h : 2*t ≤ r) (T : SharedRawMarkerTeacher d r)
    (e : ∀ j, Fin (T.width j) ↪ Fin N)
    (ι : ∀ j : Fin (2*t+1), RawQuantizerWire d t ≃ Fin (T.width (rawQuantizerPrefixStage h j)))
    (a : Fin d → ℝ) {ρ δ K : ℝ} (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/4) (hδ : 0 < δ)
    (hδ₁ : δ ≤ ρ/(1000000*(2:ℝ)^t*((t:ℝ)+1)))
    (B ε : Fin (r+1) → ℝ) (hε : ∀ j, ε j ≤ 1) (hB : ∀ s p, |T.hidden s p| ≤ B s.succ)
    (hNoise₀ : ((d:ℝ)+1)*ε 0 ≤ (rawQuantizerScale t ρ)^3)
    (hNoise : ∀ s : Fin r, s.val < 2*t → internalHiddenErrorCap (T.width s.castSucc) (T.width s.succ)
      (B s.succ) K*ε s.succ ≤ (rawQuantizerScale t ρ)^3)
    (hFirst : ∀ i u, T.first (ι 0 i,u) = rawQuantizerInitialRow (rawQuantizerScale t ρ) a i u)
    (hBias : ∀ (j : Fin t) advance w,
      let s := rawQuantizerPrefixLayer h j advance
      T.bias s (ι ⟨s.val+1,Nat.succ_lt_succ (rawQuantizerPrefixLayer_lt h j advance)⟩ w) =
        rawQuantizerStepBias (rawQuantizerScale t ρ) (rawQuantizerGain ρ δ) j advance w)
    (hWeight : ∀ (j : Fin t) advance w z,
      let s := rawQuantizerPrefixLayer h j advance
      T.hidden s (ι ⟨s.val+1,Nat.succ_lt_succ (rawQuantizerPrefixLayer_lt h j advance)⟩ w,
        ι ⟨s.val,(rawQuantizerPrefixLayer_lt h j advance).trans (Nat.lt_succ_self _)⟩ z) =
        rawQuantizerStepWeight (rawQuantizerScale t ρ) (rawQuantizerGain ρ δ) j advance w z)
    (w : SharedRawLatents d N r)
    (hW₀ : w.1.1.1 ∈ initialHiddenWindow (e 0) T.first (ε 0))
    (hW : ∀ s, w.1.1.2 s ∈ internalHiddenWindow (e s.castSucc) (e s.succ)
      (T.bias s) (T.hidden s) K (ε s.succ))
    (x : RawInputCube d)
    (hy : ∀ i, rawQuantizerInput a x.val i ∈ Ico (0:ℝ) 1)
    (hGrid : ∀ i, rawAwayFromDyadicGrid (rawQuantizerInput a x.val i) ρ t) :
    ∀ i (j : Fin t),
      |sharedRawSelectedTrace e w.1.1 x.val (rawQuantizerPrefixStage h (Fin.last (2*t))) (ι (Fin.last (2*t)) (i,some j))-
        labelReal (rawDyadicBit (rawQuantizerInput a x.val i) j.val)| ≤ δ := by
  obtain ⟨η₀,η,hη₀,hη,hInit,hLayer⟩ := shared_raw_selected_affine_trace_from_hidden_windows T e hε hB w hW₀ hW x
  exact raw_quantizer_bits_from_affine_trace h T ι a hρ hρ₁ hδ hδ₁ hFirst hBias hWeight
    _ η₀ η (fun i => (hη₀ i).trans hNoise₀) (fun s hs i => (hη s i).trans (hNoise s hs))
    x hy hGrid hInit hLayer

theorem raw_native_quantizer_bits {d N r t : ℕ} (h : 2*t ≤ r) (T : SharedRawMarkerTeacher d r)
    (e : ∀ j, Fin (T.width j) ↪ Fin N)
    (ι : ∀ j : Fin (2*t+1), RawQuantizerWire d t ≃ Fin (T.width (rawQuantizerPrefixStage h j)))
    (a : Fin d → ℝ) {ρ δ K Kread er : ℝ} (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/4) (hδ : 0 < δ)
    (hδ₁ : δ ≤ ρ/(1000000*(2:ℝ)^t*((t:ℝ)+1)))
    (B ε : Fin (r+1) → ℝ) (hε : ∀ j, ε j ≤ 1) (hB : ∀ s p, |T.hidden s p| ≤ B s.succ)
    (hNoise₀ : ((d:ℝ)+1)*ε 0 ≤ (rawQuantizerScale t ρ)^3)
    (hNoise : ∀ s : Fin r, s.val < 2*t → internalHiddenErrorCap (T.width s.castSucc) (T.width s.succ)
      (B s.succ) K*ε s.succ ≤ (rawQuantizerScale t ρ)^3)
    (hFirst : ∀ i u, T.first (ι 0 i,u) = rawQuantizerInitialRow (rawQuantizerScale t ρ) a i u)
    (hBias : ∀ (j : Fin t) advance w,
      let s := rawQuantizerPrefixLayer h j advance
      T.bias s (ι ⟨s.val+1,Nat.succ_lt_succ (rawQuantizerPrefixLayer_lt h j advance)⟩ w) =
        rawQuantizerStepBias (rawQuantizerScale t ρ) (rawQuantizerGain ρ δ) j advance w)
    (hWeight : ∀ (j : Fin t) advance w z,
      let s := rawQuantizerPrefixLayer h j advance
      T.hidden s (ι ⟨s.val+1,Nat.succ_lt_succ (rawQuantizerPrefixLayer_lt h j advance)⟩ w,
        ι ⟨s.val,(rawQuantizerPrefixLayer_lt h j advance).trans (Nat.lt_succ_self _)⟩ z) =
        rawQuantizerStepWeight (rawQuantizerScale t ρ) (rawQuantizerGain ρ δ) j advance w z)
    (w : SharedRawLatents d N r) (hw : w ∈ sharedRawStackWindows T e K Kread ε er)
    (x : RawInputCube d)
    (hy : ∀ i, rawQuantizerInput a x.val i ∈ Ico (0:ℝ) 1)
    (hGrid : ∀ i, rawAwayFromDyadicGrid (rawQuantizerInput a x.val i) ρ t) :
    ∀ i (j : Fin t),
      |sharedRawSelectedTrace e w.1.1 x.val (rawQuantizerPrefixStage h (Fin.last (2*t))) (ι (Fin.last (2*t)) (i,some j))-
        labelReal (rawDyadicBit (rawQuantizerInput a x.val i) j.val)| ≤ δ := by
  exact raw_native_quantizer_bits_from_hidden_windows h T e ι a hρ hρ₁ hδ hδ₁ B ε hε hB
    hNoise₀ hNoise hFirst hBias hWeight w hw.1 hw.2.1 x hy hGrid

end
end NeuralGeneralization.Agnostic
