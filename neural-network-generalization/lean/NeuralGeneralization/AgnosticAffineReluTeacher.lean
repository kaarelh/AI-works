import NeuralGeneralization.AgnosticBooleanPathExpansion
import NeuralGeneralization.BatchTwoContinuousModel

/-! The arbitrary-coefficient teacher, including internal biases and a
readout bias, embeds exactly by adding one constant ReLU neuron. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous BatchTwoActivation
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2100000
set_option backward.isDefEq.respectTransparency false

structure AffineReluTeacher (d m r : ℕ) where
  weights : Weights d m r
  internalBias : Fin r → Fin m → ℝ
  readoutBias : ℝ

namespace AffineReluTeacher

variable {d m r : ℕ}

def step (g : AffineReluTeacher d m r) (h : Fin m → ℝ) (s : Fin r) : Fin m → ℝ :=
  fun i => relu (g.internalBias s i+∑ j, g.weights (.inr (.inl (s,i,j)))*h j)

def output (g : AffineReluTeacher d m r) (x : RealInput d) : ℝ :=
  let h := (List.finRange r).foldl g.step (BatchTwoContinuous.firstHidden relu g.weights x)
  g.readoutBias+∑ j, g.weights (.inr (.inr j))*h j

def withConstantWire (g : AffineReluTeacher d m r) : Weights d (m+1) r
  | .inl (i,j) => Fin.cases (Fin.cases 1 (fun _ => 0) j)
      (fun k => g.weights (.inl (k,j))) i
  | .inr (.inl (s,i,j)) => Fin.cases (Fin.cases 1 (fun _ => 0) j)
      (fun k => Fin.cases (g.internalBias s k) (fun l => g.weights (.inr (.inl (s,k,l)))) j) i
  | .inr (.inr i) => Fin.cases g.readoutBias (fun k => g.weights (.inr (.inr k))) i

theorem firstHidden_withConstantWire (g : AffineReluTeacher d m r) (x : RealInput d) :
    BatchTwoContinuous.firstHidden relu g.withConstantWire x =
      Fin.cases 1 (BatchTwoContinuous.firstHidden relu g.weights x) := by
  funext i
  refine Fin.cases ?_ (fun j => ?_) i
  · rw [BatchTwoContinuous.firstHidden,Fin.sum_univ_succ]
    simp only [withConstantWire,Fin.cases_zero,Fin.cases_succ,augmentedInput,mul_one,zero_mul,
      Finset.sum_const_zero,add_zero]
    norm_num [relu]
  · simp only [BatchTwoContinuous.firstHidden,withConstantWire,Fin.cases_succ]

theorem hiddenStep_withConstantWire (g : AffineReluTeacher d m r) (h : Fin m → ℝ) (s : Fin r) :
    hiddenStep relu g.withConstantWire (Fin.cases 1 h) s = Fin.cases 1 (g.step h s) := by
  funext i
  refine Fin.cases ?_ (fun j => ?_) i
  · rw [hiddenStep,Fin.sum_univ_succ]
    simp only [withConstantWire,Fin.cases_zero,Fin.cases_succ,mul_one,zero_mul,Finset.sum_const_zero,add_zero]
    norm_num [relu]
  · rw [hiddenStep,Fin.sum_univ_succ]
    simp only [withConstantWire,Fin.cases_zero,Fin.cases_succ,mul_one,step]

theorem hiddenFold_withConstantWire (g : AffineReluTeacher d m r) (h : Fin m → ℝ) (ss : List (Fin r)) :
    ss.foldl (hiddenStep relu g.withConstantWire) (Fin.cases 1 h) =
      Fin.cases 1 (ss.foldl g.step h) := by
  induction ss generalizing h with
  | nil => rfl
  | cons s ss ih =>
    simp only [List.foldl_cons,hiddenStep_withConstantWire]
    exact ih _

theorem output_withConstantWire (g : AffineReluTeacher d m r) (x : RealInput d) :
    BatchTwoContinuous.output relu g.withConstantWire x = g.output x := by
  unfold BatchTwoContinuous.output BatchTwoContinuous.finalHidden output
  rw [g.firstHidden_withConstantWire,g.hiddenFold_withConstantWire,Fin.sum_univ_succ]
  simp only [withConstantWire,Fin.cases_zero,Fin.cases_succ,mul_one]

theorem boolean_path_expansion (g : AffineReluTeacher d m r) :
    ∃ e : BooleanFeatureExpansion d 1 ((d+1)*(m+1)^(r+1)),
      ∀ x : Cube d, g.output (fun i => labelReal (x i)) = e.evaluate x 0 := by
  obtain ⟨e,he⟩ := exists_boolean_readout_expansion g.withConstantWire
  refine ⟨e,fun x => ?_⟩
  rw [← g.output_withConstantWire,output_on_cube]
  exact he x

end AffineReluTeacher

end
end NeuralGeneralization.Agnostic
