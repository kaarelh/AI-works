module

public import Paulsen.Dec23.Directed

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P : Mat 𝕜 n}

/-- Weighted Cauchy–Schwarz for the two contributions from an ordered pair. -/
theorem pair_square {e p u v : ℝ} (he : 0 < e) (heu : e ≤ 1) (hp : 0 ≤ p)
    (h : v < 0 → p ≤ 1 - e) :
    (e * max u 0 + 2*p*max (-v) 0) ^ 2 ≤ e * max u 0 ^ 2 + 4*p*max (-v) 0 ^ 2 := by
  by_cases hv : v < 0
  · have hs : e+p ≤ 1 := by linarith [h hv]
    have hn : 0 ≤ e * max u 0 ^ 2 + 4*p*max (-v) 0 ^ 2 := by positivity
    linarith only [mul_le_of_le_one_left hn hs,
      mul_nonneg (mul_nonneg he.le hp) (sq_nonneg (max u 0 - 2*max (-v) 0))]
  · rw [max_eq_right (neg_nonpos.mpr (not_lt.mp hv))]
    nlinarith only [mul_le_of_le_one_left (mul_nonneg he.le (sq_nonneg (max u 0))) heu]

def off (P : Mat 𝕜 n) (i j : Fin n) : ℝ := if i = j then 0 else ‖P i j‖ ^ 2

def energy (b : Target n d) (P : Mat 𝕜 n) (i j : Fin n) :=
  off P i j * (b.η * max (weight b P i) 0 ^ 2 + 4*p P j*max (-weight b P j) 0 ^ 2)

def pairCost (b : Target n d) (P : Mat 𝕜 n) (i j : Fin n) :=
  ‖P i j‖ ^ 2 * max (weight b P i - weight b P j) 0 *
    (b.η * max (weight b P i) 0 + 2*p P j*max (-weight b P j) 0)

namespace SamplingData
variable (S : SamplingData b P)
include S

theorem off_sum (i : Fin n) : ∑ j, off P i j = p P i * (1 - p P i) := by
  have he (j : Fin n) : off P i j = ‖P i j‖ ^ 2 - if i = j then p P i ^ 2 else 0 := by
    by_cases h : i = j
    · subst j
      rw [off, if_pos rfl, if_pos rfl, ← S.proj.diag_eq, norm_ofReal, sq_abs, sub_self]
    · simp [off, h]
  simp_rw [he, Finset.sum_sub_distrib, S.proj.row_squares]
  simp
  ring

theorem energy_sum : ∑ i, ∑ j, energy b P i j ≤ error b P := by
  have hc (j : Fin n) : ∑ i, off P i j = p P j * (1 - p P j) := by
    rw [← S.off_sum]
    apply Finset.sum_congr rfl
    intro i _
    by_cases h : i = j
    · subst j; rfl
    · simp [off, h, Ne.symm h, S.proj.norm_symm i j]
  unfold energy
  simp only [mul_add, Finset.sum_add_distrib]
  conv_lhs => rhs; rw [Finset.sum_comm]
  simp_rw [← Finset.sum_mul, S.off_sum, hc]
  rw [← Finset.sum_add_distrib, ← weighted_error_identity b S.pos]
  apply Finset.sum_le_sum
  intro i _
  have hp := S.pos i
  have hu := S.proj.diagonal_le_one i
  have hx : (1 - p P i)*b.η ≤ 1 :=
    (mul_le_of_le_one_right (sub_nonneg.mpr hu) b.le).trans (sub_le_self _ hp.le)
  have hy : 4*p P i*(1 - p P i) ≤ 1 := by nlinarith [sq_nonneg (2*p P i-1)]
  linarith only [mul_le_mul_of_nonneg_right hx (mul_nonneg hp.le (sq_nonneg (max (weight b P i) 0))),
    mul_le_mul_of_nonneg_right hy (mul_nonneg hp.le (sq_nonneg (max (-weight b P i) 0))),
    congrArg (p P i * ·) (signs (weight b P i)).2]

theorem pair_cauchy :
    (∑ i, ∑ j, pairCost b P i j) ^ 2 ≤ gradient b P / 2 * error b P := by
  let f := fun z : Fin n × Fin n =>
    ‖P z.1 z.2‖ ^ 2 * max (weight b P z.1 - weight b P z.2) 0 ^ 2
  let g := fun z : Fin n × Fin n => energy b P z.1 z.2
  let k := fun z : Fin n × Fin n => pairCost b P z.1 z.2
  have hf (z) : 0 ≤ f z := mul_nonneg (sq_nonneg _) (sq_nonneg _)
  have hg (z) : 0 ≤ g z := by
    have ho : 0 ≤ off P z.1 z.2 := by unfold off; split <;> positivity
    have := S.pos z.2
    have := b.pos
    unfold g energy
    positivity
  have hk (z) : k z ^ 2 ≤ f z * g z := by
    obtain ⟨i,j⟩ := z
    by_cases h : i = j
    · subst j; simp [k, pairCost, f]
    simp only [k, f, g, pairCost, energy, off, if_neg h]
    have hsq := pair_square (u := weight b P i) (v := weight b P j)
      b.pos b.le (S.pos j).le (fun hw => S.deficit_gap hw)
    linarith only [mul_le_mul_of_nonneg_left hsq (sq_nonneg
      (‖P i j‖ ^ 2 * max (weight b P i - weight b P j) 0))]
  have h := Finset.sum_sq_le_sum_mul_sum_of_sq_le_mul Finset.univ
    (fun z _ => hf z) (fun z _ => hg z) (fun z _ => hk z)
  simp only [Fintype.sum_prod_type, k, f, g] at h
  rw [S.down_half] at h
  exact h.trans (mul_le_mul_of_nonneg_left S.energy_sum (div_nonneg (gradient_nonneg _ _) (by norm_num)))
end SamplingData

end
end Paulsen.Dec23
