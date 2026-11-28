import NeuralGeneralization.AgnosticCountingFeatureAdvance
import NeuralGeneralization.AgnosticAffineReluTeacher

/-! A ReLU teacher's Boolean path features have a coefficient-independent
counting program with twelve layers per hidden layer. -/

namespace NeuralGeneralization.Agnostic
open CountingGate CountingLayers ConcreteModel BatchTwoActivation BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 2400000
set_option backward.isDefEq.respectTransparency false

theorem countedComparisonBudget_mono {n J base n' J' base' : ℕ}
    (hn : n ≤ n') (hJ : J ≤ J') (hBase : base ≤ base') :
    countedComparisonBudget n J base ≤ countedComparisonBudget n' J' base' := by
  dsimp [countedComparisonBudget]
  gcongr

theorem countingFeatureAdvanceBudget_mono {k m k' m' : ℕ} (hk : k ≤ k') (hm : m ≤ m') :
    countingFeatureAdvanceBudget k m ≤ countingFeatureAdvanceBudget k' m' := by
  unfold countingFeatureAdvanceBudget
  gcongr
  exact countedComparisonBudget_mono hk (Nat.add_le_add_right hk _) (Nat.add_le_add_right hk _)

def countingBooleanInput {d : ℕ} (j : Fin (d+1)) : CountingGate (Fin d) :=
  Fin.cases (allLiterals ∅ (fun _ => false)) (fun i => copyLiteral i) j

theorem countingBooleanInput_run {d : ℕ} (x : Cube d) :
    countLayer countingBooleanInput x = Fin.cases true x := by
  funext j
  refine Fin.cases ?_ (fun j => ?_) j
  · simp [countLayer,countingBooleanInput,allLiterals_eval]
  · simp [countLayer,countingBooleanInput,copyLiteral_eval]

theorem countingBooleanInput_fanIn {d : ℕ} (j : Fin (d+1)) :
    (countingBooleanInput j).fanIn ≤ 1 := by
  refine Fin.cases ?_ (fun j => ?_) j
  · simp [countingBooleanInput,allLiterals,literalsGate_fanIn]
  · simp [countingBooleanInput,copyLiteral,anyLiterals,literalsGate_fanIn]

def countingReluPathBudget (d m depth : ℕ) : ℕ :=
  countingFeatureAdvanceBudget ((d+1)*m^depth) m

theorem countingReluPathBudget_mono {d m depth depth' : ℕ} (hm : 0 < m) (hd : depth ≤ depth') :
    countingReluPathBudget d m depth ≤ countingReluPathBudget d m depth' :=
  countingFeatureAdvanceBudget_mono (Nat.mul_le_mul_left _ (Nat.pow_le_pow_right hm hd)) le_rfl

theorem counted_hidden_prefix_expansion {d m r : ℕ} (hm : 0 < m) (w : Weights d m r)
    (ss : List (Fin r)) :
    ∃ (e : BooleanFeatureExpansion d m ((d+1)*m^ss.length))
      (P : CountingLayers d ((d+1)*m^ss.length) (12*ss.length+1)),
      P.maxWidth ≤ countingReluPathBudget d m ss.length ∧
      P.maxFanIn ≤ countingReluPathBudget d m ss.length ∧
      (∀ x : Cube d, P.run x = e.features x) ∧
      ∀ (x : Cube d) (i : Fin m),
        ss.foldl (hiddenStep relu w) (ConcreteModel.firstHidden relu w x) i = relu (e.evaluate x i) := by
  induction ss using List.reverseRecOn with
  | nil =>
    simp only [List.foldl_nil]
    rw [show (d+1)*m^([] : List (Fin r)).length = d+1 by simp]
    refine ⟨booleanFirstExpansion w,.prepend countingBooleanInput (.done _),?_,?_,?_,?_⟩
    · simp only [CountingLayers.maxWidth,countingReluPathBudget,List.length_nil,pow_zero,mul_one,
        countingFeatureAdvanceBudget,max_le_iff]
      omega
    · simp only [CountingLayers.maxFanIn,countingReluPathBudget,List.length_nil,pow_zero,mul_one,Nat.max_zero]
      exact (Finset.sup_le fun j _ => countingBooleanInput_fanIn j).trans (by
        unfold countingFeatureAdvanceBudget
        omega)
    · exact countingBooleanInput_run
    · intro x i
      rw [booleanFirstExpansion_evaluate,ConcreteModel.firstHidden]
  | append_singleton ss s ih =>
    obtain ⟨e,P,hW,hF,hRun,hE⟩ := ih
    let A := fun i j => w (.inr (.inl (s,i,j)))
    obtain ⟨Q,hQW,hQF,hQRun⟩ := booleanFeatureAdvance_counting e A
    have hSize : (d+1)*m^(ss++[s]).length = m*((d+1)*m^ss.length) := by
      simp only [List.length_append,List.length_singleton,pow_succ]
      ring
    have hDepth : 12*(ss++[s]).length+1 = 12+(12*ss.length+1) := by simp; omega
    have hMon := countingReluPathBudget_mono (d := d) hm (show ss.length ≤ (ss++[s]).length by simp)
    have hQ : countingFeatureAdvanceBudget ((d+1)*m^ss.length) m ≤ countingReluPathBudget d m (ss++[s]).length := hMon
    rw [hSize,hDepth]
    refine ⟨e.advance A,Q.append P,?_,?_,?_,?_⟩
    · exact (maxWidth_append Q P).trans (max_le (hW.trans hMon) (hQW.trans hQ))
    · rw [maxFanIn_append]
      exact max_le (hF.trans hMon) (hQF.trans hQ)
    · intro x
      rw [run_append,hRun,hQRun]
    · intro x i
      rw [BooleanFeatureExpansion.advance_evaluate,List.foldl_append]
      simp only [List.foldl_cons,List.foldl_nil,hiddenStep,hE,A]

theorem counted_relu_readout_expansion {d m r : ℕ} (hm : 0 < m) (w : Weights d m r) :
    ∃ (e : BooleanFeatureExpansion d 1 ((d+1)*m^(r+1)))
      (P : CountingLayers d ((d+1)*m^(r+1)) (12*(r+1)+1)),
      P.maxWidth ≤ countingReluPathBudget d m (r+1) ∧
      P.maxFanIn ≤ countingReluPathBudget d m (r+1) ∧
      (∀ x : Cube d, P.run x = e.features x) ∧
      ∀ x : Cube d, networkOutput relu w x = e.evaluate x 0 := by
  have h := counted_hidden_prefix_expansion hm w (List.finRange r)
  rw [List.length_finRange] at h
  obtain ⟨e,P,hW,hF,hRun,hE⟩ := h
  let A : Fin 1 → Fin m → ℝ := fun _ j => w (.inr (.inr j))
  obtain ⟨Q,hQW,hQF,hQRun⟩ := booleanFeatureAdvance_counting e A
  have hSize : (d+1)*m^(r+1) = m*((d+1)*m^r) := by rw [pow_succ]; ring
  have hDepth : 12*(r+1)+1 = 12+(12*r+1) := by omega
  have hMon := countingReluPathBudget_mono (d := d) hm (show r ≤ r+1 by omega)
  rw [hSize,hDepth]
  refine ⟨e.advance A,Q.append P,?_,?_,?_,?_⟩
  · exact (maxWidth_append Q P).trans (max_le (hW.trans hMon) (hQW.trans hMon))
  · rw [maxFanIn_append]
    exact max_le (hF.trans hMon) (hQF.trans hMon)
  · intro x
    rw [run_append,hRun,hQRun]
  · intro x
    rw [BooleanFeatureExpansion.advance_evaluate,networkOutput]
    exact Finset.sum_congr rfl (fun i _ => congrArg (fun y => w (.inr (.inr i))*y) (hE x i))

theorem AffineReluTeacher.counted_boolean_path_expansion {d m r : ℕ} (g : AffineReluTeacher d m r) :
    ∃ (e : BooleanFeatureExpansion d 1 ((d+1)*(m+1)^(r+1)))
      (P : CountingLayers d ((d+1)*(m+1)^(r+1)) (12*(r+1)+1)),
      P.maxWidth ≤ countingReluPathBudget d (m+1) (r+1) ∧
      P.maxFanIn ≤ countingReluPathBudget d (m+1) (r+1) ∧
      (∀ x : Cube d, P.run x = e.features x) ∧
      ∀ x : Cube d, g.output (fun i => labelReal (x i)) = e.evaluate x 0 := by
  obtain ⟨e,P,hW,hF,hRun,hE⟩ := counted_relu_readout_expansion (Nat.succ_pos m) g.withConstantWire
  refine ⟨e,P,hW,hF,hRun,fun x => ?_⟩
  rw [← g.output_withConstantWire,output_on_cube,hE]

end
end NeuralGeneralization.Agnostic
