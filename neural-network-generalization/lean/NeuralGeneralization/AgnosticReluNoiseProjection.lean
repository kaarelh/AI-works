import NeuralGeneralization.AgnosticReluLowerEvent

/-! Count and label identities shared by the individual and mixture
regression lower bounds. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel

noncomputable section
set_option maxHeartbeats 2300000

def reluNoiseProjection {D : ℕ} : ReluMixtureAtom D → Cube D
  | .inl z => z
  | .inr _ => fun _ => false

theorem relu_noisy_atom_iff {D : ℕ} (a : ReluMixtureAtom D) :
    a ∈ reluNoisyCells D ↔ ∃ z : Cube D, a = Sum.inl z := by
  cases a <;> simp [reluNoisyCells]

theorem relu_noisy_complement_iff {D : ℕ} (a : ReluMixtureAtom D) :
    a ∈ reluSignalCells D ↔ a ∉ reluNoisyCells D := by
  cases a <;> simp [reluNoisyCells,reluSignalCells]

theorem relu_noise_projection_geometry {D n : ℕ} (s : Fin n → ReluMixtureAtom D × Bool) (δ : ℝ) :
    let S := fun i => reluMixtureDatum δ (s i)
    let x := fun i => (s i).1
    let U : Finset (Fin n) := Finset.univ.filter (fun i => x i ∈ reluNoisyCells D)
    let z := reluNoiseProjection ∘ x
    (∀ i ∈ U, (S i).1 = reluNoisyAtom (z i) ∧ ((S i).2)^2 = 1) ∧
    (∀ i ∉ U, ∃ a, (S i).1 = reluSignalAtom a) ∧
    (U.filter (fun i => (sampleCell U z (z i)).card = 1)).card =
      singletonOccupancy (reluNoisyCells D) x ∧
    (Finset.univ \ U).card = subsetCount (reluSignalCells D) x := by
  intro S x U z
  have hNZ {i : Fin n} (hi : i ∈ U) : x i = Sum.inl (z i) := by
    obtain ⟨a,ha⟩ := (relu_noisy_atom_iff (x i)).mp (Finset.mem_filter.mp hi).2
    change x i = Sum.inl (reluNoiseProjection (x i))
    rw [ha]
    rfl
  refine ⟨?_,?_,?_,?_⟩
  · intro i hi
    change reluMixtureInput δ (x i) = _ ∧ (reluMixtureLabel (x i,(s i).2))^2 = 1
    rw [hNZ hi]
    cases (s i).2 <;> norm_num [reluMixtureInput,reluMixtureLabel,labelReal]
  · intro i hi
    have hnot : x i ∉ reluNoisyCells D := fun h => hi (Finset.mem_filter.mpr ⟨Finset.mem_univ _,h⟩)
    rcases he : x i with z' | a
    · exact False.elim (hnot ((relu_noisy_atom_iff _).mpr ⟨z',he⟩))
    · exact ⟨reluMixtureSignalValue δ a,by change reluMixtureInput δ (x i) = _; rw [he]; rfl⟩
  · have hCells (i : Fin n) (hi : i ∈ U) : sampleCell U z (z i) = sampleCell U x (x i) := by
      ext j
      simp only [sampleCell,Finset.mem_filter]
      refine and_congr_right fun hj => ?_
      rw [hNZ hi,hNZ hj,Sum.inl.injEq]
    have hEq : U.filter (fun i => (sampleCell U z (z i)).card = 1) =
        U.filter (fun i => (sampleCell U x (x i)).card = 1) := by
      ext i
      simp only [Finset.mem_filter]
      exact and_congr_right (fun hi => by rw [hCells i hi])
    rw [hEq,← singletonOccupancy_agrees_indices]
  · change (Finset.univ \ U).card = (Finset.univ.filter (fun i => x i ∈ reluSignalCells D)).card
    congr 1
    ext i
    simp only [Finset.mem_sdiff,Finset.mem_univ,true_and,Finset.mem_filter,U,relu_noisy_complement_iff]

end
end NeuralGeneralization.Agnostic
