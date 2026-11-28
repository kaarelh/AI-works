import NeuralGeneralization.AgnosticCountingLayers
import NeuralGeneralization.AgnosticCountingCircuitBudget
import Mathlib.Data.Fin.Embedding

/-! Rectangular counting programs realize the same signed wires after
padding to one uniform physical hidden width. -/

namespace NeuralGeneralization.Agnostic
open CountingGate ConcreteModel
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2700000
set_option backward.isDefEq.respectTransparency false

def padCountingOutputs {i o M : ℕ} (g : Fin o → CountingGate (Fin i))
    (j : Fin M) : CountingGate (Fin i) :=
  if h : j.val < o then g ⟨j.val,h⟩ else anyLiterals ∅ (fun _ => false)

theorem padCountingOutputs_on {i o M : ℕ} (g : Fin o → CountingGate (Fin i)) (h : o ≤ M) (j : Fin o) :
    padCountingOutputs g (Fin.castLE h j) = g j := dif_pos j.prop

namespace CountingLayers

variable {i o t M : ℕ}

theorem input_le_maxWidth (P : CountingLayers i o t) : i ≤ P.maxWidth := by
  cases P
  · exact le_rfl
  · exact le_max_left _ _

theorem output_le_maxWidth (P : CountingLayers i o t) : o ≤ P.maxWidth := by
  induction P with
  | done => exact le_rfl
  | prepend _ _ ih => exact ih.trans (le_max_right _ _)

def paddedGates {M : ℕ} : ∀ {i o t : ℕ}, (P : CountingLayers i o t) →
    P.maxWidth ≤ M → Fin t → Fin M → CountingGate (Fin M)
  | _,_,_,.done _, _, j => Fin.elim0 j
  | _,_,_,.prepend g tail, h, j =>
    Fin.cases
      (fun k => (padCountingOutputs g k).extendInputs (Fin.castLEEmb ((le_max_left _ _).trans h)))
      (paddedGates tail ((le_max_right _ _).trans h)) j

theorem paddedGates_run (P : CountingLayers i o t) (h : P.maxWidth ≤ M) (x : Fin M → Bool) :
    let eval := (List.finRange t).foldl (fun s j => countLayer (P.paddedGates h j) s) x
    ∀ k : Fin o, eval (Fin.castLE (P.output_le_maxWidth.trans h) k) =
      P.run (fun j => x (Fin.castLE (P.input_le_maxWidth.trans h) j)) k := by
  induction P generalizing x with
  | done => exact fun _ => rfl
  | prepend g tail ih =>
    change max _ tail.maxWidth ≤ M at h
    intro s k
    unfold s
    rw [List.finRange_succ,List.foldl_cons,List.foldl_map]
    simp only [paddedGates,Fin.cases_zero,Fin.cases_succ,CountingLayers.run]
    have hTail : tail.maxWidth ≤ M := (le_max_right _ _).trans h
    let x' : Fin M → Bool := countLayer (fun k => (padCountingOutputs g k).extendInputs
      (Fin.castLEEmb ((le_max_left _ _).trans h))) x
    have he : (fun j => x' (Fin.castLE (tail.input_le_maxWidth.trans hTail) j)) =
      countLayer g (fun a => x (Fin.castLE ((le_max_left _ _).trans h) a)) := by
      funext j
      unfold x' countLayer
      simp only [padCountingOutputs_on,extendInputs_eval,Fin.coe_castLEEmb]
    change (List.finRange _).foldl (fun s j => countLayer (tail.paddedGates hTail j) s) x'
      (Fin.castLE (tail.output_le_maxWidth.trans hTail) k) = _
    exact (ih hTail x' k).trans (congrArg (fun z => tail.run z k) he)

def uniformCircuit {d o r M : ℕ} :
    (P : CountingLayers d o (r+1)) → P.maxWidth ≤ M → CountingCircuit d M r
  | .prepend g tail, h =>
    ⟨padCountingOutputs g,tail.paddedGates ((le_max_right _ _).trans h)⟩

theorem uniformCircuit_run {d o r M : ℕ} (P : CountingLayers d o (r+1))
    (h : P.maxWidth ≤ M) (x : Cube d) (k : Fin o) :
    (P.uniformCircuit h).finalBits x (Fin.castLE (P.output_le_maxWidth.trans h) k) = P.run x k := by
  cases P with
  | prepend g tail =>
    unfold uniformCircuit CountingCircuit.finalBits CountingCircuit.firstBits CountingCircuit.stepBits CountingLayers.run
    let hTail : tail.maxWidth ≤ M := (le_max_right _ _).trans h
    let x' : Fin M → Bool := countLayer (padCountingOutputs g) x
    have hIn : (fun j => x' (Fin.castLE (tail.input_le_maxWidth.trans hTail) j)) = countLayer g x := by
      funext j
      unfold x' countLayer
      rw [padCountingOutputs_on]
    change (List.finRange _).foldl (fun s j => countLayer (tail.paddedGates hTail j) s) x'
      (Fin.castLE (tail.output_le_maxWidth.trans hTail) k) = _
    exact (paddedGates_run tail hTail x' k).trans (congrArg (fun z => tail.run z k) hIn)

end CountingLayers

end
end NeuralGeneralization.Agnostic
