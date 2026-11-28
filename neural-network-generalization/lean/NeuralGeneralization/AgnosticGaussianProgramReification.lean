import NeuralGeneralization.AgnosticGaussianProgramState
import NeuralGeneralization.AgnosticGaussianSampledProgram

/-! Translate the independently sampled scalar features into the common
program parameter space by contracting each previous factor vector. -/

namespace NeuralGeneralization.Agnostic
open RobustCompressionSampling
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5500000

variable {R : Type*} [Fintype R] {N P F V : ℕ}

def gaussianProgramLayerFromSamples (a : Fin N → R → ℝ) (W : Fin P → R → ℝ)
    (s : Fin F → Fin N) (d t u : Fin V → Fin N) (c : Fin V → ℝ) (τ : ℝ) :
    GaussianLayerParameter P F V → ℝ
  | .inl (.inl i,j) => rowLinear (a (s i)) (W j)
  | .inl (.inr (i,k),j) => rowLinear (a (![d i,t i,u i] k)) (W j)
  | .inr (.inl i) => c i
  | .inr (.inr ()) => τ^2

theorem gaussian_program_layer_from_samples_eval
    (a : Fin N → R → ℝ) (W : Fin P → R → ℝ) (s : Fin F → Fin N)
    (d t u : Fin V → Fin N) (c : Fin V → ℝ) (τ v : ℝ) (h : Fin P → ℝ) :
    let p := gaussianProgramLayerFromSamples a W s d t u c τ
    let U (j : R) := ∑ k, W k j*h k
    let ψ := gaussianProgramSmoothedBank Real.tanh a U τ v
    let χ := gaussianProgramSmoothedBank (fun x => (Real.tanh x)^2) a U τ v
    (∀ i, gaussianProgramLayerFactor p h v i = ψ (s i)) ∧
    gaussianProgramLayerVariance p h v =
      gaussianProgramClip 0 1 (empiricalMean χ d-(∑ k, c k*ψ (t k)*ψ (u k))/(V:ℝ)) := by
  intro p U ψ χ
  have hVar : gaussianProgramLayerVarianceArg p v = (τ^2*v).toNNReal := rfl
  have hLin (i : Fin N) : rowLinear (fun j => rowLinear (a i) (W j)) h = rowLinear (a i) U := by
    exact (gaussian_program_contracted_linear_form (a i) W h).symm
  have hF (i : Fin F) : rowLinear (fun j => p (.inl (.inl i,j))) h = rowLinear (a (s i)) U :=
    hLin (s i)
  have hQ (i : Fin V) (k : Fin 3) :
      rowLinear (fun j => p (.inl (.inr (i,k),j))) h = rowLinear (a (![d i,t i,u i] k)) U :=
    hLin (![d i,t i,u i] k)
  have hC (i : Fin V) : p (.inr (.inl i)) = c i := rfl
  constructor
  · intro i
    unfold gaussianProgramLayerFactor
    rw [hF,hVar]
    rfl
  · unfold gaussianProgramLayerVariance
    simp only [hVar,hQ,hC,Matrix.cons_val_zero,Matrix.cons_val_one,Matrix.cons_val_two]
    rfl

theorem gaussian_program_dot_abs_bound (a b : R → ℝ) {A B : ℝ}
    (hA : 0 ≤ A) (hB : 0 ≤ B) (ha : squareEnergy a ≤ A^2) (hb : squareEnergy b ≤ B^2) :
    |rowLinear a b| ≤ A*B := by
  apply (sq_le_sq₀ (abs_nonneg _) (mul_nonneg hA hB)).mp
  rw [sq_abs,mul_pow,rowLinear]
  exact (Finset.sum_mul_sq_le_sq_mul_sq Finset.univ a b).trans
    (mul_le_mul ha hb (squareEnergy_nonneg _) (sq_nonneg _))

theorem gaussian_program_layer_from_samples_bound
    (a : Fin N → R → ℝ) (W : Fin P → R → ℝ) (s : Fin F → Fin N)
    (d t u : Fin V → Fin N) (c : Fin V → ℝ) (τ : ℝ)
    {A B D : ℝ} (hA : 0 ≤ A) (hB : 0 ≤ B)
    (hs : ∀ i, squareEnergy (a (s i)) ≤ A^2)
    (hv : ∀ i (k : Fin 3), squareEnergy (a (![d i,t i,u i] k)) ≤ A^2)
    (hW : ∀ j, squareEnergy (W j) ≤ B^2)
    (hD : A*B ≤ D) (hc : ∀ i, |c i| ≤ D) (hτ : τ^2 ≤ D) :
    ∀ j, |gaussianProgramLayerFromSamples a W s d t u c τ j| ≤ D := by
  intro j
  rcases j with ⟨i,j⟩ | (i | z)
  · cases i with
    | inl i => exact (gaussian_program_dot_abs_bound _ _ hA hB (hs i) (hW j)).trans hD
    | inr i => exact (gaussian_program_dot_abs_bound _ _ hA hB (hv i.1 i.2) (hW j)).trans hD
  · exact hc i
  · cases z
    change |τ^2| ≤ D
    rwa [abs_of_nonneg (sq_nonneg τ)]

theorem gaussian_program_sample_cost_point_bound {M : ℕ}
    (s : Fin M → Fin N) (cost : Fin N → ℝ) {C : ℝ} (hM : 0 < M)
    (hCost : ∀ i, 0 ≤ cost i) (hAvg : empiricalMean cost s ≤ C) (i : Fin M) :
    cost (s i) ≤ (M:ℝ)*C := by
  have h := (div_le_iff₀ (Nat.cast_pos.mpr hM)).mp hAvg
  exact (Finset.single_le_sum (fun k _ => hCost (s k)) (Finset.mem_univ i)).trans
    (h.trans_eq (mul_comm _ _))

end
end NeuralGeneralization.Agnostic
