module

public import Paulsen.Dec23.SamplingMoments

@[expose] public section

/-! The product distribution in Claim 3.5 and the absolute-square upper bound. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
variable {b : Target n d} {P : Mat 𝕜 n}

/-- Values at zero-probability pairs do not affect the sum. On the support
this bounds the second variation along the normalized-column rotation. -/
def sampledVariation (b : Target n d) (P : Mat 𝕜 n) (j l : Fin n) : ℝ :=
  2 * ∑ i, weight b P i *
    (‖normalizedColumn (1 - P) l i‖ ^ 2 - ‖normalizedColumn P j i‖ ^ 2) +
  2 * ∑ i, (1 - weight b P i) / (p P i) *
    ‖normalizedColumn P j i‖ ^ 2 * ‖normalizedColumn (1 - P) l i‖ ^ 2

def pairSum (b : Target n d) (P : Mat 𝕜 n) (f : Fin n → Fin n → ℝ) : ℝ :=
  ∑ j, ∑ l, xMass b P j * yMass b P l * f j l

def expectedVariation (b : Target n d) (P : Mat 𝕜 n) : ℝ :=
  pairSum b P (sampledVariation b P) / (excessMass b P * deficitMass b P)

theorem pairSum_add (b : Target n d) (P : Mat 𝕜 n) (f g : Fin n → Fin n → ℝ) :
    pairSum b P (fun j l => f j l + g j l) = pairSum b P f + pairSum b P g := by
  simp only [pairSum, mul_add, Finset.sum_add_distrib]

theorem pairSum_mul (b : Target n d) (P : Mat 𝕜 n) (a : ℝ) (f : Fin n → Fin n → ℝ) :
    pairSum b P (fun j l => a * f j l) = a * pairSum b P f := by
  simp only [pairSum, Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro j _
  apply Finset.sum_congr rfl
  intro l _
  ring

theorem pairSum_finset (b : Target n d) (P : Mat 𝕜 n) (f : Fin n → Fin n → Fin n → ℝ) :
    pairSum b P (fun j l => ∑ i, f i j l) = ∑ i, pairSum b P (f i) := by
  simp only [pairSum, Finset.mul_sum]
  conv_rhs => rw [Finset.sum_comm]
  apply Finset.sum_congr rfl
  intro j _
  exact Finset.sum_comm

/-- Independence as factorization of an unnormalized expectation. -/
theorem pairSum_separable (b : Target n d) (P : Mat 𝕜 n) (u v : Fin n → ℝ) :
    pairSum b P (fun j l => u j * v l) =
      (∑ j, xMass b P j * u j) * ∑ l, yMass b P l * v l := by
  rw [Finset.sum_mul]
  simp only [pairSum, Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro j _
  apply Finset.sum_congr rfl
  intro l _
  ring

theorem pairSum_const (b : Target n d) (P : Mat 𝕜 n) (a : ℝ) :
    pairSum b P (fun _ _ => a) = excessMass b P * deficitMass b P * a := by
  simp only [pairSum, ← Finset.sum_mul, ← Finset.mul_sum]
  rfl

namespace SamplingData
variable (S : SamplingData b P)
include S

theorem independent_difference (i : Fin n) :
    pairSum b P (fun j l => ‖normalizedColumn (1 - P) l i‖ ^ 2 -
      ‖normalizedColumn P j i‖ ^ 2) =
    excessMass b P * yMoment b P i - deficitMass b P * xMoment b P i := by
  have hy := pairSum_separable b P (fun _ => 1)
    (fun l => ‖normalizedColumn (1 - P) l i‖ ^ 2)
  have hx := pairSum_separable b P (fun j => ‖normalizedColumn P j i‖ ^ 2) (fun _ => 1)
  simp only [one_mul, mul_one, S.y_moment_eq i] at hy
  simp only [mul_one, S.x_moment_eq i] at hx
  rw [mul_comm (deficitMass b P)]
  simp only [pairSum, mul_sub, Finset.sum_sub_distrib]
  exact congrArg₂ (· - ·) hy hx

theorem pairSum_variation :
    pairSum b P (sampledVariation b P) =
      2 * (∑ i, weight b P i *
        (excessMass b P * yMoment b P i - deficitMass b P * xMoment b P i)) +
      2 * ∑ i, (1 - weight b P i) / (p P i) * xMoment b P i * yMoment b P i := by
  let f := fun i j l : Fin n => weight b P i *
    (‖normalizedColumn (1 - P) l i‖ ^ 2 - ‖normalizedColumn P j i‖ ^ 2)
  let g := fun i j l : Fin n => (1 - weight b P i) / (p P i) *
    ‖normalizedColumn P j i‖ ^ 2 * ‖normalizedColumn (1 - P) l i‖ ^ 2
  change pairSum b P (fun j l => 2 * (∑ i, f i j l) + 2 * ∑ i, g i j l) = _
  rw [pairSum_add, pairSum_mul, pairSum_mul, pairSum_finset b P f, pairSum_finset b P g]
  congr 2
  · apply Finset.sum_congr rfl
    intro i _
    dsimp only [f]
    rw [pairSum_mul, S.independent_difference]
  · apply Finset.sum_congr rfl
    intro i _
    dsimp only [g]
    simp_rw [mul_assoc]
    rw [pairSum_mul, pairSum_separable b P (fun j => ‖normalizedColumn P j i‖ ^ 2)
      (fun l => ‖normalizedColumn (1 - P) l i‖ ^ 2), S.x_moment_eq, S.y_moment_eq]

end SamplingData
end
end Paulsen.Dec23
