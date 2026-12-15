import NeuralGeneralization.RecheckSpectrumProbability
import Mathlib.Analysis.InnerProductSpace.SingularValues

/-!
# The singular-value tail with the paper's cutoff and exponent

The orthonormal family can be chosen to consist of precisely the right
singular vectors whose corresponding singular values exceed the cutoff.
This identifies the squared Frobenius norm of the truncated matrix with
the indicated sum of squares of mathlib's singular values.
-/

noncomputable section
open scoped BigOperators RealInnerProductSpace
open MeasureTheory ProbabilityTheory

namespace NeuralGeneralization

variable {N : ℕ}

/-- An orthonormal right singular basis, ordered by decreasing singular value. -/
def rightSingularBasis (M : Fin N × Fin N → ℝ) : OrthonormalBasis (Fin N) ℝ (EuclideanN N) :=
  (matrixOperator M).toLinearMap.isSymmetric_adjoint_comp_self.eigenvectorBasis
    finrank_euclideanSpace_fin

theorem norm_apply_rightSingularBasis (M : Fin N × Fin N → ℝ) (i : Fin N) :
    ‖matrixOperator M (rightSingularBasis M i)‖ = (matrixOperator M).toLinearMap.singularValues i.val := by
  let L := (matrixOperator M).toLinearMap
  let b := rightSingularBasis M
  have hd : Module.finrank ℝ (EuclideanN N) = N := finrank_euclideanSpace_fin
  have h : L.adjoint (L (b i)) = L.isSymmetric_adjoint_comp_self.eigenvalues hd i • b i :=
    L.isSymmetric_adjoint_comp_self.apply_eigenvectorBasis hd i
  change ‖L (b i)‖ = L.singularValues i.val
  apply (sq_eq_sq₀ (norm_nonneg _) (L.singularValues_nonneg i)).mp
  rw [L.sq_singularValues_fin hd i, ← real_inner_self_eq_norm_sq,
    ← LinearMap.adjoint_inner_right, h, inner_smul_right, real_inner_self_eq_norm_sq,
    b.orthonormal.1 i, one_pow, mul_one]

/-- The retained right singular vectors. -/
def singularDirections (M : Fin N × Fin N → ℝ) (a : ℝ) : Finset (EuclideanN N) := by
  classical
  exact (Finset.univ.filter (fun i : Fin N => a < (matrixOperator M).toLinearMap.singularValues i.val)).image
    (rightSingularBasis M)

lemma singularDirections_orthonormal (M : Fin N × Fin N → ℝ) (a : ℝ) :
    orthonormalFinset (singularDirections M a) := by
  classical
  unfold singularDirections
  constructor
  · intro x hx
    obtain ⟨i, _, rfl⟩ := Finset.mem_image.mp hx
    exact (rightSingularBasis M).orthonormal.1 i
  · intro x hx y hy hxy
    obtain ⟨i, _, rfl⟩ := Finset.mem_image.mp hx
    obtain ⟨j, _, rfl⟩ := Finset.mem_image.mp hy
    exact (rightSingularBasis M).orthonormal.2 (fun hij => hxy (congrArg _ hij))

lemma singularDirections_energy (M : Fin N × Fin N → ℝ) (a : ℝ) :
    capturedEnergy (matrixOperator M) (singularDirections M a) =
      ∑ i : Fin N with a < (matrixOperator M).toLinearMap.singularValues i.val,
        (matrixOperator M).toLinearMap.singularValues i.val ^ 2 := by
  classical
  unfold capturedEnergy singularDirections
  rw [Finset.sum_image (rightSingularBasis M).orthonormal.linearIndependent.injective.injOn]
  simp_rw [norm_apply_rightSingularBasis]

/-- The input operator restricted to the selected right singular directions. -/
def singularTruncation (M : Fin N × Fin N → ℝ) (a : ℝ) : Fin N × Fin N → ℝ :=
  operatorMatrix (energyCapture (matrixOperator M) (singularDirections M a))

/-- In the right singular basis the truncation agrees with the matrix above
the cutoff and vanishes at or below it. -/
theorem singularTruncation_apply (M : Fin N × Fin N → ℝ) (a : ℝ) (i : Fin N) :
    matrixOperator (singularTruncation M a) (rightSingularBasis M i) =
      if a < (matrixOperator M).toLinearMap.singularValues i.val
      then matrixOperator M (rightSingularBasis M i) else 0 := by
  classical
  rw [singularTruncation, matrixOperator_operatorMatrix]
  split
  · next hi =>
      apply energyCapture_mem _ _ (singularDirections_orthonormal M a)
      exact Finset.mem_image.mpr ⟨i, Finset.mem_filter.mpr ⟨Finset.mem_univ _, hi⟩, rfl⟩
  · next hi =>
      rw [energyCapture_apply]
      apply Finset.sum_eq_zero
      intro v hv
      obtain ⟨j, hj, rfl⟩ := Finset.mem_image.mp hv
      have hji : j ≠ i := by
        rintro rfl
        exact hi (Finset.mem_filter.mp hj).2
      rw [(rightSingularBasis M).orthonormal.2 hji, zero_smul]

theorem singularTruncation_squaredSum (M : Fin N × Fin N → ℝ) (a : ℝ) :
    LowRankGrid.squaredSum (singularTruncation M a) =
      ∑ i : Fin N with a < (matrixOperator M).toLinearMap.singularValues i.val,
        (matrixOperator M).toLinearMap.singularValues i.val ^ 2 := by
  rw [singularTruncation, squaredSum_operatorMatrix,
    hsPairing_capture_self _ _ _ (singularDirections_orthonormal M a), singularDirections_energy]

lemma singular_tail_subset_family {a K : ℝ} (hK : 0 < K) :
    {M : Fin N × Fin N → ℝ |
      K < ∑ i : Fin N with a < (matrixOperator M).toLinearMap.singularValues i.val,
        (matrixOperator M).toLinearMap.singularValues i.val ^ 2} ⊆
    {M | ∃ k : ℕ, 1 ≤ k ∧ k ≤ N ∧ M ∈ spectralFamilyEvent N a K k} := by
  classical
  intro M h
  have he : K < capturedEnergy (matrixOperator M) (singularDirections M a) := by
    rw [singularDirections_energy]
    exact h
  have hs := singularDirections_orthonormal M a
  have hpos : 0 < (singularDirections M a).card := by
    by_contra! hz
    have hempty := Finset.card_eq_zero.mp (Nat.eq_zero_of_le_zero hz)
    rw [hempty, capturedEnergy, Finset.sum_empty] at he
    exact (not_lt_of_ge hK.le) he
  refine ⟨_, hpos, ?_, singularDirections M a, rfl, hs, ?_, he⟩
  · simpa [EuclideanN] using orthonormalFinset_card_le _ hs
  · intro v hv
    obtain ⟨i, hi, rfl⟩ := Finset.mem_image.mp hv
    rw [norm_apply_rightSingularBasis]
    exact (Finset.mem_filter.mp hi).2

/-- Exact tail for the sum of the squared singular values strictly above `a`. -/
theorem gaussian_singular_value_tail {σ a K : ℝ}
    (hσ : 0 < σ) (ha : 8 * σ * Real.sqrt (N : ℝ) ≤ a) (hK : 0 < K) :
    (Measure.pi fun _ : Fin N × Fin N => gaussianReal 0 (σ ^ 2).toNNReal).real
      {M | K < ∑ i : Fin N with a < (matrixOperator M).toLinearMap.singularValues i.val,
        (matrixOperator M).toLinearMap.singularValues i.val ^ 2} ≤
        Real.exp (-K / (8 * σ ^ 2)) :=
  (measureReal_mono (singular_tail_subset_family (N := N) (a := a) hK)
    (measure_ne_top _ _)).trans (gaussian_spectral_family_tail hσ ha)

/-- Exact tail in the paper's matrix form with squared Frobenius norm. -/
theorem gaussian_singular_truncation_tail {σ a K : ℝ}
    (hσ : 0 < σ) (ha : 8 * σ * Real.sqrt (N : ℝ) ≤ a) (hK : 0 < K) :
    (Measure.pi fun _ : Fin N × Fin N => gaussianReal 0 (σ ^ 2).toNNReal).real
      {M | K < LowRankGrid.squaredSum (singularTruncation M a)} ≤
        Real.exp (-K / (8 * σ ^ 2)) := by
  simp_rw [singularTruncation_squaredSum]
  exact gaussian_singular_value_tail hσ ha hK

#print axioms gaussian_singular_value_tail
#print axioms gaussian_singular_truncation_tail
end NeuralGeneralization
