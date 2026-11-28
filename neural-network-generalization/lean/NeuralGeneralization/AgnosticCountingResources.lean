import NeuralGeneralization.AgnosticCountingParallel

/-! Thresholds above fan-in can be capped without changing a gate's
Boolean function. Identity layers increase depth without increasing
either width or gate fan-in. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers CountingGate ConcreteModel

noncomputable section
set_option backward.isDefEq.respectTransparency false

namespace CountingGate

def capThreshold {I : Type*} [Fintype I] (g : CountingGate I) : CountingGate I :=
  { g with threshold := min g.threshold (g.fanIn+1) }

theorem capThreshold_eval {I : Type*} [Fintype I] (g : CountingGate I) (x : I → Bool) :
    g.capThreshold.eval x = g.eval x := by
  have hCount : g.count x ≤ g.fanIn := by
    unfold count fanIn
    apply Finset.sum_le_sum
    intro i _
    split_ifs <;> omega
  apply Bool.eq_iff_iff.mpr
  change decide (min g.threshold (g.fanIn+1) ≤ g.count x) = true ↔
    decide (g.threshold ≤ g.count x) = true
  simp only [decide_eq_true_eq,min_le_iff]
  omega

end CountingGate

namespace CountingCircuit

def capThresholds {d m r : ℕ} (C : CountingCircuit d m r) : CountingCircuit d m r :=
  ⟨fun i => (C.first i).capThreshold,fun s i => (C.internal s i).capThreshold⟩

theorem capThresholds_finalBits {d m r : ℕ} (C : CountingCircuit d m r) (x : Cube d) :
    C.capThresholds.finalBits x = C.finalBits x := by
  have hFirst : C.capThresholds.firstBits = C.firstBits := by
    funext x i
    exact (C.first i).capThreshold_eval x
  have hStep : C.capThresholds.stepBits = C.stepBits := by
    funext x s i
    exact (C.internal s i).capThreshold_eval x
  simp only [finalBits,hFirst,hStep]

end CountingCircuit

namespace CountingLayers

def identityLayers (n : ℕ) : (t : ℕ) → CountingLayers n n t
  | 0 => .done n
  | t+1 => .prepend (fun i => copyLiteral i) (identityLayers n t)

theorem identityLayers_run {n : ℕ} (t : ℕ) (x : Cube n) :
    (identityLayers n t).run x = x := by
  induction t with
  | zero => rfl
  | succ t ih =>
    have h : countLayer (fun (i : Fin n) => copyLiteral i) x = x :=
      funext fun i => by simp [countLayer,copyLiteral_eval]
    change (identityLayers n t).run (countLayer (fun i : Fin n => copyLiteral i) x) = x
    rw [h,ih]

theorem identityLayers_width (n t : ℕ) : (identityLayers n t).maxWidth = n := by
  induction t with
  | zero => rfl
  | succ t ih => simp only [identityLayers,CountingLayers.maxWidth,ih,max_self]

theorem identityLayers_fanIn (n t : ℕ) : (identityLayers n t).maxFanIn ≤ 1 := by
  induction t with
  | zero => exact Nat.zero_le _
  | succ t ih =>
    change max (Finset.univ.sup (fun i : Fin n => (copyLiteral i).fanIn)) _ ≤ _
    exact max_le (Finset.sup_le fun i _ => by simp [copyLiteral,anyLiterals,literalsGate_fanIn]) ih

theorem uniformCircuit_fanIn {d o r M : ℕ} (P : CountingLayers d o (r+1))
    (h : P.maxWidth ≤ M) :
    (∀ i, ((P.uniformCircuit h).first i).fanIn ≤ P.maxFanIn) ∧
    (∀ s i, ((P.uniformCircuit h).internal s i).fanIn ≤ P.maxFanIn) := by
  cases P with
  | prepend g tail =>
    constructor
    · intro i
      change (padCountingOutputs g i).fanIn ≤ max (Finset.univ.sup _) tail.maxFanIn
      unfold padCountingOutputs
      split_ifs with hi
      · exact (Finset.le_sup (f := fun j => (g j).fanIn) (Finset.mem_univ ⟨i.val,hi⟩)).trans (le_max_left _ _)
      · simp [anyLiterals,literalsGate_fanIn]
    · intro s i
      exact (tail.paddedGates_fanIn_le _ s i).trans (le_max_right _ _)

end CountingLayers

end
end NeuralGeneralization.Agnostic
