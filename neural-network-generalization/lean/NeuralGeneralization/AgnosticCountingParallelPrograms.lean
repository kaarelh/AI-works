import NeuralGeneralization.AgnosticCountingFeatureAdvance

/-! A single rectangular program accepts common input and exposes every
output of a finite family of equal-depth counting programs. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers CountingGate ConcreteModel Function

noncomputable section
set_option maxHeartbeats 2200000
set_option backward.isDefEq.respectTransparency false

def parallelCountingPrograms {k m M t : ℕ} {o : Fin m → ℕ}
    (P : (j : Fin m) → CountingLayers (Fintype.card (Fin k)) (o j) t)
    (hW : ∀ j, (P j).maxWidth ≤ M) : CountingLayers k (k+m*M) (t+1) :=
  .prepend countingLoadBranches (parallelCountingProgram fun j => (P j).paddedGates (hW j))

theorem parallelCountingPrograms_width {k m M t : ℕ} {o : Fin m → ℕ}
    (P : (j : Fin m) → CountingLayers (Fintype.card (Fin k)) (o j) t)
    (hW : ∀ j, (P j).maxWidth ≤ M) : (parallelCountingPrograms P hW).maxWidth = k+m*M := by
  simp only [parallelCountingPrograms,CountingLayers.maxWidth,parallelCountingProgram,ofFixedGates_width]
  exact max_eq_right (Nat.le_add_right _ _)

theorem parallelCountingPrograms_fanIn {k m M t : ℕ} {o : Fin m → ℕ}
    (P : (j : Fin m) → CountingLayers (Fintype.card (Fin k)) (o j) t)
    (hW : ∀ j, (P j).maxWidth ≤ M) (hF : ∀ j, (P j).maxFanIn ≤ M) :
    (parallelCountingPrograms P hW).maxFanIn ≤ max 1 M := by
  change max (Finset.univ.sup (fun j => (countingLoadBranches j).fanIn))
    (parallelCountingProgram fun j => (P j).paddedGates (hW j)).maxFanIn ≤ _
  apply max_le (Finset.sup_le fun j _ => (countingLoadBranches_fanIn j).trans (le_max_left _ _))
  apply ofFixedGates_fanIn_le
  intro l
  exact parallelCountingLayer_fanIn _ (fun b i => ((P b).paddedGates_fanIn_le (hW b) l i).trans (hF b))

def parallelCountingOutput {k m M t : ℕ} {o : Fin m → ℕ}
    (P : (j : Fin m) → CountingLayers (Fintype.card (Fin k)) (o j) t)
    (hW : ∀ j, (P j).maxWidth ≤ M) (b : Fin m) (i : Fin (o b)) : Fin (k+m*M) :=
  parallelCountingBranch b (Fin.castLE ((P b).output_le_maxWidth.trans (hW b)) i)

theorem parallelCountingPrograms_run {k m M t : ℕ} {o : Fin m → ℕ}
    (P : (j : Fin m) → CountingLayers (Fintype.card (Fin k)) (o j) t)
    (hW : ∀ j, (P j).maxWidth ≤ M) (x : Cube k) (b : Fin m) (i : Fin (o b)) :
    (parallelCountingPrograms P hW).run x (parallelCountingOutput P hW b i) =
      (P b).run (x ∘ (Fintype.equivFin (Fin k)).symm) i := by
  simp only [parallelCountingPrograms,parallelCountingOutput,CountingLayers.run]
  let y : Cube (k+m*M) := countLayer countingLoadBranches x
  let g (b : Fin m) := (P b).paddedGates (hW b)
  let p := Fin.castLE ((P b).output_le_maxWidth.trans (hW b)) i
  change (parallelCountingProgram g).run y (parallelCountingBranch b p) = (P b).run (x ∘ (Fintype.equivFin (Fin k)).symm) i
  have h := congrFun (parallelCountingProgram_branch g y b) p
  simp only [Function.comp_apply,ofFixedGates_run] at h
  rw [h]
  change (List.finRange t).foldl (fun z l => countLayer ((P b).paddedGates (hW b) l) z)
    (y ∘ parallelCountingBranch b) p = _
  rw [(P b).paddedGates_run (hW b) (y ∘ parallelCountingBranch b) i]
  have he : (fun i => (y ∘ parallelCountingBranch b) (Fin.castLE ((P b).input_le_maxWidth.trans (hW b)) i)) =
      x ∘ (Fintype.equivFin (Fin k)).symm := by
    funext j
    exact countingLoadBranches_branch x _ _ j
  rw [he]

end
end NeuralGeneralization.Agnostic
