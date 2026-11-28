import NeuralGeneralization.AgnosticRawQuantizedStack

/-! The selected affine rows agree with the quantizer and digital
gate equations at their respective stages. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 4800000
set_option backward.isDefEq.respectTransparency false

def rawQuantizedAnalogAt {d J r : ℕ} (P : RawCountingTrace (d*J) r) (s : Fin (2*J+1)) :
    RawQuantizerWire d J ≃ Fin (rawQuantizedWidths P (rawQuantizedAnalogStage J r s)) :=
  rawQuantizedAnalogWires P (by have := s.isLt; change s.val ≤ 2*J; omega)

def rawQuantizedDigitalAt {d J r : ℕ} (P : RawCountingTrace (d*J) r) (s : Fin (r+1)) :
    Fin (P.width s) ≃ Fin (rawQuantizedWidths P (rawQuantizedDigitalStage J s)) :=
  let e : s = (⟨(rawQuantizedDigitalStage J s).val-(2*J+1),by have := s.isLt; dsimp; omega⟩ : Fin (r+1)) :=
    Fin.ext (by dsimp; omega)
  (finCongr (congrArg P.width e)).trans (rawQuantizedDigitalWires P (by dsimp; omega))

private theorem rawQuantizedDigitalAt_val {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    (s : Fin (r+1)) (i : Fin (P.width s)) :
    (rawQuantizedDigitalAt P s i).val = i.val := rfl

theorem rawQuantizedMarkerTeacher_initial {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) (τ k G : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    (i : RawQuantizerWire d J) (u : Fin (d+1)) :
    (rawQuantizedMarkerTeacher P a τ k G v b).first (rawQuantizedAnalogAt P 0 i,u) =
      rawQuantizerInitialRow τ a i u := by
  let e := rawQuantizedAnalogWires P (s := 0) (Nat.zero_le _)
  change rawQuantizerInitialRow τ a (e.symm (e i)) u = _
  rw [Equiv.symm_apply_apply]

theorem rawQuantizedMarkerTeacher_analog_rows {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) (τ k G : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    (j : Fin J) (advance : Bool) (w : RawQuantizerWire d J) :
    let hp : 2*J ≤ rawQuantizedDepth J r := by unfold rawQuantizedDepth; omega
    let s := rawQuantizerPrefixLayer hp j advance
    let hs := rawQuantizerPrefixLayer_lt hp j advance
    let o := rawQuantizedAnalogAt P ⟨s.val+1,Nat.succ_lt_succ hs⟩ w
    let T := rawQuantizedMarkerTeacher P a τ k G v b
    T.bias s o = rawQuantizerStepBias τ k j advance w ∧
      ∀ z : RawQuantizerWire d J,
        T.hidden s (o,rawQuantizedAnalogAt P ⟨s.val,hs.trans (Nat.lt_succ_self _)⟩ z) =
          rawQuantizerStepWeight τ k j advance w z := by
  intro hp s hs o T
  have hj : (⟨s.val/2,by omega⟩ : Fin J) = j := by
    apply Fin.ext
    have hb : advance.toNat ≤ 1 := by cases advance <;> decide
    change (2*j.val+advance.toNat)/2 = j.val
    omega
  have hb : decide (s.val%2 = 1) = advance := by
    cases advance <;> simp [s,Bool.toNat]
  let e₀ := rawQuantizedAnalogWires P (s := s.succ) (by simp only [Fin.val_succ]; omega)
  let e₁ := rawQuantizedAnalogWires P (s := s.castSucc) hs.le
  constructor
  · change rawQuantizedBias P τ k G s o = _
    unfold rawQuantizedBias
    rw [dif_pos hs,hj,hb]
    change rawQuantizerStepBias τ k j advance (e₀.symm (e₀ w)) = _
    rw [Equiv.symm_apply_apply]
  · intro z
    change rawQuantizedWeight P τ k G s (o,rawQuantizedAnalogAt P ⟨s.val,hs.trans (Nat.lt_succ_self _)⟩ z) = _
    unfold rawQuantizedWeight
    rw [dif_pos hs,hj,hb]
    change rawQuantizerStepWeight τ k j advance (e₀.symm (e₀ w)) (e₁.symm (e₁ z)) = _
    rw [Equiv.symm_apply_apply,Equiv.symm_apply_apply]

abbrev rawQuantizedSwitchLayer (J r : ℕ) : Fin (rawQuantizedDepth J r) :=
  ⟨2*J,by dsimp only [rawQuantizedDepth]; omega⟩

abbrev rawQuantizedCountingLayer (J : ℕ) {r : ℕ} (j : Fin r) : Fin (rawQuantizedDepth J r) :=
  ⟨2*J+1+j.val,by have := j.isLt; dsimp only [rawQuantizedDepth]; omega⟩

private theorem counting_offset_congr {d r : ℕ} (P : RawCountingTrace d r) {j s : Fin r}
    (hj : j.val = s.val) {i : Fin (P.width j.succ)} {k : Fin (P.width s.succ)} (hi : i.val = k.val) :
    (P.internal j i).offset = (P.internal s k).offset := by
  have he : j = s := Fin.ext hj
  subst s
  rw [show i = k from Fin.ext hi]

private theorem counting_coefficient_congr {d r : ℕ} (P : RawCountingTrace d r) {j s : Fin r}
    (hj : j.val = s.val) {i : Fin (P.width j.succ)} {k : Fin (P.width s.succ)} (hi : i.val = k.val)
    {l : Fin (P.width j.castSucc)} {q : Fin (P.width s.castSucc)} (hl : l.val = q.val) :
    (P.internal j i).coefficient l = (P.internal s k).coefficient q := by
  have he : j = s := Fin.ext hj
  subst s
  rw [show i = k from Fin.ext hi,show l = q from Fin.ext hl]

theorem rawQuantizedMarkerTeacher_switch_affine {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) (τ k G : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    (f : Fin (rawQuantizedWidths P (rawQuantizedSwitchLayer J r).castSucc) → ℝ)
    (i : Fin (P.width 0)) :
    let T := rawQuantizedMarkerTeacher P a τ k G v b
    T.layerAffine (rawQuantizedSwitchLayer J r) f (rawQuantizedDigitalAt P 0 i) =
      G*(P.first i).signedAffine (fun j => f (rawQuantizedAnalogAt P (Fin.last (2*J)) (rawQuantizedDigitWire j))) := by
  intro T
  let s := rawQuantizedSwitchLayer J r
  let o := rawQuantizedDigitalAt P 0 i
  let e := rawQuantizedAnalogAt P (Fin.last (2*J))
  have hB : T.bias s o = -G*(P.first i).offset := by
    change rawQuantizedBias P τ k G s o = _
    unfold rawQuantizedBias
    rw [dif_neg (show ¬s.val < 2*J by change ¬2*J < 2*J; omega),dif_pos (show s.val = 2*J from rfl)]
    rfl
  have hW (w : RawQuantizerWire d J) :
      T.hidden s (o,e w) = G*rawQuantizedFirstCountCoefficient (P.first i) w := by
    change rawQuantizedWeight P τ k G s (o,e w) = _
    unfold rawQuantizedWeight
    rw [dif_neg (show ¬s.val < 2*J by change ¬2*J < 2*J; omega),dif_pos (show s.val = 2*J from rfl)]
    change G*rawQuantizedFirstCountCoefficient (P.first i) (e.symm (e w)) = _
    rw [Equiv.symm_apply_apply]
  change T.layerAffine s f o = _
  unfold SharedRawMarkerTeacher.layerAffine
  have hSum := (e.sum_comp (fun w => T.hidden s (o,w)*f w)).symm
  calc
    _ = -G*(P.first i).offset + ∑ w, T.hidden s (o,e w)*f (e w) := congrArg₂ (·+·) hB hSum
    _ = _ := by
      simp only [hW,mul_assoc,← Finset.mul_sum,rawQuantizedFirstCountCoefficient_sum,signedAffine,e]
      ring

theorem rawQuantizedMarkerTeacher_count_affine {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) (τ k G : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    (j : Fin r) (f : Fin (rawQuantizedWidths P (rawQuantizedCountingLayer J j).castSucc) → ℝ)
    (i : Fin (P.width j.succ)) :
    let T := rawQuantizedMarkerTeacher P a τ k G v b
    T.layerAffine (rawQuantizedCountingLayer J j) f (rawQuantizedDigitalAt P j.succ i) =
      G*(P.internal j i).signedAffine (fun l => f (rawQuantizedDigitalAt P j.castSucc l)) := by
  intro T
  let s := rawQuantizedCountingLayer J j
  let o := rawQuantizedDigitalAt P j.succ i
  let e := rawQuantizedDigitalAt P j.castSucc
  have hs : 2*J < s.val := by change 2*J < 2*J+1+j.val; omega
  have hB : T.bias s o = -G*(P.internal j i).offset := by
    change rawQuantizedBias P τ k G s o = _
    unfold rawQuantizedBias
    rw [dif_neg (not_lt.mpr hs.le),dif_neg hs.ne']
    simp [s,o,rawQuantizedDigitalAt,rawQuantizedDigitalWires,finCongr]
    apply Or.inl
    apply counting_offset_congr P
    · change (2*J+1+j.val)-(2*J+1) = j.val
      omega
    · rfl
  have hW (l : Fin (P.width j.castSucc)) : T.hidden s (o,e l) = G*(P.internal j i).coefficient l := by
    change rawQuantizedWeight P τ k G s (o,e l) = _
    unfold rawQuantizedWeight
    rw [dif_neg (not_lt.mpr hs.le),dif_neg hs.ne']
    simp [s,o,e,rawQuantizedDigitalAt,rawQuantizedDigitalWires,finCongr]
    apply Or.inl
    apply counting_coefficient_congr P
    · change (2*J+1+j.val)-(2*J+1) = j.val
      omega
    · rfl
    · rfl
  change T.layerAffine s f o = _
  unfold SharedRawMarkerTeacher.layerAffine
  have hSum := (e.sum_comp (fun w => T.hidden s (o,w)*f w)).symm
  calc
    _ = -G*(P.internal j i).offset + ∑ w, T.hidden s (o,e w)*f (e w) := congrArg₂ (·+·) hB hSum
    _ = _ := by
      simp only [hW,mul_assoc,← Finset.mul_sum,signedAffine,e]
      ring

end
end NeuralGeneralization.Agnostic
