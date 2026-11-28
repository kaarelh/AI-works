import NeuralGeneralization.AgnosticRawCountingTrace
import NeuralGeneralization.AgnosticCountingResources

/-! Convert the compiler's rectangular counting layers to the selected
trace of the hierarchical prior. Rectangular widths are retained. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate CountingLayers
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 5500000
set_option backward.isDefEq.respectTransparency false

namespace RawCountingTrace

def single {d o : ℕ} (g : Fin o → CountingGate (Fin d)) : RawCountingTrace d 0 where
  width _ := o
  first := g
  internal s := Fin.elim0 s

private def prependWidths {r : ℕ} (k : ℕ) (width : Fin (r+1) → ℕ) : Fin (r+2) → ℕ
  | ⟨0,_⟩ => k
  | ⟨j+1,h⟩ => width ⟨j,by omega⟩

def prepend {d k r : ℕ} (g : Fin k → CountingGate (Fin d)) (Q : RawCountingTrace k r) :
    RawCountingTrace d (r+1) where
  width := prependWidths k Q.width
  first := g
  internal s := Fin.cases (motive := fun j =>
    Fin (prependWidths k Q.width j.succ) → CountingGate (Fin (prependWidths k Q.width j.castSucc)))
    Q.first (fun i => Q.internal i) s

theorem prepend_bits {d k r : ℕ} (g : Fin k → CountingGate (Fin d)) (Q : RawCountingTrace k r)
    (x : Cube d) (j : Fin (r+1)) :
    (prepend g Q).bits x j.succ = Q.bits (countLayer g x) j := by
  induction j using Fin.induction with
  | zero =>
    rw [bits_succ]
    change countLayer Q.first ((prepend g Q).bits x (0:Fin (r+2))) = Q.bits (countLayer g x) 0
    rw [(prepend g Q).bits_zero,Q.bits_zero]
    rfl
  | succ i ih =>
    rw [bits_succ,bits_succ]
    simp only [prepend,Fin.cases_succ]
    change countLayer (Q.internal i) ((prepend g Q).bits x i.castSucc.succ) =
      countLayer (Q.internal i) (Q.bits (countLayer g x) i.castSucc)
    rw [ih]

end RawCountingTrace

namespace CountingLayers

def rawTrace : ∀ {d o r : ℕ}, CountingLayers d o (r+1) → RawCountingTrace d r
  | _,_,0,.prepend g (.done _) => RawCountingTrace.single g
  | _,_,_+1,.prepend g tail => RawCountingTrace.prepend g (rawTrace tail)

theorem rawTrace_finalWidth {d o r : ℕ} (P : CountingLayers d o (r+1)) :
    P.rawTrace.width (Fin.last r) = o := by
  induction r generalizing d o with
  | zero =>
    cases P with
    | prepend g tail =>
      cases tail
      rfl
  | succ r ih =>
    cases P with
    | prepend g tail =>
      change tail.rawTrace.width (Fin.last r) = o
      exact ih tail

theorem rawTrace_run {d o r : ℕ} (P : CountingLayers d o (r+1)) (x : Cube d)
    (i : Fin (P.rawTrace.width (Fin.last r))) :
    P.rawTrace.bits x (Fin.last r) i = P.run x (Fin.cast P.rawTrace_finalWidth i) := by
  induction r generalizing d o with
  | zero =>
    cases P with
    | prepend g tail =>
      cases tail
      change (RawCountingTrace.single g).bits x 0 i = countLayer g x i
      rw [RawCountingTrace.bits_zero]
      rfl
  | succ r ih =>
    cases P with
    | prepend g tail =>
      change (RawCountingTrace.prepend g tail.rawTrace).bits x (Fin.last r).succ i =
        tail.run (countLayer g x) (Fin.cast tail.rawTrace_finalWidth i)
      rw [RawCountingTrace.prepend_bits]
      exact ih tail _ i

theorem rawTrace_width {d o r : ℕ} (P : CountingLayers d o (r+1)) (j : Fin (r+1)) :
    P.rawTrace.width j ≤ P.maxWidth := by
  induction r generalizing d o with
  | zero =>
    cases P with
    | prepend g tail =>
      cases tail
      exact le_max_right _ _
  | succ r ih =>
    cases P with
    | prepend g tail =>
      refine Fin.cases ?_ (fun j => ?_) j
      · exact tail.input_le_maxWidth.trans (le_max_right _ _)
      · exact (ih tail j).trans (le_max_right _ _)

theorem rawTrace_fanIn {d o r : ℕ} (P : CountingLayers d o (r+1)) :
    (∀ i, (P.rawTrace.first i).fanIn ≤ P.maxFanIn) ∧
    (∀ s i, (P.rawTrace.internal s i).fanIn ≤ P.maxFanIn) := by
  induction r generalizing d o with
  | zero =>
    cases P with
    | prepend g tail =>
      cases tail
      refine ⟨fun i => ?_,fun s => Fin.elim0 s⟩
      exact (Finset.le_sup (f := fun j => (g j).fanIn) (Finset.mem_univ i)).trans (le_max_left _ _)
  | succ r ih =>
    cases P with
    | prepend g tail =>
      have h := ih tail
      constructor
      · intro i
        exact (Finset.le_sup (f := fun j => (g j).fanIn) (Finset.mem_univ i)).trans (le_max_left _ _)
      · intro s
        refine Fin.cases ?_ (fun j i => ?_) s
        · intro i
          simp only [CountingLayers.maxFanIn]
          exact (h.1 i).trans (le_max_right _ _)
        · simp only [CountingLayers.maxFanIn]
          exact (h.2 j i).trans (le_max_right _ _)

theorem rawTrace_identityLayers_width (o r : ℕ) (j : Fin (r+1)) :
    (identityLayers o (r+1)).rawTrace.width j = o := by
  induction r with
  | zero => rfl
  | succ r ih =>
    refine Fin.cases ?_ (fun j => ?_) j
    · rfl
    · exact ih j

theorem rawTrace_copies_width {d o r s : ℕ} (P : CountingLayers d o (r+1))
    (j : Fin (s+r+1)) (hj : r+1 ≤ j.val) :
    ((identityLayers o s).append P).rawTrace.width j = o := by
  induction r generalizing d with
  | zero =>
    cases P with
    | prepend g tail =>
      cases tail
      cases s with
      | zero => rfl
      | succ s =>
        refine Fin.cases ?_ (fun j => ?_) j
        · rfl
        · exact rawTrace_identityLayers_width o s j
  | succ r ih =>
    cases P with
    | prepend g tail =>
      revert hj
      refine Fin.cases ?_ (fun i => ?_) j
      · intro h
        simp only [Fin.val_zero] at h
        omega
      · intro hi
        simp only [Fin.val_succ] at hi
        exact ih tail i (by omega)

end CountingLayers

namespace RawCountingTrace

def addDummy {d r : ℕ} (P : RawCountingTrace d r) : RawCountingTrace d r where
  width j := P.width j+1
  first := padCountingOutputs P.first
  internal s i := (padCountingOutputs (P.internal s) i).extendInputs (Fin.castLEEmb (Nat.le_succ _))

theorem addDummy_bits {d r : ℕ} (P : RawCountingTrace d r) (x : Cube d) (j : Fin (r+1))
    (i : Fin (P.width j)) : P.addDummy.bits x j (Fin.castSucc i) = P.bits x j i := by
  induction j using Fin.induction with
  | zero =>
    rw [bits_zero,bits_zero]
    change (padCountingOutputs P.first (Fin.castLE (Nat.le_succ _) i)).eval x = _
    rw [padCountingOutputs_on]
    rfl
  | succ s ih =>
    rw [bits_succ,bits_succ]
    change ((padCountingOutputs (P.internal s) (Fin.castLE (Nat.le_succ _) i)).extendInputs
      (Fin.castLEEmb (Nat.le_succ _))).eval (P.addDummy.bits x s.castSucc) = _
    rw [padCountingOutputs_on,extendInputs_eval]
    have he : (fun j => P.addDummy.bits x s.castSucc ((Fin.castLEEmb (Nat.le_succ _)) j)) = P.bits x s.castSucc :=
      funext ih
    rw [he]
    rfl

private theorem padCountingOutputs_fanIn_bounded {d o M S : ℕ} (g : Fin o → CountingGate (Fin d))
    (hg : ∀ j, (g j).fanIn ≤ S) (i : Fin M) : (padCountingOutputs g i).fanIn ≤ S := by
  unfold padCountingOutputs
  split_ifs with hi
  · exact hg ⟨i.val,hi⟩
  · simp [anyLiterals,literalsGate_fanIn]

theorem addDummy_fanIn {d r S : ℕ} (P : RawCountingTrace d r)
    (h₀ : ∀ i, (P.first i).fanIn ≤ S) (h : ∀ s i, (P.internal s i).fanIn ≤ S) :
    (∀ i, (P.addDummy.first i).fanIn ≤ S) ∧ (∀ s i, (P.addDummy.internal s i).fanIn ≤ S) := by
  refine ⟨padCountingOutputs_fanIn_bounded _ h₀,fun s i => ?_⟩
  unfold addDummy
  rw [extendInputs_fanIn]
  exact padCountingOutputs_fanIn_bounded _ (h s) i

def capThresholds {d r : ℕ} (P : RawCountingTrace d r) : RawCountingTrace d r where
  width := P.width
  first i := (P.first i).capThreshold
  internal s i := (P.internal s i).capThreshold

theorem capThresholds_bits {d r : ℕ} (P : RawCountingTrace d r) (x : Cube d) (j : Fin (r+1)) :
    P.capThresholds.bits x j = P.bits x j := by
  induction j using Fin.induction with
  | zero =>
    rw [bits_zero,bits_zero]
    exact funext fun _ => capThreshold_eval _ _
  | succ s ih =>
    rw [bits_succ,bits_succ]
    rw [ih]
    exact funext fun _ => capThreshold_eval _ _

end RawCountingTrace

end
end NeuralGeneralization.Agnostic
