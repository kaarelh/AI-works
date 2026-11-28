import NeuralGeneralization.AgnosticCountingWireEmbedding
import NeuralGeneralization.AgnosticCountingComparison

/-! Rectangular counting layers with explicit width and depth.
Finite wire types can be reindexed without changing a gate's fan-in. -/

namespace NeuralGeneralization.Agnostic
open CountingGate Function
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 1900000

inductive CountingLayers : ℕ → ℕ → ℕ → Type
  | done (width : ℕ) : CountingLayers width width 0
  | prepend {input width output depth : ℕ} (gates : Fin width → CountingGate (Fin input))
      (rest : CountingLayers width output depth) : CountingLayers input output (depth+1)

namespace CountingLayers

def run {input output depth : ℕ} : CountingLayers input output depth → (Fin input → Bool) → Fin output → Bool
  | .done _, x => x
  | .prepend g tail, x => run tail (countLayer g x)

def maxWidth {input output depth : ℕ} : CountingLayers input output depth → ℕ
  | .done n => n
  | .prepend (input := n) _ tail => max n (maxWidth tail)

def maxFanIn {input output depth : ℕ} : CountingLayers input output depth → ℕ
  | .done _ => 0
  | .prepend g tail => max (Finset.univ.sup fun j => (g j).fanIn) (maxFanIn tail)

def append {i o f t s : ℕ} (b : CountingLayers o f s) :
    CountingLayers i o t → CountingLayers i f (s+t)
  | .done _ => b
  | .prepend g tail => .prepend g (append b tail)

theorem run_append {i o f t s : ℕ} (b : CountingLayers o f s) (a : CountingLayers i o t)
    (x : Fin i → Bool) : (append b a).run x = b.run (a.run x) := by
  induction a with
  | done => rfl
  | prepend g tail ih => exact ih b (countLayer g x)

theorem maxWidth_append {i o f t s : ℕ} (b : CountingLayers o f s) (a : CountingLayers i o t) :
    (append b a).maxWidth ≤ max a.maxWidth b.maxWidth := by
  induction a with
  | done => exact le_max_right _ _
  | prepend g tail ih =>
    simp only [append,maxWidth]
    exact max_le ((le_max_left _ _).trans (le_max_left _ _))
      ((ih b).trans (max_le_max (le_max_right _ _) le_rfl))

theorem maxFanIn_append {i o f t s : ℕ} (b : CountingLayers o f s) (a : CountingLayers i o t) :
    (append b a).maxFanIn = max a.maxFanIn b.maxFanIn := by
  induction a with
  | done => simp only [append,maxFanIn,zero_max]
  | prepend g tail ih =>
    simp only [append,maxFanIn,ih,max_assoc]

end CountingLayers

def enumeratedCountingLayer {I J : Type*} [Fintype I] [Fintype J] (g : J → CountingGate I) :
    Fin (Fintype.card J) → CountingGate (Fin (Fintype.card I)) :=
  fun j => (g ((Fintype.equivFin J).symm j)).extendInputs (Fintype.equivFin I).toEmbedding

theorem enumeratedCountingLayer_run {I J : Type*} [Fintype I] [Fintype J] (g : J → CountingGate I)
    (x : I → Bool) (j : J) :
    countLayer (enumeratedCountingLayer g) (x ∘ (Fintype.equivFin I).symm) (Fintype.equivFin J j) =
      countLayer g x j := by
  unfold countLayer enumeratedCountingLayer
  simp only [Equiv.symm_apply_apply,extendInputs_eval,Function.comp_apply,Equiv.toEmbedding_apply]

theorem enumeratedCountingLayer_fanIn {I J : Type*} [Fintype I] [Fintype J] (g : J → CountingGate I)
    (j : Fin (Fintype.card J)) :
    (enumeratedCountingLayer g j).fanIn = (g ((Fintype.equivFin J).symm j)).fanIn := by
  unfold enumeratedCountingLayer
  exact extendInputs_fanIn _ _

end
end NeuralGeneralization.Agnostic
