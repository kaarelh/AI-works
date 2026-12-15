import TeacherCompilation

/-! Integer coefficients and arbitrary extra copy stages for the digital
teacher lemma. Depth counts the incoming layer and the linear readout. -/
noncomputable section
namespace ConditionalNonpolynomial.NandTeacher
open NeuralGeneralization.ConcreteModel NeuralGeneralization.BatchTwoCircuitConverse

private theorem integer_gate {I : Type} [DecidableEq I] (g : DigitalGate I)
    (constant j : I) :
    ∃ z : ℤ, 64 * g.coeff constant j = (z : ℝ) ∧ |z| ≤ 192 := by
  cases g <;> simp only [DigitalGate.coeff] <;> split_ifs
  all_goals
    first
    | (refine ⟨0, ?_, ?_⟩ <;> norm_num <;> done)
    | (refine ⟨64, ?_, ?_⟩ <;> norm_num <;> done)
    | (refine ⟨-64, ?_, ?_⟩ <;> norm_num <;> done)
    | (refine ⟨-128, ?_, ?_⟩ <;> norm_num)

theorem digital_teacher_integer {d C r : ℕ} (B : LayeredBooleanCircuit d C r)
    (i : WeightIndex d C r) :
    ∃ z : ℤ, B.teacher 64 2 i = (z : ℝ) ∧ |z| ≤ 192 := by
  rcases i with ⟨i,j⟩ | (⟨s,i,j⟩ | i)
  · exact integer_gate (B.first i) 0 j
  · exact integer_gate (B.internal s i) B.constant j
  · simp only [LayeredBooleanCircuit.teacher]
    split_ifs
    · exact ⟨2, by norm_num, by norm_num⟩
    · exact ⟨0, by norm_num, by norm_num⟩

/-- The same width works at every depth d + number of gates + 3 + extra. -/
theorem padded_integer_teacher {d s : ℕ} (g : Gates d s)
    (wire : Fin (d+2+s)) (extra : ℕ) :
    ∃ w : Weights d (d + s + 256) (s + d + 1 + extra),
      w ∈ marginEvent Real.tanh (1/2) (fun x => g.eval x wire) ∧
      ∀ i, ∃ z : ℤ, w i = (z : ℝ) ∧ |z| ≤ 192 := by
  let C := d+s+256
  let hC : d+2+s ≤ C := by dsimp [C]; omega
  let ps := paddedStages (C := C) g hC ++ List.replicate extra (copyStage C)
  let out : Fin C := ⟨wire, by
    have := wire.isLt
    dsimp [C]
    omega⟩
  let b1 : Fin C := ⟨d+1, by omega⟩
  have hp (s : Fin ps.length) : ps.get s b1 = .copy b1 := by
    have hs : ps.get s ∈ ps := List.get_mem _ _
    rcases List.mem_append.mp hs with h | h
    · exact paddedStages_constant g hC _ h
    · rw [List.eq_of_mem_replicate h]
      rfl
  let B : LayeredBooleanCircuit d C ps.length :=
    LayeredBooleanCircuit.ofConstantWire b1 (firstGate (d := d)) (fun s => ps.get s)
      out (firstGate_constant (by omega)) hp
  have hcomp : B.computes = (fun x => g.eval x wire) := by
    funext x
    let b : Fin C → Bool := fun i => (firstGate i).eval (Fin.cases true x)
    change (List.finRange ps.length).foldl
      (fun state s => runStage state (ps.get s)) b out = g.eval x wire
    rw [← List.foldl_map, ← List.ofFn_eq_map, List.ofFn_get]
    dsimp [ps]
    rw [List.foldl_append, fold_copies, paddedStages, List.foldl_append, fold_copies]
    exact stages_eval g hC x b (fun k _ => firstGate_eval x k) out wire.isLt
  have hmargin := LayeredTeacher.teacher_margin B
  rw [hcomp] at hmargin
  have hres : ∃ w : Weights d C ps.length, w ∈ marginEvent Real.tanh (1/2) (fun x => g.eval x wire) ∧
      ∀ i, ∃ z : ℤ, w i = (z : ℝ) ∧ |z| ≤ 192 :=
    ⟨B.teacher 64 2, hmargin, digital_teacher_integer B⟩
  have hlen : ps.length = s+d+1+extra := by
    dsimp [ps]
    rw [List.length_append, List.length_replicate, paddedStages_length]
  rw [hlen] at hres
  exact hres

#print axioms padded_integer_teacher
end ConditionalNonpolynomial.NandTeacher
