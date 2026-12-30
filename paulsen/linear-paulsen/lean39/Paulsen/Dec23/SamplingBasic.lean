module

public import Paulsen.Dec23.Targets
public import Paulsen.Dec23.SamplingScalar

@[expose] public section

/-! Marginal masses and the small-gradient normalization for arbitrary targets. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜]

variable (b : Target n d) {P : Mat 𝕜 n}

def excessMass (P : Mat 𝕜 n) : ℝ :=
  ∑ i, (p P i) * max (weight b P i) 0

def deficitMass (P : Mat 𝕜 n) : ℝ :=
  ∑ i, (p P i) * max (-weight b P i) 0

theorem mass_difference
    (hP : IsRankProjection d P) (hp : ∀ i, 0 < (p P i)) :
    excessMass b P - deficitMass b P = error b P / 2 := by
  rw [error_eq_twice_weighted_sum b hP hp]
  have hw (i : Fin n) : max (weight b P i) 0 - max (-weight b P i) 0 =
      weight b P i := by
    by_cases h : 0 ≤ weight b P i
    · rw [max_eq_left h, max_eq_right (by linarith : -weight b P i ≤ 0)]
      ring
    · rw [max_eq_right (by linarith : weight b P i ≤ 0),
        max_eq_left (by linarith : 0 ≤ -weight b P i)]
      ring
  have he : excessMass b P - deficitMass b P = ∑ i, (p P i) * weight b P i := by
    unfold excessMass deficitMass
    rw [← Finset.sum_sub_distrib]
    apply Finset.sum_congr rfl
    intro i _
    rw [← mul_sub, hw]
  rw [he]
  ring

theorem mass_order
    (hP : IsRankProjection d P) (hp : ∀ i, 0 < (p P i)) :
    deficitMass b P ≤ excessMass b P := by
  have h := mass_difference b hP hp
  have hH := error_nonneg b P
  linarith

theorem excessMass_nonneg
    (hP : IsRankProjection d P) : 0 ≤ excessMass b P := by
  apply Finset.sum_nonneg
  intro i _
  exact mul_nonneg (hP.diagonal_nonneg i) (le_max_right _ _)

theorem deficitMass_nonneg
    (hP : IsRankProjection d P) : 0 ≤ deficitMass b P := by
  apply Finset.sum_nonneg
  intro i _
  exact mul_nonneg (hP.diagonal_nonneg i) (le_max_right _ _)

theorem abs_weight_sum (P : Mat 𝕜 n) :
    (∑ i, (p P i) * |weight b P i|) = excessMass b P + deficitMass b P := by
  unfold excessMass deficitMass
  rw [← Finset.sum_add_distrib]
  apply Finset.sum_congr rfl
  intro i _
  rw [← mul_add]
  congr 1
  by_cases hw : 0 ≤ weight b P i
  · rw [abs_of_nonneg hw, max_eq_left hw,
      max_eq_right (by linarith : -weight b P i ≤ 0)]
    ring
  · rw [abs_of_nonpos (by linarith : weight b P i ≤ 0),
      max_eq_right (by linarith : weight b P i ≤ 0),
      max_eq_left (by linarith : 0 ≤ -weight b P i)]
    ring

theorem gradient_expansion
    (hP : IsRankProjection d P) (hp : ∀ i, 0 < (p P i)) :
    gradient b P = 2 * error b P -
      2 * ∑ i, ∑ j, ‖P i j‖ ^ 2 * weight b P i * weight b P j := by
  have hl : (∑ i, ∑ j, ‖P i j‖ ^ 2 * weight b P i ^ 2) = error b P := by
    calc
      _ = ∑ i, (p P i) * weight b P i ^ 2 := by
        apply Finset.sum_congr rfl
        intro i _
        rw [← Finset.sum_mul, hP.row_squares]
      _ = _ := weighted_error_identity b hp
  have hr : (∑ i, ∑ j, ‖P i j‖ ^ 2 * weight b P j ^ 2) = error b P := by
    rw [Finset.sum_comm]
    calc
      _ = ∑ j, ∑ i, ‖P j i‖ ^ 2 * weight b P j ^ 2 := by
        apply Finset.sum_congr rfl
        intro j _
        apply Finset.sum_congr rfl
        intro i _
        rw [hP.norm_symm i j]
      _ = _ := hl
  have he : gradient b P =
      (∑ i, ∑ j, ‖P i j‖ ^ 2 * weight b P i ^ 2) +
      (∑ i, ∑ j, ‖P i j‖ ^ 2 * weight b P j ^ 2) -
      2 * ∑ i, ∑ j, ‖P i j‖ ^ 2 * weight b P i * weight b P j := by
    simp only [gradient, Finset.mul_sum, ← Finset.sum_add_distrib,
      ← Finset.sum_sub_distrib]
    apply Finset.sum_congr rfl
    intro i _
    apply Finset.sum_congr rfl
    intro j _
    ring
  rw [he, hl, hr]
  ring

end
end Paulsen.Dec23
