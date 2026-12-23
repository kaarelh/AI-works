module

public import Paulsen.Dec23.Stationarity
public import Paulsen.Dec23.Comparison

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P P₀ : Mat 𝕜 n} {a : ℝ}

/-- The actual second variation of the tangent objective on the sampling support. -/
def psiSecond (b : Target n d) (P P₀ : Mat 𝕜 n) (a : ℝ) (j k : Fin n) :=
  sampleCurvature b P j k + a * (2 *
    (form P₀ (normalizedColumn P j) (normalizedColumn P j) -
     form P₀ (normalizedColumn (1-P) k) (normalizedColumn (1-P) k)))

def psiMean (b : Target n d) (P P₀ : Mat 𝕜 n) (a : ℝ) :=
  pairSum b P (psiSecond b P P₀ a) / (excessMass b P * deficitMass b P)

namespace SamplingData
variable (S : SamplingData b P)
include S

theorem psi_second_eq (h₀ : IsRankProjection d P₀) (j k : Fin n) (hy : yMass b P k ≠ 0) :
    let D := sampledPlane S.proj S.dn j k (S.pos j) (S.y_support hy)
    psiSecond b P P₀ a j k = deriv (deriv (fun t => tangent b a P₀ (D.path t))) 0 :=
  by
    let D := sampledPlane S.proj S.dn j k (S.pos j) (S.y_support hy)
    exact (D.tangent_second S.proj h₀ S.pos a).deriv.symm

theorem psi_nonneg (h₀ : IsRankProjection d P₀)
    (hm : ∀ R, IsRankProjection d R → tangent b a P₀ P ≤ tangent b a P₀ R) :
    0 ≤ psiMean b P P₀ a := by
  apply div_nonneg _ (mul_pos S.excess_pos S.deficit_pos).le
  apply Finset.sum_nonneg
  intro j _
  apply Finset.sum_nonneg
  intro k _
  by_cases hy : yMass b P k = 0
  · simp [hy]
  refine mul_nonneg (mul_nonneg (S.x_nonneg j) (S.y_nonneg k)) ?_
  rw [S.psi_second_eq h₀ j k hy]
  let D := sampledPlane S.proj S.dn j k (S.pos j) (S.y_support hy)
  exact localMin_second_derivative_nonneg (D.tangent_local_min S.proj hm)
    ((D.hasDerivAt_error_zero b S.pos).add ((D.hasDerivAt_cost_zero S.proj h₀).const_mul a)).continuousAt

theorem psi_upper (h₀ : IsRankProjection d P₀) (ha : 0 < a) :
    psiMean b P P₀ a ≤ expectedVariation b P + 2*a := by
  apply le_trans _ (add_le_add_left S.mean_le (2*a))
  rw [psiMean,meanCurvature]
  have h : 0 < excessMass b P * deficitMass b P := mul_pos S.excess_pos S.deficit_pos
  conv_rhs => rhs; rw [← mul_div_cancel_left₀ (2*a) h.ne', ← pairSum_const]
  rw [← add_div,← pairSum_add]
  apply div_le_div_of_nonneg_right _ h.le
  apply Finset.sum_le_sum
  intro j _
  apply Finset.sum_le_sum
  intro k _
  by_cases hy : yMass b P k = 0
  · simp [hy]
  apply mul_le_mul_of_nonneg_left _ (mul_nonneg (S.x_nonneg j) (S.y_nonneg k))
  let D := sampledPlane S.proj S.dn j k (S.pos j) (S.y_support hy)
  change sampleCurvature b P j k + a*D.costAcceleration P₀ ≤ sampleCurvature b P j k + 2*a
  linarith only [mul_le_mul_of_nonneg_left (D.costAcceleration_le h₀) ha.le]
end SamplingData

end
end Paulsen.Dec23
