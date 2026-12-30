module

public import Paulsen.Dec23.SamplingBasic

@[expose] public section

/-! Unnormalized marginal weights and second moments of the sampling in §3.2. -/

open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
variable {b : Target n d} {P : Mat 𝕜 n}

/-- The hypotheses in the averaging claim, before imposing the small gradient bound. -/
structure SamplingData (b : Target n d) (P : Mat 𝕜 n) : Prop where
  hd : 0 < d
  proj : IsRankProjection d P
  pos : ∀ i, 0 < (p P i)
  err : 0 < error b P

def xMass (b : Target n d) (P : Mat 𝕜 n) (i : Fin n) := (p P i) * max (weight b P i) 0
def yMass (b : Target n d) (P : Mat 𝕜 n) (i : Fin n) := (p P i) * max (-weight b P i) 0

def coeff (b : Target n d) (P : Mat 𝕜 n) (i : Fin n) := yMass b P i / (1 - (p P i))

def xMoment (b : Target n d) (P : Mat 𝕜 n) (i : Fin n) : ℝ :=
  ∑ j, ‖P i j‖ ^ 2 * max (weight b P j) 0

def yMoment (b : Target n d) (P : Mat 𝕜 n) (i : Fin n) : ℝ :=
  ∑ j, ‖(1 - P) i j‖ ^ 2 * coeff b P j

def rowGradient (b : Target n d) (P : Mat 𝕜 n) (i : Fin n) : ℝ :=
  ∑ j, ‖P i j‖ ^ 2 * (weight b P i - weight b P j) ^ 2

theorem weight_le_one (b : Target n d) (P : Mat 𝕜 n) (j : Fin n) : weight b P j ≤ 1 :=
  sub_le_self _ (div_nonneg (Real.sqrt_nonneg _) (Real.sqrt_nonneg _))

theorem weight_neg_iff (b : Target n d) {j : Fin n} (hp : 0 < (p P j)) :
    weight b P j < 0 ↔ (p P j) < b j := by
  rw [weight, sub_neg, one_lt_div (Real.sqrt_pos.mpr hp)]
  exact Real.sqrt_lt_sqrt_iff hp.le

namespace SamplingData
variable (S : SamplingData b P)
include S

theorem dn : d ≤ n := by
  have h := (isRankProjection_iff.mp S.proj).2.2
  rw [← h]
  simpa using Matrix.rank_le_card_width P
theorem hn : 0 < n := S.hd.trans_le S.dn

theorem deficit_small {j : Fin n} (hw : weight b P j < 0) : p P j < 1 :=
  ((weight_neg_iff b (S.pos j)).mp hw).trans (b.lt_one j)

theorem x_nonneg (j : Fin n) : 0 ≤ xMass b P j :=
  mul_nonneg (S.pos j).le (le_max_right _ _)

theorem y_nonneg (j : Fin n) : 0 ≤ yMass b P j :=
  mul_nonneg (S.pos j).le (le_max_right _ _)

theorem y_support {j : Fin n} (hy : yMass b P j ≠ 0) : (p P j) < 1 := by
  by_cases hw : weight b P j < 0
  · linarith [S.deficit_small hw]
  · exact False.elim (hy (by simp [yMass, max_eq_right (neg_nonpos.mpr (not_lt.mp hw))]))

theorem excess_pos : 0 < excessMass b P := by
  linarith [mass_difference b S.proj S.pos, deficitMass_nonneg b S.proj, S.err]

theorem deficit_pos : 0 < deficitMass b P := by
  by_contra! hbad
  have hz := le_antisymm hbad (deficitMass_nonneg b S.proj)
  have hge (i : Fin n) : b i ≤ (p P i) := by
    by_contra! h
    have hw := (weight_neg_iff b (S.pos i)).mpr h
    have hpos : 0 < yMass b P i := mul_pos (S.pos i) (lt_max_of_lt_left (neg_pos.mpr hw))
    have hzero : yMass b P i = 0 :=
      (Finset.sum_eq_zero_iff_of_nonneg (fun j _ => S.y_nonneg j)).mp hz i (Finset.mem_univ i)
    exact hpos.ne' hzero
  have hsum : ∑ i, ((p P i) - b i) = 0 := by
    rw [Finset.sum_sub_distrib, S.proj.sum_diagonal, b.total, sub_self]
  apply S.err.ne'
  apply (b.error_zero S.proj).mpr
  intro i
  exact sub_eq_zero.mp ((Finset.sum_eq_zero_iff_of_nonneg
    (fun j _ => sub_nonneg.mpr (hge j))).mp hsum i (Finset.mem_univ i))

theorem coeff_nonneg (j : Fin n) : 0 ≤ coeff b P j :=
  div_nonneg (S.y_nonneg j) (sub_nonneg.mpr (S.proj.diagonal_le_one j))

theorem coeff_cancel (j : Fin n) : (1 - (p P j)) * coeff b P j = yMass b P j := by
  by_cases h : yMass b P j = 0
  · simp [coeff, h]
  · exact mul_div_cancel₀ _ (sub_pos.mpr (S.y_support h)).ne'

end SamplingData

def normalizedColumn (P : Mat 𝕜 n) (j : Fin n) : Vec 𝕜 n :=
  fun i => P i j / (Real.sqrt (p P j) : 𝕜)

theorem norm_column_sq (hP : IsRankProjection d P) (j i : Fin n) :
    ‖normalizedColumn P j i‖ ^ 2 = ‖P i j‖ ^ 2 / p P j := by
  rw [normalizedColumn, norm_div, RCLike.norm_ofReal,
    abs_of_nonneg (Real.sqrt_nonneg _), div_pow, Real.sq_sqrt (hP.diagonal_nonneg j)]

namespace SamplingData
variable (S : SamplingData b P)
include S

theorem x_moment_eq (i : Fin n) :
    ∑ j, xMass b P j * ‖normalizedColumn P j i‖ ^ 2 = xMoment b P i := by
  apply Finset.sum_congr rfl
  intro j _
  have hj := S.pos j
  rw [norm_column_sq S.proj, xMass]
  field_simp

theorem y_moment_eq (i : Fin n) :
    ∑ j, yMass b P j * ‖normalizedColumn (1 - P) j i‖ ^ 2 = yMoment b P i := by
  apply Finset.sum_congr rfl
  intro j _
  rw [norm_column_sq (S.proj.complement S.dn), p_complement, coeff]
  ring

end SamplingData

end
end Paulsen.Dec23
