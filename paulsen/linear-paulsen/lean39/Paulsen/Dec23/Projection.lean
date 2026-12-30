module

public import Mathlib.Analysis.RCLike.Basic
public import Mathlib.LinearAlgebra.Matrix.Rank
public import Mathlib.Tactic.Linarith
public import Mathlib.Tactic.FieldSimp
public import Mathlib.Tactic.Positivity
public import Mathlib.Tactic.NormNum
public import Mathlib.Tactic.Ring
public import Mathlib.LinearAlgebra.Trace
public import Mathlib.Tactic.Abel

@[expose] public section

/-! Orthogonal projections and squared distances over the real and complex numbers. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

abbrev Mat (K : Type*) (n : ℕ) := Matrix (Fin n) (Fin n) K
abbrev Vec (K : Type*) (n : ℕ) := Fin n → K

def p (P : Mat 𝕜 n) (i : Fin n) : ℝ := re (P i i)

def IsRankProjection (d : ℕ) (P : Mat 𝕜 n) : Prop :=
  Pᴴ = P ∧ P * P = P ∧ P.trace = (d : 𝕜)

variable {P : Mat 𝕜 n}

theorem trace_eq_rank (hi : P * P = P) : P.trace = (P.rank : 𝕜) := by
  have he : IsIdempotentElem P.toLin' := by
    rw [IsIdempotentElem, Module.End.mul_eq_comp, ← Matrix.toLin'_mul, hi]
  have h := (LinearMap.isProj_range_iff_isIdempotentElem P.toLin').mpr he
  rw [← P.trace_toLin'_eq]
  exact h.trace

theorem isRankProjection_iff :
    IsRankProjection d P ↔ Pᴴ = P ∧ P * P = P ∧ P.rank = d := by
  constructor
  · rintro ⟨hs, hi, ht⟩
    rw [trace_eq_rank hi] at ht
    exact ⟨hs, hi, Nat.cast_injective ht⟩
  · rintro ⟨hs, hi, hr⟩
    exact ⟨hs, hi, by rw [trace_eq_rank hi, hr]⟩

theorem re_mul_conj_self (z : 𝕜) : re (z * conj z) = ‖z‖ ^ 2 := by
  rw [RCLike.mul_conj, ← ofReal_pow, ofReal_re]

theorem p_complement (A : Mat 𝕜 n) (i : Fin n) : p (1 - A) i = 1 - p A i := by
  simp [p]

namespace IsRankProjection
variable (hP : IsRankProjection d P)
include hP

theorem symm (i j : Fin n) : conj (P i j) = P j i :=
  congrArg (fun M : Mat 𝕜 n => M j i) hP.1

theorem norm_symm (i j : Fin n) : ‖P i j‖ = ‖P j i‖ := by
  rw [← hP.symm i j, RCLike.norm_conj]

theorem diag_eq (i : Fin n) : (p P i : 𝕜) = P i i := conj_eq_iff_re.mp (hP.symm i i)

theorem row_squares (i : Fin n) : ∑ j, ‖P i j‖ ^ 2 = p P i := by
  have ht := congrArg (fun M : Mat 𝕜 n => re (M i i)) hP.2.1
  simp only [Matrix.mul_apply, map_sum] at ht
  refine Eq.trans ?_ ht
  apply Finset.sum_congr rfl
  intro j _
  rw [← hP.symm i j, re_mul_conj_self]

theorem column_squares (i : Fin n) : ∑ j, ‖P j i‖ ^ 2 = p P i := by
  simp_rw [hP.norm_symm _ i]
  exact hP.row_squares i

theorem sum_diagonal : ∑ i, p P i = (d : ℝ) := by
  have h := congrArg (re : 𝕜 → ℝ) hP.2.2
  simpa only [trace, diag_apply, map_sum, natCast_re, p] using h

theorem diagonal_nonneg (i : Fin n) : 0 ≤ p P i := by
  rw [← hP.row_squares i]
  exact Finset.sum_nonneg fun _ _ => sq_nonneg _

theorem entry_le (i j : Fin n) : ‖P i j‖ ^ 2 ≤ p P i := by
  rw [← hP.row_squares i]
  exact Finset.single_le_sum (fun k _ => sq_nonneg ‖P i k‖) (Finset.mem_univ j)

theorem diagonal_le_one (i : Fin n) : p P i ≤ 1 := by
  have h := hP.entry_le i i
  have hn : ‖P i i‖ = p P i := by
    rw [← hP.diag_eq, norm_ofReal, abs_of_nonneg (hP.diagonal_nonneg i)]
  rw [hn] at h
  nlinarith

theorem zero_row {i : Fin n} (hi : p P i = 0) (j : Fin n) : P i j = 0 := by
  apply norm_eq_zero.mp
  nlinarith [hP.entry_le i j]

theorem entry_sq_le_product (i j : Fin n) : ‖P i j‖ ^ 2 ≤ p P i * p P j := by
  have h : ‖P i j‖ ≤ ∑ k, ‖P i k‖ * ‖P j k‖ := by
    have he := congrArg (fun M : Mat 𝕜 n => M i j) hP.2.1
    change (∑ k, P i k * P k j) = P i j at he
    rw [← he]
    refine (norm_sum_le _ _).trans ?_
    apply Finset.sum_le_sum
    intro k _
    rw [norm_mul, hP.norm_symm k j]
  have hc := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ
    (fun k => ‖P i k‖) (fun k => ‖P j k‖)
  rw [hP.row_squares, hP.row_squares] at hc
  exact (pow_le_pow_left₀ (norm_nonneg _) h 2).trans hc

theorem complement (hdn : d ≤ n) : IsRankProjection (n-d) (1-P) := by
  refine ⟨?_, ?_, ?_⟩
  · rw [conjTranspose_sub, conjTranspose_one, hP.1]
  · rw [sub_mul, mul_sub, mul_sub, one_mul, one_mul, mul_one, hP.2.1]; abel
  · rw [trace_sub, trace_one, Fintype.card_fin, hP.2.2, Nat.cast_sub hdn]

end IsRankProjection

def error (t : Fin n → ℝ) (P : Mat 𝕜 n) : ℝ :=
  ∑ i, (Real.sqrt (p P i) - Real.sqrt (t i)) ^ 2

def weight (t : Fin n → ℝ) (P : Mat 𝕜 n) (i : Fin n) : ℝ :=
  1 - Real.sqrt (t i) / Real.sqrt (p P i)

def gradient (t : Fin n → ℝ) (P : Mat 𝕜 n) : ℝ :=
  ∑ i, ∑ j, ‖P i j‖ ^ 2 * (weight t P i - weight t P j) ^ 2

def sqDist {m : ℕ} (X Y : Matrix (Fin n) (Fin m) 𝕜) : ℝ :=
  ∑ i, ∑ j, ‖X i j - Y i j‖ ^ 2

def cost (P P₀ : Mat 𝕜 n) : ℝ := sqDist P P₀ / 2

theorem error_nonneg (t : Fin n → ℝ) (P : Mat 𝕜 n) : 0 ≤ error t P :=
  Finset.sum_nonneg fun _ _ => sq_nonneg _

theorem gradient_nonneg (t : Fin n → ℝ) (P : Mat 𝕜 n) : 0 ≤ gradient t P :=
  Finset.sum_nonneg fun _ _ => Finset.sum_nonneg fun _ _ =>
    mul_nonneg (sq_nonneg _) (sq_nonneg _)

end
end Paulsen.Dec23
