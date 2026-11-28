import NeuralGeneralization.AgnosticCountingPadding
import Mathlib.Logic.Equiv.Fin.Basic

/-! Fixed-width counting programs can run in parallel while carrying
the program input on identity wires. -/

namespace NeuralGeneralization.Agnostic
open CountingGate

noncomputable section

namespace CountingLayers

theorem paddedGates_fanIn_le {i o t M : ℕ} (P : CountingLayers i o t) (h : P.maxWidth ≤ M)
    (l : Fin t) (j : Fin M) : (P.paddedGates h l j).fanIn ≤ P.maxFanIn := by
  induction P with
  | done => exact Fin.elim0 l
  | prepend g tail ih =>
    change max _ tail.maxWidth ≤ M at h
    refine Fin.cases ?_ (fun l => ?_) l
    · simp only [paddedGates,Fin.cases_zero,extendInputs_fanIn]
      unfold padCountingOutputs
      split_ifs with hj
      · exact (Finset.le_sup (f := fun i => (g i).fanIn) (Finset.mem_univ ⟨j.val,hj⟩)).trans
          (le_max_left _ _)
      · simp [anyLiterals,literalsGate_fanIn]
    · simp only [paddedGates,Fin.cases_succ]
      exact (ih _ l).trans (le_max_right _ _)

def ofFixedGates {M : ℕ} : ∀ {t : ℕ}, (Fin t → Fin M → CountingGate (Fin M)) →
    CountingLayers M M t
  | 0,_ => .done _
  | _+1,g => .prepend (g 0) (ofFixedGates (g ∘ Fin.succ))

theorem ofFixedGates_run {M t : ℕ} (g : Fin t → Fin M → CountingGate (Fin M)) (x : Fin M → Bool) :
    (ofFixedGates g).run x = (List.finRange t).foldl (fun s l => countLayer (g l) s) x := by
  induction t generalizing x with
  | zero => rfl
  | succ t ih =>
    rw [List.finRange_succ,List.foldl_cons,List.foldl_map]
    exact ih (g ∘ Fin.succ) _

theorem ofFixedGates_width {M t : ℕ} (g : Fin t → Fin M → CountingGate (Fin M)) :
    (ofFixedGates g).maxWidth = M := by
  induction t with
  | zero => rfl
  | succ t ih =>
    change max M (ofFixedGates (g ∘ Fin.succ)).maxWidth = M
    rw [ih,max_self]

theorem ofFixedGates_fanIn_le {M t S : ℕ} (g : Fin t → Fin M → CountingGate (Fin M))
    (hg : ∀ l j, (g l j).fanIn ≤ S) : (ofFixedGates g).maxFanIn ≤ S := by
  induction t with
  | zero => exact Nat.zero_le _
  | succ t ih =>
    change max (Finset.univ.sup fun j => (g 0 j).fanIn) (ofFixedGates (g ∘ Fin.succ)).maxFanIn ≤ S
    exact max_le (Finset.sup_le fun j _ => hg 0 j) (ih _ fun l j => hg l.succ j)

end CountingLayers

def parallelCountingIndex (k m M : ℕ) : Fin k ⊕ (Fin m × Fin M) ≃ Fin (k+m*M) :=
  (Equiv.sumCongr (Equiv.refl _) finProdFinEquiv).trans finSumFinEquiv

def parallelCountingBranch {k m M : ℕ} (b : Fin m) : Fin M ↪ Fin (k+m*M) where
  toFun j := parallelCountingIndex k m M (.inr (b,j))
  inj' _ _ h := congrArg Prod.snd (Sum.inr.inj ((parallelCountingIndex k m M).injective h))

def parallelCountingLayer {k m M : ℕ} (g : Fin m → Fin M → CountingGate (Fin M))
    (j : Fin (k+m*M)) : CountingGate (Fin (k+m*M)) :=
  match (parallelCountingIndex k m M).symm j with
  | .inl i => copyLiteral (parallelCountingIndex k m M (.inl i))
  | .inr (b,i) => (g b i).extendInputs (parallelCountingBranch b)

theorem parallelCountingLayer_input {k m M : ℕ} (g : Fin m → Fin M → CountingGate (Fin M))
    (x : Fin (k+m*M) → Bool) (i : Fin k) :
    countLayer (parallelCountingLayer g) x (parallelCountingIndex k m M (.inl i)) =
      x (parallelCountingIndex k m M (.inl i)) := by
  simp [countLayer,parallelCountingLayer,copyLiteral_eval]

theorem parallelCountingLayer_branch {k m M : ℕ} (g : Fin m → Fin M → CountingGate (Fin M))
    (x : Fin (k+m*M) → Bool) (b : Fin m) :
    countLayer (parallelCountingLayer g) x ∘ parallelCountingBranch b =
      countLayer (g b) (x ∘ parallelCountingBranch b) := by
  funext j
  simp only [Function.comp_apply,countLayer]
  unfold parallelCountingLayer
  simp only [show (parallelCountingBranch b) j = parallelCountingIndex k m M (.inr (b,j)) from rfl,
    Equiv.symm_apply_apply]
  exact extendInputs_eval _ _ _

theorem parallelCountingLayer_fanIn {k m M S : ℕ} (g : Fin m → Fin M → CountingGate (Fin M))
    (hg : ∀ b i, (g b i).fanIn ≤ S) (j : Fin (k+m*M)) :
    (parallelCountingLayer g j).fanIn ≤ max 1 S := by
  unfold parallelCountingLayer
  cases (parallelCountingIndex k m M).symm j with
  | inl => simp [copyLiteral,anyLiterals,literalsGate_fanIn]
  | inr bi =>
    rcases bi with ⟨b,i⟩
    exact (le_of_eq (extendInputs_fanIn _ _)).trans ((hg b i).trans (le_max_right _ _))

def parallelCountingProgram {k m M t : ℕ} (g : Fin m → Fin t → Fin M → CountingGate (Fin M)) :
    CountingLayers (k+m*M) (k+m*M) t :=
  CountingLayers.ofFixedGates fun l => parallelCountingLayer (fun b => g b l)

theorem parallelCountingProgram_input {k m M t : ℕ} (g : Fin m → Fin t → Fin M → CountingGate (Fin M))
    (x : Fin (k+m*M) → Bool) (i : Fin k) :
    (parallelCountingProgram g).run x (parallelCountingIndex k m M (.inl i)) =
      x (parallelCountingIndex k m M (.inl i)) := by
  unfold parallelCountingProgram
  rw [CountingLayers.ofFixedGates_run]
  induction List.finRange t generalizing x with
  | nil => rfl
  | cons l ls ih =>
    exact (ih _).trans (parallelCountingLayer_input _ _ _)

theorem parallelCountingProgram_branch {k m M t : ℕ} (g : Fin m → Fin t → Fin M → CountingGate (Fin M))
    (x : Fin (k+m*M) → Bool) (b : Fin m) :
    (parallelCountingProgram g).run x ∘ parallelCountingBranch b =
      (CountingLayers.ofFixedGates (g b)).run (x ∘ parallelCountingBranch b) := by
  unfold parallelCountingProgram
  rw [CountingLayers.ofFixedGates_run,CountingLayers.ofFixedGates_run]
  induction List.finRange t generalizing x with
  | nil => rfl
  | cons l ls ih =>
    simp only [List.foldl_cons]
    rw [ih,parallelCountingLayer_branch]

end
end NeuralGeneralization.Agnostic
