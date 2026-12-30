module

public import Paulsen.Dec23.Projection

@[expose] public section

/-! A uniform positive gap below one, including gaps larger than one half. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

structure Target (n d : ℕ) where
  a : Fin n → ℝ
  nonneg : ∀ i, 0 ≤ a i
  total : ∑ i, a i = d
  η : ℝ
  pos : 0 < η
  le : η ≤ 1
  cap : ∀ i, a i ≤ 1 - η

instance : CoeFun (Target n d) (fun _ => Fin n → ℝ) := ⟨Target.a⟩

variable (b : Target n d) {P : Mat 𝕜 n}

theorem Target.lt_one (i : Fin n) : b i < 1 := (b.cap i).trans_lt (sub_lt_self _ b.pos)

include b in
theorem Target.d_le : d ≤ n := by
  have hs : ∑ i, b i ≤ ∑ _i : Fin n, (1 : ℝ) :=
    Finset.sum_le_sum fun i _ => (b.lt_one i).le
  change ∑ i, b.a i ≤ _ at hs
  rw [b.total] at hs
  simpa using hs

theorem Target.error_zero (hP : IsRankProjection d P) :
    error b P = 0 ↔ ∀ i, p P i = b i := by
  constructor
  · intro h i
    have hh : (Real.sqrt (p P i) - Real.sqrt (b i)) ^ 2 = 0 :=
      (Finset.sum_eq_zero_iff_of_nonneg (fun _ _ => sq_nonneg _)).mp h i (Finset.mem_univ i)
    have he : Real.sqrt (p P i) = Real.sqrt (b i) := by nlinarith
    have hp := Real.sq_sqrt (hP.diagonal_nonneg i)
    rw [he, Real.sq_sqrt (b.nonneg i)] at hp
    exact hp.symm
  · intro h
    simp [error, h]

theorem weighted_error_identity (b : Fin n → ℝ) (hp : ∀ i, 0 < p P i) :
    (∑ i, p P i * weight b P i ^ 2) = error b P := by
  apply Finset.sum_congr rfl
  intro i _
  have hs := Real.sqrt_pos.mpr (hp i)
  unfold weight
  conv_lhs => lhs; rw [← Real.sq_sqrt (hp i).le]
  field_simp

theorem error_expansion (hP : IsRankProjection d P) :
    error b P = 2 * (d : ℝ) - 2 * ∑ i, Real.sqrt (b i) * Real.sqrt (p P i) := by
  calc
    _ = ∑ i, (p P i + b i - 2 * (Real.sqrt (b i) * Real.sqrt (p P i))) := by
      apply Finset.sum_congr rfl
      intro i _
      have ht : 0 ≤ b i := b.nonneg i
      nlinarith [Real.sq_sqrt (hP.diagonal_nonneg i), Real.sq_sqrt ht]
    _ = _ := by
      have ht : (∑ i, b i) = (d : ℝ) := b.total
      rw [Finset.sum_sub_distrib, Finset.sum_add_distrib, hP.sum_diagonal, ht,
        ← Finset.mul_sum]
      ring

theorem error_le_two_rank (hP : IsRankProjection d P) : error b P ≤ 2 * d := by
  rw [error_expansion b hP]
  exact sub_le_self _ (mul_nonneg (by norm_num)
    (Finset.sum_nonneg fun _ _ => mul_nonneg (Real.sqrt_nonneg _) (Real.sqrt_nonneg _)))

theorem diagonal_mul_weight (a : Fin n → ℝ) {i : Fin n} (hp : 0 < p P i) :
    p P i * weight a P i = p P i - Real.sqrt (a i) * Real.sqrt (p P i) := by
  have hs := Real.sqrt_pos.mpr hp
  unfold weight
  field_simp
  nlinarith [congrArg (fun z : ℝ => z * Real.sqrt (a i)) (Real.sq_sqrt hp.le)]

theorem error_eq_twice_weighted_sum (hP : IsRankProjection d P) (hp : ∀ i, 0 < p P i) :
    error b P = 2 * ∑ i, p P i * weight b P i := by
  simp_rw [diagonal_mul_weight b (hp _)]
  rw [Finset.sum_sub_distrib, hP.sum_diagonal, error_expansion b hP]
  ring

end
end Paulsen.Dec23
