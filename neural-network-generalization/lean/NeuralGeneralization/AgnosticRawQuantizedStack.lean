import NeuralGeneralization.AgnosticRawQuantizerStrips

/-! The analog prefix and the compact counting program share one
native marked stack. Only the actual digit wires feed its first
counting layer. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 4200000

abbrev rawQuantizedDepth (J r : ℕ) : ℕ := 2*J+1+r

def rawQuantizedWidths {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    (s : Fin (rawQuantizedDepth J r+1)) : ℕ :=
  if h : s.val ≤ 2*J then Fintype.card (RawQuantizerWire d J)
  else P.width ⟨s.val-(2*J+1),by have := s.isLt; dsimp only [rawQuantizedDepth] at *; omega⟩

abbrev rawQuantizedAnalogStage (J r : ℕ) (s : Fin (2*J+1)) : Fin (rawQuantizedDepth J r+1) :=
  ⟨s.val,by have := s.isLt; dsimp only [rawQuantizedDepth] at *; omega⟩

abbrev rawQuantizedDigitalStage (J : ℕ) {r : ℕ} (s : Fin (r+1)) : Fin (rawQuantizedDepth J r+1) :=
  ⟨2*J+1+s.val,by have := s.isLt; dsimp only [rawQuantizedDepth] at *; omega⟩

theorem rawQuantizedWidths_analog {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    {s : Fin (rawQuantizedDepth J r+1)} (hs : s.val ≤ 2*J) :
    rawQuantizedWidths P s = Fintype.card (RawQuantizerWire d J) := dif_pos hs

theorem rawQuantizedWidths_digital {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    {s : Fin (rawQuantizedDepth J r+1)} (hs : 2*J < s.val) :
    rawQuantizedWidths P s = P.width ⟨s.val-(2*J+1),by have := s.isLt; dsimp only [rawQuantizedDepth] at *; omega⟩ := dif_neg (not_le.mpr hs)

def rawQuantizedAnalogWires {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    {s : Fin (rawQuantizedDepth J r+1)} (hs : s.val ≤ 2*J) :
    RawQuantizerWire d J ≃ Fin (rawQuantizedWidths P s) :=
  (Fintype.equivFin _).trans (finCongr (rawQuantizedWidths_analog P hs).symm)

def rawQuantizedDigitalWires {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    {s : Fin (rawQuantizedDepth J r+1)} (hs : 2*J < s.val) :
    Fin (P.width ⟨s.val-(2*J+1),by have := s.isLt; dsimp only [rawQuantizedDepth] at *; omega⟩) ≃ Fin (rawQuantizedWidths P s) :=
  finCongr (rawQuantizedWidths_digital P hs).symm

def rawQuantizedDigitWire {d J : ℕ} (u : Fin (d*J)) : RawQuantizerWire d J :=
  let z := (finProdFinEquiv : Fin d × Fin J ≃ Fin (d*J)).symm u
  (z.1,some z.2)

def rawQuantizedFirstCountCoefficient {d J : ℕ} (g : CountingGate (Fin (d*J)))
    (w : RawQuantizerWire d J) : ℝ :=
  match w.2 with
  | none => 0
  | some j => g.coefficient (finProdFinEquiv (w.1,j))

theorem rawQuantizedFirstCountCoefficient_sum {d J : ℕ} (g : CountingGate (Fin (d*J)))
    (f : RawQuantizerWire d J → ℝ) :
    (∑ w, rawQuantizedFirstCountCoefficient g w*f w) =
      ∑ u, g.coefficient u*f (rawQuantizedDigitWire u) := by
  let e : Fin d × Fin J ≃ Fin (d*J) := finProdFinEquiv
  rw [← e.sum_comp]
  simp only [rawQuantizedDigitWire,show finProdFinEquiv = e from rfl,Equiv.symm_apply_apply,
    Fintype.sum_prod_type,Fintype.sum_option,rawQuantizedFirstCountCoefficient,zero_mul,zero_add]

def rawQuantizedBias {d J r : ℕ} (P : RawCountingTrace (d*J) r) (τ k G : ℝ)
    (s : Fin (rawQuantizedDepth J r)) (i : Fin (rawQuantizedWidths P s.succ)) : ℝ :=
  if hs : s.val < 2*J then
    rawQuantizerStepBias τ k ⟨s.val/2,by omega⟩ (decide (s.val%2 = 1))
      ((rawQuantizedAnalogWires P (s := s.succ) (by simp only [Fin.val_succ]; omega)).symm i)
  else if he : s.val = 2*J then
    let e := rawQuantizedDigitalWires P (s := s.succ) (by simp [he])
    let v : Fin (P.width 0) := by
      have hk : (⟨s.succ.val-(2*J+1),by have := s.isLt; dsimp only [rawQuantizedDepth] at *; omega⟩ : Fin (r+1)) = 0 := Fin.ext (by simp [he])
      exact (finCongr (congrArg P.width hk)) (e.symm i)
    (-G)*(P.first v).offset
  else
    let j : Fin r := ⟨s.val-(2*J+1),by have := s.isLt; dsimp only [rawQuantizedDepth] at *; omega⟩
    let e := rawQuantizedDigitalWires P (s := s.succ) (by simp only [Fin.val_succ]; omega)
    let v : Fin (P.width j.succ) := by
      have hj : (⟨s.succ.val-(2*J+1),by have := s.isLt; dsimp only [rawQuantizedDepth] at *; omega⟩ : Fin (r+1)) = j.succ := Fin.ext (by
        simp only [j,Fin.val_succ]; omega)
      exact (finCongr (congrArg P.width hj)) (e.symm i)
    (-G)*(P.internal j v).offset

def rawQuantizedWeight {d J r : ℕ} (P : RawCountingTrace (d*J) r) (τ k G : ℝ)
    (s : Fin (rawQuantizedDepth J r))
    (p : Fin (rawQuantizedWidths P s.succ) × Fin (rawQuantizedWidths P s.castSucc)) : ℝ :=
  if hs : s.val < 2*J then
    rawQuantizerStepWeight τ k ⟨s.val/2,by omega⟩ (decide (s.val%2 = 1))
      ((rawQuantizedAnalogWires P (s := s.succ) (by simp only [Fin.val_succ]; omega)).symm p.1)
      ((rawQuantizedAnalogWires P (s := s.castSucc) hs.le).symm p.2)
  else if he : s.val = 2*J then
    let e := rawQuantizedDigitalWires P (s := s.succ) (by simp [he])
    let v : Fin (P.width 0) := by
      have hk : (⟨s.succ.val-(2*J+1),by have := s.isLt; dsimp only [rawQuantizedDepth] at *; omega⟩ : Fin (r+1)) = 0 := Fin.ext (by simp [he])
      exact (finCongr (congrArg P.width hk)) (e.symm p.1)
    G*rawQuantizedFirstCountCoefficient (P.first v)
      ((rawQuantizedAnalogWires P (s := s.castSucc) he.le).symm p.2)
  else
    let j : Fin r := ⟨s.val-(2*J+1),by have := s.isLt; dsimp only [rawQuantizedDepth] at *; omega⟩
    let e := rawQuantizedDigitalWires P (s := s.succ) (by simp only [Fin.val_succ]; omega)
    let q := rawQuantizedDigitalWires P (s := s.castSucc) (by change 2*J < s.val; omega)
    let v : Fin (P.width j.succ) := by
      have hj : (⟨s.succ.val-(2*J+1),by have := s.isLt; dsimp only [rawQuantizedDepth] at *; omega⟩ : Fin (r+1)) = j.succ := Fin.ext (by
        simp only [j,Fin.val_succ]; omega)
      exact (finCongr (congrArg P.width hj)) (e.symm p.1)
    G*(P.internal j v).coefficient (q.symm p.2)

def rawQuantizedReadoutWires {d J r : ℕ} (P : RawCountingTrace (d*J) r) :
    Fin (P.width (Fin.last r)) ≃ Fin (rawQuantizedWidths P (Fin.last (rawQuantizedDepth J r))) :=
  finCongr (congrArg P.width (show Fin.last r =
    (⟨rawQuantizedDepth J r-(2*J+1),by dsimp only [rawQuantizedDepth]; omega⟩ : Fin (r+1)) from Fin.ext (by
      simp only [Fin.val_last,rawQuantizedDepth]; omega))) |>.trans
    (rawQuantizedDigitalWires P (s := Fin.last (rawQuantizedDepth J r)) (by
      simp only [Fin.val_last,rawQuantizedDepth]; omega))

def rawQuantizedMarkerTeacher {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) (τ k G : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ) :
    SharedRawMarkerTeacher d (rawQuantizedDepth J r) where
  width := rawQuantizedWidths P
  first p := rawQuantizerInitialRow τ a
    ((rawQuantizedAnalogWires P (s := 0) (Nat.zero_le _)).symm p.1) p.2
  bias := rawQuantizedBias P τ k G
  hidden := rawQuantizedWeight P τ k G
  readout i := v ((rawQuantizedReadoutWires P).symm i)
  readoutBias := b

theorem rawQuantizedMarkerTeacher_readoutVariation {d J r : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) (τ k G : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ) :
    readoutVariation (rawQuantizedMarkerTeacher P a τ k G v b).readout = readoutVariation v :=
  (rawQuantizedReadoutWires P).symm.sum_comp (fun i => |v i|)

end
end NeuralGeneralization.Agnostic
