import NeuralGeneralization.AgnosticCountingParallel
import NeuralGeneralization.AgnosticCountingComparisonBudget
import NeuralGeneralization.AgnosticBooleanPathExpansion

/-! Twelve counting layers evaluate the hidden activity bits of a ReLU
layer and intersect each activity bit with every preceding path feature. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers CountingGate ConcreteModel Function

noncomputable section
set_option maxHeartbeats 2400000
set_option backward.isDefEq.respectTransparency false

def countingLoadBranches {k m M : ℕ} (j : Fin (k+m*M)) : CountingGate (Fin k) :=
  match (parallelCountingIndex k m M).symm j with
  | .inl i => copyLiteral i
  | .inr (_,i) =>
    if h : i.val < Fintype.card (Fin k) then copyLiteral ((Fintype.equivFin (Fin k)).symm ⟨i.val,h⟩)
    else anyLiterals ∅ (fun _ => false)

theorem countingLoadBranches_input {k m M : ℕ} (x : Cube k) (i : Fin k) :
    countLayer countingLoadBranches x (parallelCountingIndex k m M (.inl i)) = x i := by
  simp [countLayer,countingLoadBranches,copyLiteral_eval]

theorem countingLoadBranches_branch {k m M : ℕ} (x : Cube k) (b : Fin m)
    (h : Fintype.card (Fin k) ≤ M) (i : Fin (Fintype.card (Fin k))) :
    countLayer countingLoadBranches x (parallelCountingBranch b (Fin.castLE h i)) =
      x ((Fintype.equivFin (Fin k)).symm i) := by
  have hi : i.val < k := i.prop.trans_le (by simp)
  simp [countLayer,countingLoadBranches,parallelCountingBranch,hi,copyLiteral_eval]

theorem countingLoadBranches_fanIn {k m M : ℕ} (j : Fin (k+m*M)) :
    (countingLoadBranches j).fanIn ≤ 1 := by
  classical
  unfold countingLoadBranches
  rcases (parallelCountingIndex k m M).symm j with i | ⟨b,i⟩
  · simp [copyLiteral,anyLiterals,literalsGate_fanIn]
  · change (if h : i.val < Fintype.card (Fin k) then
        copyLiteral ((Fintype.equivFin (Fin k)).symm ⟨i.val,h⟩) else anyLiterals ∅ (fun _ => false)).fanIn ≤ 1
    split_ifs <;> simp [copyLiteral,anyLiterals,literalsGate_fanIn]

def countingExtractFeatures {k m M : ℕ} (bit : Fin m → Fin M) (j : Fin (m*k)) :
    CountingGate (Fin (k+m*M)) :=
  let p := finProdFinEquiv.symm j
  allLiterals {parallelCountingBranch p.1 (bit p.1),parallelCountingIndex k m M (.inl p.2)}
    (fun _ => false)

theorem countingExtractFeatures_eval {k m M : ℕ} (bit : Fin m → Fin M)
    (x : Cube (k+m*M)) (j : Fin (m*k)) :
    let p := finProdFinEquiv.symm j
    countLayer (countingExtractFeatures bit) x j =
      (x (parallelCountingBranch p.1 (bit p.1)) && x (parallelCountingIndex k m M (.inl p.2))) := by
  dsimp only [countLayer,countingExtractFeatures]
  apply Bool.eq_iff_iff.mpr
  rw [allLiterals_eval,Bool.and_eq_true_iff]
  simp

theorem countingExtractFeatures_fanIn {k m M : ℕ} (bit : Fin m → Fin M) (j : Fin (m*k)) :
    (countingExtractFeatures bit j).fanIn ≤ 2 := by
  unfold countingExtractFeatures allLiterals
  rw [literalsGate_fanIn]
  exact (Finset.card_insert_le _ _).trans (by simp)

def countingFeatureAdvanceBudget (k m : ℕ) : ℕ :=
  k+(m+1)*countedComparisonBudget k (k+2) (k+3)+m*k+2

theorem booleanFeatureAdvance_counting {d w k n : ℕ} (e : BooleanFeatureExpansion d w k)
    (W : Fin n → Fin w → ℝ) :
    ∃ P : CountingLayers k (w*k) 12,
      P.maxWidth ≤ countingFeatureAdvanceBudget k w ∧
      P.maxFanIn ≤ countingFeatureAdvanceBudget k w ∧
      ∀ x : Cube d, P.run (e.features x) = (e.advance W).features x := by
  let M := countedComparisonBudget k (k+2) (k+3)
  let a (j : Fin w) : Fin (k+1) → ℝ := Fin.cases 0 (e.coefficients j)
  have hAff (j : Fin w) (x : Cube d) : booleanAffineValue (a j) (e.features x) = e.evaluate x j := by
    unfold booleanAffineValue BooleanFeatureExpansion.evaluate
    rw [Fin.sum_univ_succ]
    simp only [a,Fin.cases_zero,Fin.cases_succ,mul_zero,zero_add]
    apply Finset.sum_congr rfl
    intro i _
    cases hi : e.features x i <;> simp [booleanAffineRow,hi,booleanFeatureValue]
  choose P hWidth hFanIn hEval using fun j => affineBoolean_counting_threshold (a j)
  let padded (j : Fin w) := (P j).paddedGates (hWidth j)
  let parallel : CountingLayers (k+w*M) (k+w*M) 10 := parallelCountingProgram padded
  let bit (j : Fin w) := Fin.castLE ((P j).output_le_maxWidth.trans (hWidth j)) (Fintype.equivFin Unit ())
  let finish : CountingLayers (k+w*M) (w*k) 1 :=
    .prepend (countingExtractFeatures bit) (.done _)
  let C : CountingLayers k (w*k) 12 :=
    .prepend countingLoadBranches (finish.append parallel)
  let B := countingFeatureAdvanceBudget k w
  have hB : k ≤ B ∧ k+w*M ≤ B ∧ w*k ≤ B ∧ 2 ≤ B ∧ M ≤ B := by
    change k ≤ k+(w+1)*M+w*k+2 ∧ k+w*M ≤ k+(w+1)*M+w*k+2 ∧
      w*k ≤ k+(w+1)*M+w*k+2 ∧ 2 ≤ k+(w+1)*M+w*k+2 ∧ M ≤ k+(w+1)*M+w*k+2
    rw [Nat.add_mul,one_mul]
    omega
  refine ⟨C,?_,?_,?_⟩
  · change max k (finish.append parallel).maxWidth ≤ B
    apply max_le hB.1
    apply (maxWidth_append finish parallel).trans
    have hParallel : parallel.maxWidth = k+w*M := ofFixedGates_width _
    rw [hParallel]
    exact max_le hB.2.1 (max_le hB.2.1 hB.2.2.1)
  · change max (Finset.univ.sup fun j => (countingLoadBranches j).fanIn) (finish.append parallel).maxFanIn ≤ B
    rw [maxFanIn_append]
    apply max_le (Finset.sup_le fun j _ => (countingLoadBranches_fanIn j).trans (by omega))
    apply max_le ?_ (max_le (Finset.sup_le fun j _ => (countingExtractFeatures_fanIn bit j).trans hB.2.2.2.1)
      (Nat.zero_le _))
    apply ofFixedGates_fanIn_le
    intro l j
    exact (parallelCountingLayer_fanIn _ (fun b i => ((P b).paddedGates_fanIn_le (hWidth b) l i).trans
      (hFanIn b)) j).trans (max_le (by omega) hB.2.2.2.2)
  intro x
  let y : Cube (k+w*M) := countLayer countingLoadBranches (e.features x)
  funext j
  let p : Fin w × Fin k := finProdFinEquiv.symm j
  change (finish.append parallel).run y j = (e.advance W).features x j
  rw [run_append]
  change countLayer (countingExtractFeatures bit) (parallel.run y) j = _
  rw [countingExtractFeatures_eval]
  have hKeep := (parallelCountingProgram_input padded y p.2).trans (countingLoadBranches_input (e.features x) p.2)
  have hBit : parallel.run y (parallelCountingBranch p.1 (bit p.1)) = decide (0 < e.evaluate x p.1) := by
    have hs := congrFun (parallelCountingProgram_branch padded y p.1) (bit p.1)
    simp only [Function.comp_apply,ofFixedGates_run] at hs
    rw [hs]
    change _ = decide (0 < e.evaluate x p.1)
    rw [(P p.1).paddedGates_run (hWidth p.1) (y ∘ parallelCountingBranch p.1) (Fintype.equivFin Unit ())]
    have hLoad : (fun i => (y ∘ parallelCountingBranch p.1) (Fin.castLE ((P p.1).input_le_maxWidth.trans
      (hWidth p.1)) i)) = e.features x ∘ (Fintype.equivFin (Fin k)).symm := by
      funext i
      exact countingLoadBranches_branch (e.features x) _ _ i
    rw [hLoad]
    apply Bool.eq_iff_iff.mpr
    rw [decide_eq_true_eq,← hAff]
    exact hEval p.1 (e.features x)
  change (parallel.run y (parallelCountingBranch p.1 (bit p.1)) &&
    parallel.run y (parallelCountingIndex k w M (.inl p.2))) = _
  rw [hBit,hKeep]
  rfl

end
end NeuralGeneralization.Agnostic
