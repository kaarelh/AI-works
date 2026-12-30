module

public import Paulsen.Dec23.SecondVariation
public import Paulsen.Dec23.SamplingDirections
public import Paulsen.Dec23.Expectation

@[expose] public section

/-! The complex second derivative is bounded by the absolute-square expression. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P : Mat 𝕜 n}

theorem re_product_sq_le (x y : 𝕜) :
    re (conj x * y) ^ 2 ≤ ‖x‖ ^ 2 * ‖y‖ ^ 2 := by
  calc
    _ ≤ ‖conj x * y‖ ^ 2 := by rw [norm_sq_eq_def]; nlinarith [sq_nonneg (im (conj x * y))]
    _ = _ := by rw [norm_mul, RCLike.norm_conj, mul_pow]

theorem Plane.secondVariation_le (D : Plane P) (b : Target n d) (hp : ∀ i, 0 < p P i) :
    D.secondVariation b ≤
      2 * ∑ i, weight b P i * (‖D.y i‖ ^ 2 - ‖D.x i‖ ^ 2) +
      2 * ∑ i, (1 - weight b P i) / p P i * ‖D.x i‖ ^ 2 * ‖D.y i‖ ^ 2 := by
  unfold secondVariation
  apply add_le_add_right
  apply mul_le_mul_of_nonneg_left _ (by norm_num)
  apply Finset.sum_le_sum
  intro i _
  rw [mul_assoc]
  exact mul_le_mul_of_nonneg_left (re_product_sq_le _ _)
    (div_nonneg (sub_nonneg.mpr (weight_le_one b P i)) (hp i).le)

/-- The actual second derivative on the sampling support. Zero-mass pairs
can be assigned the same expression without dividing by a sampling weight. -/
def sampleCurvature (b : Target n d) (P : Mat 𝕜 n) (j l : Fin n) : ℝ :=
  2 * ∑ i, weight b P i *
    (‖normalizedColumn (1 - P) l i‖ ^ 2 - ‖normalizedColumn P j i‖ ^ 2) +
  2 * ∑ i, (1 - weight b P i) / p P i *
    re (conj (normalizedColumn P j i) * normalizedColumn (1 - P) l i) ^ 2

def meanCurvature (b : Target n d) (P : Mat 𝕜 n) : ℝ :=
  pairSum b P (sampleCurvature b P) / (excessMass b P * deficitMass b P)

theorem SamplingData.sample_eq (S : SamplingData b P) (j l : Fin n)
    (hy : yMass b P l ≠ 0) :
    sampleCurvature b P j l =
      (sampledPlane S.proj S.dn j l (S.pos j) (S.y_support hy)).secondVariation b := rfl

theorem SamplingData.mean_le (S : SamplingData b P) :
    meanCurvature b P ≤ expectedVariation b P := by
  apply div_le_div_of_nonneg_right _ (mul_pos S.excess_pos S.deficit_pos).le
  apply Finset.sum_le_sum
  intro j _
  apply Finset.sum_le_sum
  intro l _
  by_cases hy : yMass b P l = 0
  · simp [hy]
  · apply mul_le_mul_of_nonneg_left _ (mul_nonneg (S.x_nonneg j) (S.y_nonneg l))
    rw [S.sample_eq j l hy]
    exact Plane.secondVariation_le _ b S.pos

theorem real_mean_eq (b : Target n d) (P : Mat ℝ n) :
    meanCurvature b P = expectedVariation b P := by
  have h : sampleCurvature b P = sampledVariation b P := by
    funext j l
    simp [sampleCurvature,sampledVariation,mul_pow,Real.norm_eq_abs,mul_assoc]
  rw [meanCurvature,h,expectedVariation]

theorem SamplingData.expected_lower (S : SamplingData b P) {a : ℝ}
    (hall : ∀ D : Plane P, a ≤ D.secondVariation b) :
    a ≤ meanCurvature b P := by
  apply (le_div_iff₀ (mul_pos S.excess_pos S.deficit_pos)).mpr
  rw [mul_comm a, ← pairSum_const]
  apply Finset.sum_le_sum
  intro j _
  apply Finset.sum_le_sum
  intro l _
  by_cases hy : yMass b P l = 0
  · simp [hy]
  · apply mul_le_mul_of_nonneg_left _ (mul_nonneg (S.x_nonneg j) (S.y_nonneg l))
    rw [S.sample_eq j l hy]
    exact hall _

end
end Paulsen.Dec23
