module

public import Paulsen.Dec23.Directed

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P : Mat 𝕜 n}

def negMoment (b : Target n d) (P : Mat 𝕜 n) (i : Fin n) :=
  ∑ j, ‖P i j‖ ^ 2 * max (-weight b P j) 0

def overlapRaw (b : Target n d) (P : Mat 𝕜 n) :=
  ∑ i, (1 - weight b P i) / p P i * xMoment b P i * yMoment b P i

theorem two_sign_ineq (w z : ℝ) :
    max (-w) 0 ^ 2 ≤ max (z - w) 0 ^ 2 + 2 * max (-w) 0 * max (-z) 0 ∧
    4 * max (-w) 0 * max z 0 ≤ max (z - w) 0 ^ 2 := by
  rcases le_total 0 w with h|h
  · simp [max_eq_right (neg_nonpos.mpr h)]
  rw [max_eq_left (neg_nonneg.mpr h)]
  rcases le_total 0 z with hz|hz
  · rw [max_eq_right (neg_nonpos.mpr hz), max_eq_left hz, max_eq_left (sub_nonneg.mpr (h.trans hz))]
    constructor <;> nlinarith [sq_nonneg (w+z)]
  · rw [max_eq_left (neg_nonneg.mpr hz), max_eq_right hz, mul_zero]
    constructor
    · rcases le_total w z with hl|hl
      · rw [max_eq_left (sub_nonneg.mpr hl)]; nlinarith [sq_nonneg z]
      · nlinarith [sq_nonneg (max (z-w) 0), mul_le_mul_of_nonpos_right hl h]
    · exact sq_nonneg _

/-- The three estimates of §4.2 with the factor pᵢ kept in each moment. -/
theorem three_terms {e p w X Y N A B V U : ℝ}
    (he : 0 < e) (heu : e ≤ 1) (hp : 0 < p) (hX : 0 ≤ X) (hY : 0 ≤ Y) (hN : 0 ≤ N)
    (hA : X ≤ p*A) (hB : N ≤ p*B)
    (hy : e*Y ≤ e*p*max (-w) 0 + (1-e)*N)
    (hs : p * max (-w) 0 ^ 2 ≤ U + 2 * max (-w) 0 * N)
    (ham : 4 * max (-w) 0 * X ≤ U)
    (hv : 4 * X * N ≤ p*V) :
    e * ((1-w)/p * X * Y) ≤ (1-e)/4 * V + ((e+2*B)/4 + A) * U := by
  let m := max (-w) 0
  have hm : 0 ≤ m := le_max_right _ _
  have hu : 0 ≤ U := (show 0 ≤ 4*m*X by positivity).trans ham
  have hb : 0 ≤ B := nonneg_of_mul_nonneg_right (hN.trans hB) hp
  have hmid : e*(1-w)*Y ≤ (1-e)*N + (e+2*B)*p*m + e*U := by
    have h₁ := mul_le_mul_of_nonneg_left hy hm
    have h₂ := mul_le_mul_of_nonneg_right (show -w ≤ m from le_max_left _ _) (mul_nonneg he.le hY)
    have h₃ := mul_le_mul_of_nonneg_left hs he.le
    have h₄ := mul_le_mul_of_nonneg_left hB hm
    have h₅ := mul_le_mul_of_nonneg_right heu (mul_nonneg hm hN)
    unfold m at *
    linarith only [hy,h₁,h₂,h₃,h₄,h₅]
  apply le_of_mul_le_mul_left _ hp
  rw [mul_left_comm p e, ← mul_assoc p, ← mul_assoc p, mul_div_cancel₀ _ hp.ne']
  have ht := mul_le_mul_of_nonneg_right
    ((mul_le_of_le_one_left hX heu).trans hA) hu
  have hg := mul_le_mul_of_nonneg_left ham (show 0 ≤ (e+2*B)*p by positivity)
  have hc := mul_le_mul_of_nonneg_left hv (sub_nonneg.mpr heu)
  have hx := mul_le_mul_of_nonneg_left hmid hX
  unfold m at hx
  linarith only [ht,hg,hc,hx]

namespace SamplingData
variable (S : SamplingData b P)
include S

theorem yMoment_scaled (i : Fin n) :
    b.η * yMoment b P i ≤ b.η * p P i * max (-weight b P i) 0 +
      (1-b.η) * negMoment b P i := by
  have he : (∑ j : Fin n, if i = j then b.η * yMass b P i else 0) =
      b.η * p P i * max (-weight b P i) 0 := by simp [yMass, mul_assoc]
  rw [← he, yMoment, negMoment, Finset.mul_sum, Finset.mul_sum, ← Finset.sum_add_distrib]
  apply Finset.sum_le_sum
  intro j _
  by_cases hij : i = j
  · subst j
    rw [if_pos rfl, ← (S.proj.complement S.dn).diag_eq, p_complement, RCLike.norm_ofReal,
      sq_abs, pow_two, mul_assoc (1 - p P i), S.coeff_cancel]
    refine le_add_of_le_of_nonneg (mul_le_mul_of_nonneg_left
      (mul_le_of_le_one_left (S.y_nonneg i) (sub_le_self _ (S.pos i).le)) b.pos.le)
      (mul_nonneg (sub_nonneg.mpr b.le) (mul_nonneg (sq_nonneg _) (le_max_right _ _)))
  · rw [if_neg hij, zero_add, Matrix.sub_apply, Matrix.one_apply_ne hij, zero_sub, norm_neg,
      mul_left_comm, mul_left_comm (1-b.η)]
    exact mul_le_mul_of_nonneg_left (S.scaled_cap j) (sq_nonneg _)

theorem moment_product (i : Fin n) :
    b.η * ((1 - weight b P i) / p P i * xMoment b P i * yMoment b P i) ≤
      (1-b.η)/4 * rowGradient b P i +
      ((b.η + 2*deficitMass b P)/4 + excessMass b P) * upRow b P i := by
  have hvar : 4 * xMoment b P i * negMoment b P i ≤ p P i * rowGradient b P i := by
    have h := weighted_sign_variance (fun j => ‖P i j‖ ^ 2) (weight b P) (weight b P i)
      (fun _ => sq_nonneg _)
    rw [S.proj.row_squares] at h
    refine h.trans_eq ?_
    congr 1
    apply Finset.sum_congr rfl
    intro j _
    ring
  have havg (f : Fin n → ℝ) (hf : ∀ j, 0 ≤ f j) :
      ∑ j, ‖P i j‖ ^ 2 * f j ≤ p P i * ∑ j, p P j * f j := by
    rw [Finset.mul_sum]
    exact Finset.sum_le_sum fun j _ => (mul_le_mul_of_nonneg_right
      (S.proj.entry_sq_le_product i j) (hf j)).trans_eq (mul_assoc _ _ _)
  refine three_terms b.pos b.le (S.pos i)
    (Finset.sum_nonneg fun _ _ => mul_nonneg (sq_nonneg _) (le_max_right _ _))
    (Finset.sum_nonneg fun j _ => mul_nonneg (sq_nonneg _) (S.coeff_nonneg j))
    (Finset.sum_nonneg fun _ _ => mul_nonneg (sq_nonneg _) (le_max_right _ _))
    (havg _ (fun _ => le_max_right _ _)) (havg _ (fun _ => le_max_right _ _))
    (S.yMoment_scaled i) ?_ ?_ hvar
  · unfold upRow
    rw [← S.proj.row_squares i, Finset.sum_mul, Finset.mul_sum, ← Finset.sum_add_distrib]
    apply Finset.sum_le_sum
    intro j _
    linarith only [mul_le_mul_of_nonneg_left (two_sign_ineq (weight b P i) (weight b P j)).1
      (sq_nonneg ‖P i j‖)]
  · unfold xMoment upRow
    rw [Finset.mul_sum]
    apply Finset.sum_le_sum
    intro j _
    linarith only [mul_le_mul_of_nonneg_left (two_sign_ineq (weight b P i) (weight b P j)).2
      (sq_nonneg ‖P i j‖)]

theorem overlap_bound :
    b.η * overlapRaw b P ≤ gradient b P / 4 *
      (1 - b.η/2 + deficitMass b P + 2 * excessMass b P) := by
  have h := Finset.sum_le_sum (s := Finset.univ) (fun i _ => S.moment_product i)
  rw [Finset.sum_add_distrib, ← Finset.mul_sum, ← Finset.mul_sum, ← Finset.mul_sum,
    S.symmetry_half] at h
  change b.η * overlapRaw b P ≤ (1-b.η)/4 * gradient b P + _ at h
  exact h.trans_eq (by ring)
end SamplingData

end
end Paulsen.Dec23
