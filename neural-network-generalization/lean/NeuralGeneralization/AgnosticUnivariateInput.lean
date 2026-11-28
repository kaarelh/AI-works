import NeuralGeneralization.AgnosticShallowReluPath

/-! The scalar input case of the native shallow ReLU model. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false

def univariateInput (x : ℝ) : RealInput 1 := fun _ => x

theorem continuous_univariateInput : Continuous univariateInput :=
  continuous_pi (fun _ => continuous_id)

theorem shallow_relu_univariate_expansion {N : ℕ} (w : Weights 1 N 0) (x : ℝ) :
    output BatchTwoActivation.relu w (univariateInput x) =
      ∑ j,w (.inr (.inr j))*BatchTwoActivation.relu
        (w (.inl (j,1))*x+w (.inl (j,0))) := by
  simp only [output,BatchTwoContinuous.finalHidden,List.finRange_zero,List.foldl_nil,BatchTwoContinuous.firstHidden]
  apply Finset.sum_congr rfl
  intro j _
  have he : (∑ i : Fin 2,w (.inl (j,i))*augmentedInput (univariateInput x) i) =
      w (.inl (j,1))*x+w (.inl (j,0)) := by
    rw [Fin.sum_univ_two]
    change w (.inl (j,0))*1+w (.inl (j,1))*x = _
    ring
  rw [he]

theorem finite_univariate_ridge_realization {I : Type*} [Fintype I] (a b c : I → ℝ) :
    ∃ w : Weights 1 (Fintype.card I) 0,
      (∀ x, output BatchTwoActivation.relu w (fun _ => x) =
        ∑ i,c i*BatchTwoActivation.relu (a i*x+b i)) ∧
      shallowPathMass w = ∑ i,Real.sqrt ((a i)^2+(b i)^2)*|c i| := by
  let E := Fintype.equivFin I
  let w : Weights 1 (Fintype.card I) 0
    | .inl (j,i) => Fin.cases (b (E.symm j)) (fun _ => a (E.symm j)) i
    | .inr (.inr j) => c (E.symm j)
    | .inr (.inl (j,_,_)) => j.elim0
  refine ⟨w,?_ ,?_⟩
  · intro x
    simp only [output,BatchTwoContinuous.finalHidden,List.finRange_zero,List.foldl_nil,
      BatchTwoContinuous.firstHidden]
    have h (j : Fin (Fintype.card I)) :
        (∑ k : Fin 2,w (.inl (j,k))*augmentedInput (fun _ : Fin 1 => x) k) =
          a (E.symm j)*x+b (E.symm j) := by
      rw [Fin.sum_univ_two]
      change b (E.symm j)*1+a (E.symm j)*x = _
      ring
    simp_rw [h]
    change (∑ j,c (E.symm j)*BatchTwoActivation.relu (a (E.symm j)*x+b (E.symm j))) = _
    rw [← E.sum_comp]
    simp only [Equiv.symm_apply_apply]
  · simp only [shallowPathMass,shallowRowRadius,Nat.cast_one,Real.sqrt_one,one_mul]
    have h (j : Fin (Fintype.card I)) : (∑ k : Fin 2,w (.inl (j,k))^2) =
        (a (E.symm j))^2+(b (E.symm j))^2 := by
      rw [Fin.sum_univ_two]
      change (b (E.symm j))^2+(a (E.symm j))^2 = _
      ring
    simp_rw [h]
    change (∑ j,Real.sqrt ((a (E.symm j))^2+(b (E.symm j))^2)*|c (E.symm j)|) = _
    rw [← E.sum_comp]
    simp only [Equiv.symm_apply_apply]

end
end NeuralGeneralization.Agnostic
