import NeuralGeneralization.AgnosticCountingPrimitives

/-! Reindexing and zero extension for literal counting gates.
Both the evaluated Boolean function and its fan-in are preserved. -/

namespace NeuralGeneralization.Agnostic.CountingGate
open Function Set
open scoped BigOperators Classical

noncomputable section
set_option maxHeartbeats 1700000

def extendInputs {I J : Type*} (e : I ↪ J) (g : CountingGate I) : CountingGate J where
  multiplicity := Function.extend e g.multiplicity (fun _ => 0)
  complemented := Function.extend e g.complemented (fun _ => false)
  threshold := g.threshold

theorem extendInputs_multiplicity_on {I J : Type*} (e : I ↪ J) (g : CountingGate I) (i : I) :
    (g.extendInputs e).multiplicity (e i) = g.multiplicity i :=
  e.injective.extend_apply g.multiplicity (fun _ => 0) i

theorem extendInputs_complemented_on {I J : Type*} (e : I ↪ J) (g : CountingGate I) (i : I) :
    (g.extendInputs e).complemented (e i) = g.complemented i :=
  e.injective.extend_apply g.complemented (fun _ => false) i

theorem extendInputs_multiplicity_off {I J : Type*} (e : I ↪ J) (g : CountingGate I)
    (j : J) (hj : j ∉ range e) : (g.extendInputs e).multiplicity j = 0 := by
  change Function.extend e g.multiplicity (fun _ => 0) j = 0
  exact extend_apply' g.multiplicity (fun _ => 0) j hj

private theorem sum_supported_image {I J : Type*} [Fintype I] [Fintype J] (e : I ↪ J)
    (a : J → ℕ) (ha : ∀ j ∉ range e, a j = 0) :
    (∑ j, a j) = ∑ i, a (e i) := by
  classical
  let S : Finset J := Finset.univ.map e
  have hS : S ⊆ Finset.univ := Finset.subset_univ S
  rw [← Finset.sum_subset hS]
  · exact Finset.sum_map _ e a
  · intro j _ hj
    apply ha j
    rintro ⟨i,rfl⟩
    exact hj (Finset.mem_map.mpr ⟨i,Finset.mem_univ i,rfl⟩)

theorem extendInputs_count {I J : Type*} [Fintype I] [Fintype J] (e : I ↪ J) (g : CountingGate I)
    (x : J → Bool) : (g.extendInputs e).count x = g.count (fun i => x (e i)) := by
  unfold count
  let a (i : J) := if x i ≠ (g.extendInputs e).complemented i then (g.extendInputs e).multiplicity i else 0
  have hA (j : J) (hj : j ∉ range e) : a j = 0 := by simp [a,g.extendInputs_multiplicity_off e j hj]
  rw [show (∑ i : J, a i) = _ from sum_supported_image e a hA]
  apply Finset.sum_congr rfl
  intro i _
  simp only [a,g.extendInputs_complemented_on e i,g.extendInputs_multiplicity_on e i]

theorem extendInputs_eval {I J : Type*} [Fintype I] [Fintype J] (e : I ↪ J) (g : CountingGate I)
    (x : J → Bool) : (g.extendInputs e).eval x = g.eval (fun i => x (e i)) := by
  unfold eval
  rw [extendInputs_count]
  rfl

theorem extendInputs_fanIn {I J : Type*} [Fintype I] [Fintype J] (e : I ↪ J) (g : CountingGate I) :
    (g.extendInputs e).fanIn = g.fanIn := by
  unfold fanIn
  rw [sum_supported_image e _ (g.extendInputs_multiplicity_off e)]
  apply Finset.sum_congr rfl
  exact fun i _ => g.extendInputs_multiplicity_on e i

end
end NeuralGeneralization.Agnostic.CountingGate
