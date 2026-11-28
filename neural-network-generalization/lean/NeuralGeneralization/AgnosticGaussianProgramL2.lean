import NeuralGeneralization.AgnosticGaussianProgramState

/-! Quadratic population errors compose with explicit constants, including
when the sampled linear factor vector has no pointwise norm restriction. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3200000

variable {I X : Type*} [Fintype I] [MeasurableSpace X]

theorem gaussian_program_sq_sub_comm (a b : ℝ) : (a-b)^2 = (b-a)^2 := by ring

theorem gaussian_program_bounded_memLp (ξ : Measure X) [IsProbabilityMeasure ξ]
    (f : X → ℝ) (hf : Measurable f) {B : ℝ} (hB : ∀ x, |f x| ≤ B) :
    MemLp f 2 ξ :=
  (memLp_const B).mono' hf.aestronglyMeasurable
    (ae_of_all _ fun x => by rw [Real.norm_eq_abs]; exact hB x)

theorem gaussian_program_factor_memLp {J : Type*}
    (ξ : Measure X) [IsProbabilityMeasure ξ]
    (b : J → EuclideanSpace ℝ I) (f : X → I → ℝ)
    (hf : ∀ i, MemLp (fun x => f x i) 2 ξ) (j : J) :
    MemLp (fun x => gaussianProgramFactor b (f x) j) 2 ξ := by
  simp only [gaussianProgramFactor,div_eq_mul_inv]
  exact (memLp_finsetSum _ (fun i _ => (hf i).const_mul _)).mul_const _

theorem gaussian_program_vector_squared_difference_comm (ξ : Measure X) (f g : X → I → ℝ) :
    (∫ x, squareEnergy (fun i => f x i-g x i) ∂ξ) =
      ∫ x, squareEnergy (fun i => g x i-f x i) ∂ξ := by
  congr 1
  funext x
  unfold squareEnergy
  exact Finset.sum_congr rfl (fun i _ => gaussian_program_sq_sub_comm _ _)

theorem gaussian_program_squared_difference (ξ : Measure X)
    (f g h : X → I → ℝ)
    (h₁ : ∀ i, MemLp (fun x => f x i-g x i) 2 ξ)
    (h₂ : ∀ i, MemLp (fun x => g x i-h x i) 2 ξ) :
    (∫ x, squareEnergy (fun i => f x i-h x i) ∂ξ) ≤
      2*(∫ x, squareEnergy (fun i => f x i-g x i) ∂ξ)+
      2*(∫ x, squareEnergy (fun i => g x i-h x i) ∂ξ) := by
  let A (x : X) := squareEnergy (fun i => f x i-g x i)
  let B (x : X) := squareEnergy (fun i => g x i-h x i)
  have hA : Integrable A ξ := integrable_finsetSum _ (fun i _ => (h₁ i).integrable_sq)
  have hB : Integrable B ξ := integrable_finsetSum _ (fun i _ => (h₂ i).integrable_sq)
  have hPt (x : X) : squareEnergy (fun i => f x i-h x i) ≤ 2*A x+2*B x := by
    unfold A B squareEnergy
    simp only [Finset.mul_sum,← Finset.sum_add_distrib]
    apply Finset.sum_le_sum
    intro i _
    nlinarith only [sq_nonneg (f x i-2*g x i+h x i)]
  have hi := integral_mono_of_nonneg (ae_of_all _ (fun _ => squareEnergy_nonneg _))
    ((hA.const_mul 2).add (hB.const_mul 2)) (ae_of_all _ hPt)
  have he := integral_add (hA.const_mul 2) (hB.const_mul 2)
  change (∫ x, 2*A x+2*B x ∂ξ) = (∫ x, 2*A x ∂ξ)+(∫ x, 2*B x ∂ξ) at he
  change _ ≤ ∫ x, 2*A x+2*B x ∂ξ at hi
  rwa [he,integral_const_mul,integral_const_mul] at hi

omit [Fintype I] in
theorem gaussian_program_scalar_squared_difference (ξ : Measure X)
    (f g h : X → ℝ) (h₁ : MemLp (fun x => f x-g x) 2 ξ) (h₂ : MemLp (fun x => g x-h x) 2 ξ) :
    (∫ x, (f x-h x)^2 ∂ξ) ≤
      2*(∫ x, (f x-g x)^2 ∂ξ)+2*(∫ x, (g x-h x)^2 ∂ξ) := by
  have h := gaussian_program_squared_difference ξ (fun x (_ : Unit) => f x)
    (fun x _ => g x) (fun x _ => h x) (fun _ => h₁) (fun _ => h₂)
  simpa [squareEnergy] using h

end
end NeuralGeneralization.Agnostic
