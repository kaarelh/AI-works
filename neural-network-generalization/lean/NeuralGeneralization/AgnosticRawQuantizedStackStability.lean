import NeuralGeneralization.AgnosticRawQuantizedStackRows

/-! The selected digit trace feeds the signed-bit suffix of a native
stack. Digit and counting tolerances can be chosen separately. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 6200000
set_option backward.isDefEq.respectTransparency false

theorem raw_quantized_bits_from_affine_trace {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) {ρ δA δD G : ℝ} (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/4)
    (hδA : 0 < δA) (hδA₁ : δA ≤ ρ/(1000000*(2:ℝ)^J*((J:ℝ)+1))) (hδ : δA ≤ δD)
    (hG : 0 ≤ G) (hExp : 2*Real.exp (-(3/2)*G) ≤ δD)
    (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    (hF₀ : ∀ i, ((P.first i).fanIn:ℝ)*δD ≤ 1/8)
    (hF : ∀ j i, ((P.internal j i).fanIn:ℝ)*δD ≤ 1/8)
    (x : RawInputCube d) (ha : ∀ i, |a i| ≤ 1/2) (hx : x ∈ rawQuantizerGoodSet J a ρ) :
    let τ := rawQuantizerScale J ρ
    let k := rawQuantizerGain ρ δA
    let T := rawQuantizedMarkerTeacher P a τ k G v b
    ∀ (f : (s : Fin (rawQuantizedDepth J r+1)) → Fin (T.width s) → ℝ)
      (η₀ : Fin (T.width 0) → ℝ) (η : (s : Fin (rawQuantizedDepth J r)) → Fin (T.width s.succ) → ℝ),
      (∀ i, |η₀ i| ≤ τ^3) →
      (∀ s i, |η s i| ≤ if s.val < 2*J then τ^3 else G/8) →
      (∀ i, f 0 i = Real.tanh (T.firstAffine x.val i+η₀ i)) →
      (∀ s i, f s.succ i = Real.tanh (T.layerAffine s (f s.castSucc) i+η s i)) →
      ∀ i, |f (Fin.last (rawQuantizedDepth J r)) i-
        labelReal (P.bits (rawQuantizedCube J a x.val) (Fin.last r) ((rawQuantizedReadoutWires P).symm i))| ≤ δD := by
  intro τ k T f η₀ η hη₀ hη hInit hNext
  let R := rawQuantizedDepth J r
  have hDepth : 2*J ≤ R := by unfold R rawQuantizedDepth; omega
  let z := rawQuantizedCube J a x.val
  have hA := raw_quantizer_bits_from_affine_trace hDepth T (rawQuantizedAnalogAt P) a hρ hρ₁ hδA hδA₁
    (rawQuantizedMarkerTeacher_initial P a τ k G v b)
    (fun j adv i => (rawQuantizedMarkerTeacher_analog_rows P a τ k G v b j adv i).1)
    (fun j adv i l => (rawQuantizedMarkerTeacher_analog_rows P a τ k G v b j adv i).2 l)
    f η₀ η hη₀ (fun s hs i => (hη s i).trans_eq (if_pos hs)) x (rawQuantizerInput_mem a ha x) hx hInit hNext
  have hInput (i : Fin (d*J)) :
      |f (rawQuantizedAnalogStage J r (Fin.last (2*J)))
        (rawQuantizedAnalogAt P (Fin.last (2*J)) (rawQuantizedDigitWire i))-labelReal (z i)| ≤ δD := by
    let j := (finProdFinEquiv : Fin d × Fin J ≃ Fin (d*J)).symm i
    exact (hA j.1 j.2).trans hδ
  have hD (s : Fin (r+1)) (i : Fin (P.width s)) :
      |f (rawQuantizedDigitalStage J s) (rawQuantizedDigitalAt P s i)-labelReal (P.bits z s i)| ≤ δD := by
    induction s using Fin.induction with
    | zero =>
      let l := rawQuantizedSwitchLayer J r
      let i' := rawQuantizedDigitalAt P 0 i
      have hRow := rawQuantizedMarkerTeacher_switch_affine P a τ k G v b (f l.castSucc) i
      have h := hNext l i'
      change f (rawQuantizedDigitalStage J 0) i' =
        Real.tanh (T.layerAffine l (f l.castSucc) i'+η l i') at h
      change T.layerAffine l (f l.castSucc) i' = _ at hRow
      rw [hRow] at h
      rw [h,RawCountingTrace.bits_zero]
      have hL : ¬l.val < 2*J := by change ¬2*J < 2*J; omega
      have hPert := (hη l i').trans_eq (if_neg hL)
      exact (P.first i).tanh_gate_restores_with_error z _ hG hInput (hF₀ i) hPert hExp
    | succ s ih =>
      let l := rawQuantizedCountingLayer J s
      let i' := rawQuantizedDigitalAt P s.succ i
      have hRow := rawQuantizedMarkerTeacher_count_affine P a τ k G v b s (f l.castSucc) i
      have h := hNext l i'
      change f (rawQuantizedDigitalStage J s.succ) i' =
        Real.tanh (T.layerAffine l (f l.castSucc) i'+η l i') at h
      change T.layerAffine l (f l.castSucc) i' = _ at hRow
      rw [hRow] at h
      rw [h,RawCountingTrace.bits_succ]
      have hL : ¬l.val < 2*J := by change ¬(2*J+1+s.val) < 2*J; omega
      have hPert := (hη l i').trans_eq (if_neg hL)
      exact (P.internal s i).tanh_gate_restores_with_error (P.bits z s.castSucc) _ hG ih (hF s i) hPert hExp
  let eR := rawQuantizedReadoutWires P
  let fBit := fun i : Fin (T.width (Fin.last R)) => labelReal (P.bits z (Fin.last r) (eR.symm i))
  have hLast (i : Fin (T.width (Fin.last R))) : |f (Fin.last R) i-fBit i| ≤ δD := by
    have he (j : Fin (P.width (Fin.last r))) : rawQuantizedDigitalAt P (Fin.last r) j = eR j := Fin.ext rfl
    have hh := hD (Fin.last r) (eR.symm i)
    change |f (Fin.last R) (rawQuantizedDigitalAt P (Fin.last r) (eR.symm i))-fBit i| ≤ δD at hh
    rw [he,Equiv.apply_symm_apply] at hh
    exact hh
  exact hLast

theorem raw_quantized_native_stack_bits {d J r N : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) {ρ δA δD G K : ℝ} (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/4)
    (hδA : 0 < δA) (hδA₁ : δA ≤ ρ/(1000000*(2:ℝ)^J*((J:ℝ)+1))) (hδ : δA ≤ δD)
    (hG : 0 ≤ G) (hExp : 2*Real.exp (-(3/2)*G) ≤ δD)
    (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    (B ε : Fin (rawQuantizedDepth J r+1) → ℝ)
    (hε : ∀ j, ε j ≤ 1)
    (hF₀ : ∀ i, ((P.first i).fanIn:ℝ)*δD ≤ 1/8)
    (hF : ∀ j i, ((P.internal j i).fanIn:ℝ)*δD ≤ 1/8)
    (x : RawInputCube d) (ha : ∀ i, |a i| ≤ 1/2) (hx : x ∈ rawQuantizerGoodSet J a ρ) :
    let τ := rawQuantizerScale J ρ
    let k := rawQuantizerGain ρ δA
    let T := rawQuantizedMarkerTeacher P a τ k G v b
    (∀ s q, |T.hidden s q| ≤ B s.succ) →
    ((d:ℝ)+1)*ε 0 ≤ τ^3 →
    (∀ s : Fin (rawQuantizedDepth J r), internalHiddenErrorCap (T.width s.castSucc) (T.width s.succ)
      (B s.succ) K*ε s.succ ≤ if s.val < 2*J then τ^3 else G/8) →
    ∀ (e : ∀ j, Fin (T.width j) ↪ Fin N) (w : SharedRawLatents d N (rawQuantizedDepth J r)),
      w.1.1.1 ∈ initialHiddenWindow (e 0) T.first (ε 0) →
      (∀ s, w.1.1.2 s ∈ internalHiddenWindow (e s.castSucc) (e s.succ)
        (T.bias s) (T.hidden s) K (ε s.succ)) →
      ∀ i, |sharedRawSelectedTrace e w.1.1 x.val (Fin.last (rawQuantizedDepth J r)) i-
        labelReal (P.bits (rawQuantizedCube J a x.val) (Fin.last r) ((rawQuantizedReadoutWires P).symm i))| ≤ δD := by
  intro τ k T hB hInitNoise hNoise e w hW₀ hW
  obtain ⟨η₀,η,hη₀,hη,hInit,hNext⟩ := shared_raw_selected_affine_trace_from_hidden_windows T e hε hB w hW₀ hW x
  exact raw_quantized_bits_from_affine_trace P a hρ hρ₁ hδA hδA₁ hδ hG hExp v b hF₀ hF x ha hx
    _ η₀ η (fun i => (hη₀ i).trans hInitNoise) (fun s i => (hη s i).trans (hNoise s)) hInit hNext

theorem raw_quantized_native_stack_approx {d J r N : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) {ρ δA δD G K Kread er : ℝ} (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/4)
    (hδA : 0 < δA) (hδA₁ : δA ≤ ρ/(1000000*(2:ℝ)^J*((J:ℝ)+1))) (hδ : δA ≤ δD)
    (hG : 0 ≤ G) (hExp : 2*Real.exp (-(3/2)*G) ≤ δD)
    (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    (B ε : Fin (rawQuantizedDepth J r+1) → ℝ)
    (hε : ∀ j, ε j ≤ 1)
    (hF₀ : ∀ i, ((P.first i).fanIn:ℝ)*δD ≤ 1/8)
    (hF : ∀ j i, ((P.internal j i).fanIn:ℝ)*δD ≤ 1/8)
    (x : RawInputCube d) (ha : ∀ i, |a i| ≤ 1/2) (hx : x ∈ rawQuantizerGoodSet J a ρ) :
    let τ := rawQuantizerScale J ρ
    let k := rawQuantizerGain ρ δA
    let T := rawQuantizedMarkerTeacher P a τ k G v b
    (∀ s q, |T.hidden s q| ≤ B s.succ) →
    ((d:ℝ)+1)*ε 0 ≤ τ^3 →
    (∀ s : Fin (rawQuantizedDepth J r), internalHiddenErrorCap (T.width s.castSucc) (T.width s.succ)
      (B s.succ) K*ε s.succ ≤ if s.val < 2*J then τ^3 else G/8) →
    0 < T.width (Fin.last (rawQuantizedDepth J r)) →
    er ∈ Ioc (0:ℝ) (1/(4*(T.width (Fin.last (rawQuantizedDepth J r)):ℝ))) →
    ∀ (e : ∀ j, Fin (T.width j) ↪ Fin N) (w : SharedRawLatents d N (rawQuantizedDepth J r)),
      w ∈ sharedRawStackWindows T e K Kread ε er →
      |sharedRawOutput w x.val-P.idealReadout v b (rawQuantizedCube J a x.val)| ≤
        variationReadoutErrorCap (T.width (Fin.last (rawQuantizedDepth J r)))
          (readoutVariation v) Kread*er+readoutVariation v*δD := by
  intro τ k T hB hInitNoise hNoise hm her e w hw
  let R := rawQuantizedDepth J r
  let z := rawQuantizedCube J a x.val
  let eR := rawQuantizedReadoutWires P
  let fBit := fun i : Fin (T.width (Fin.last R)) => labelReal (P.bits z (Fin.last r) (eR.symm i))
  have hLast := raw_quantized_native_stack_bits P a hρ hρ₁ hδA hδA₁ hδ hG hExp
    v b B ε hε hF₀ hF x ha hx hB hInitNoise hNoise e w hw.1 hw.2.1
  have h := shared_raw_selected_readout_approx T e hm her.1 her.2 w hw x.val fBit hLast
  rw [rawQuantizedMarkerTeacher_readoutVariation] at h
  change |sharedRawOutput w x.val-(b+∑ i, v (eR.symm i)*fBit i)| ≤ _ at h
  have he := eR.symm.sum_comp (fun i => v i*labelReal (P.bits z (Fin.last r) i))
  rw [show (∑ i, v (eR.symm i)*fBit i) = ∑ i, v i*labelReal (P.bits z (Fin.last r) i) from he] at h
  exact h

end
end NeuralGeneralization.Agnostic
