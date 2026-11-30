import NeuralGeneralization.AgnosticAffineReluTeacher

/-! The constant-neuron implementation of internal and readout biases
for a fixed activation. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 3200000
set_option backward.isDefEq.respectTransparency false

def affineActivationStep {d m r : ℕ} (φ : ℝ → ℝ) (g : AffineReluTeacher d m r)
    (h : Fin m → ℝ) (s : Fin r) : Fin m → ℝ :=
  fun i => φ (g.internalBias s i+∑ j, g.weights (.inr (.inl (s,i,j)))*h j)

def affineActivationOutput {d m r : ℕ} (φ : ℝ → ℝ) (g : AffineReluTeacher d m r)
    (x : RealInput d) : ℝ :=
  let h := (List.finRange r).foldl (affineActivationStep φ g) (BatchTwoContinuous.firstHidden φ g.weights x)
  g.readoutBias+∑ i, g.weights (.inr (.inr i))*h i

def affineActivationPadded {d m r : ℕ} (g : AffineReluTeacher d m r) (a c : ℝ) :
    Weights d (m+1) r
  | .inl (i,j) => Fin.cases (Fin.cases a (fun _ => 0) j)
      (fun k => g.weights (.inl (k,j))) i
  | .inr (.inl (s,i,j)) => Fin.cases (Fin.cases (a/c) (fun _ => 0) j)
      (fun k => Fin.cases (g.internalBias s k/c) (fun l => g.weights (.inr (.inl (s,k,l)))) j) i
  | .inr (.inr i) => Fin.cases (g.readoutBias/c) (fun k => g.weights (.inr (.inr k))) i

private theorem affine_activation_padded_first {d m r : ℕ} (φ : ℝ → ℝ) (g : AffineReluTeacher d m r)
    (a : ℝ) (x : RealInput d) :
    BatchTwoContinuous.firstHidden φ (affineActivationPadded g a (φ a)) x =
      Fin.cases (φ a) (BatchTwoContinuous.firstHidden φ g.weights x) := by
  funext i
  refine Fin.cases ?_ (fun j => ?_) i
  · rw [BatchTwoContinuous.firstHidden,Fin.sum_univ_succ]
    simp only [affineActivationPadded,Fin.cases_zero,Fin.cases_succ,augmentedInput,mul_one,zero_mul,
      Finset.sum_const_zero,add_zero]
  · simp only [BatchTwoContinuous.firstHidden,affineActivationPadded,Fin.cases_succ]

private theorem affine_activation_padded_step {d m r : ℕ} (φ : ℝ → ℝ) (g : AffineReluTeacher d m r)
    {a : ℝ} (ha : φ a ≠ 0) (h : Fin m → ℝ) (s : Fin r) :
    hiddenStep φ (affineActivationPadded g a (φ a)) (Fin.cases (φ a) h) s =
      Fin.cases (φ a) (affineActivationStep φ g h s) := by
  funext i
  refine Fin.cases ?_ (fun j => ?_) i
  · rw [hiddenStep,Fin.sum_univ_succ]
    simp only [affineActivationPadded,Fin.cases_zero,Fin.cases_succ,zero_mul,Finset.sum_const_zero,
      add_zero,div_mul_cancel₀ _ ha]
  · rw [hiddenStep,Fin.sum_univ_succ]
    simp only [affineActivationPadded,Fin.cases_zero,Fin.cases_succ,affineActivationStep,div_mul_cancel₀ _ ha]

theorem affine_activation_padded_output {d m r : ℕ} (φ : ℝ → ℝ) (g : AffineReluTeacher d m r)
    {a : ℝ} (ha : φ a ≠ 0) (x : RealInput d) :
    output φ (affineActivationPadded g a (φ a)) x = affineActivationOutput φ g x := by
  have hFold (h : Fin m → ℝ) (ss : List (Fin r)) :
      ss.foldl (hiddenStep φ (affineActivationPadded g a (φ a))) (Fin.cases (φ a) h) =
        Fin.cases (φ a) (ss.foldl (affineActivationStep φ g) h) := by
    induction ss generalizing h with
    | nil => rfl
    | cons s ss ih =>
      simp only [List.foldl_cons,affine_activation_padded_step φ g ha]
      exact ih _
  unfold output BatchTwoContinuous.finalHidden affineActivationOutput
  rw [affine_activation_padded_first φ g,hFold,Fin.sum_univ_succ]
  simp only [affineActivationPadded,Fin.cases_zero,Fin.cases_succ,div_mul_cancel₀ _ ha]

/-- Every internally biased teacher embeds in the ordinary architecture
at one additional neuron per layer, with a fixed coefficient factor. -/
theorem affine_activation_compiler (φ : ℝ → ℝ) (hφ : ∃ a : ℝ, φ a ≠ 0) :
    ∃ C ≥ (1:ℝ), ∀ {d m r : ℕ} (g : AffineReluTeacher d m r) {B : ℝ},
      1 ≤ B → boundedWeights B g.weights → (∀ s i, |g.internalBias s i| ≤ B) →
      |g.readoutBias| ≤ B →
      ∃ w : Weights d (m+1) r, boundedWeights (C*B) w ∧
        ∀ x, output φ w x = affineActivationOutput φ g x := by
  obtain ⟨a,ha⟩ := hφ
  let c := φ a
  let C := 1+|a|+|a/c|+|c|⁻¹
  have hinv : 0 ≤ |c|⁻¹ := inv_nonneg.mpr (abs_nonneg c)
  have hC : 1 ≤ C := by unfold C; linarith only [abs_nonneg a,abs_nonneg (a/c),hinv]
  have hFirst : |a| ≤ C := by unfold C; linarith only [abs_nonneg (a/c),hinv]
  have hStep : |a/c| ≤ C := by unfold C; linarith only [abs_nonneg a,hinv]
  have hInv : |c|⁻¹ ≤ C := by unfold C; linarith only [abs_nonneg a,abs_nonneg (a/c)]
  refine ⟨C,hC,?_⟩
  intro d m r g B hB hw hBias hRead
  let w := affineActivationPadded g a c
  refine ⟨w,?_,affine_activation_padded_output φ g ha⟩
  have hB₀ : 0 ≤ B := zero_le_one.trans hB
  have hz : |(0:ℝ)| ≤ C*B := by rw [abs_zero]; positivity [zero_le_one.trans hC]
  have hb : B ≤ C*B := le_mul_of_one_le_left hB₀ hC
  have hC' : C ≤ C*B := le_mul_of_one_le_right (zero_le_one.trans hC) hB
  have hDiv {q : ℝ} (hq : |q| ≤ B) : |q/c| ≤ C*B := by
    rw [abs_div,div_eq_mul_inv,mul_comm]
    exact mul_le_mul hInv hq (abs_nonneg _) (zero_le_one.trans hC)
  intro p
  rcases p with ⟨i,j⟩ | ⟨s,i,j⟩ | i
  · refine Fin.cases ?_ (fun k => ?_) i
    · refine Fin.cases ?_ (fun _ => hz) j
      exact hFirst.trans hC'
    · exact (hw (.inl (k,j))).trans hb
  · refine Fin.cases ?_ (fun k => ?_) i
    · refine Fin.cases ?_ (fun _ => hz) j
      exact hStep.trans hC'
    · refine Fin.cases ?_ (fun l => ?_) j
      · exact hDiv (hBias s k)
      · exact (hw (.inr (.inl (s,k,l)))).trans hb
  · refine Fin.cases ?_ (fun k => ?_) i
    · exact hDiv hRead
    · exact (hw (.inr (.inr k))).trans hb

end
end NeuralGeneralization.Agnostic
