module

public import Paulsen.Dec23.Targets
public import Mathlib.Analysis.RCLike.Lemmas
public import Mathlib.Topology.Instances.Matrix
public import Mathlib.Topology.Order.Compact
public import Mathlib.Topology.Algebra.Ring.Real
public import Mathlib.Tactic.FunProp

@[expose] public section

/-!
# Compact minimization for the current variational objective

Section 3.2 establishes existence and a displacement bound. The proof
that the error vanishes is assembled in ProjectionBound.
-/

open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
variable {b : Target n d}

theorem isClosed_rankProjections (n d : ℕ) :
    IsClosed {P : Mat 𝕜 n | IsRankProjection d P} := by
  have hs : IsClosed {P : Mat 𝕜 n | Pᴴ = P} :=
    isClosed_eq (by fun_prop) continuous_id
  have hi : IsClosed {P : Mat 𝕜 n | P * P = P} :=
    isClosed_eq (by fun_prop) continuous_id
  have ht : IsClosed {P : Mat 𝕜 n | Matrix.trace P = (d : 𝕜)} :=
    isClosed_eq (by unfold Matrix.trace Matrix.diag; fun_prop) continuous_const
  exact hs.inter (hi.inter ht)

theorem isCompact_rankProjections (n d : ℕ) :
    IsCompact {P : Mat 𝕜 n | IsRankProjection d P} := by
  have hc : IsCompact (Set.univ.pi (fun _ : Fin n =>
      Set.univ.pi (fun _ : Fin n => Metric.closedBall (0 : 𝕜) 1))) :=
    isCompact_univ_pi fun _ => isCompact_univ_pi fun _ => isCompact_closedBall _ _
  apply hc.of_isClosed_subset (isClosed_rankProjections n d)
  intro P hP i _ j _
  rw [Metric.mem_closedBall, dist_zero_right]
  have h := (IsRankProjection.entry_le hP i j).trans (IsRankProjection.diagonal_le_one hP i)
  nlinarith

theorem continuous_error (a : Fin n → ℝ) : Continuous (error (𝕜 := 𝕜) a) := by
  unfold error p
  fun_prop

theorem cost_nonneg (P P₀ : Mat 𝕜 n) : 0 ≤ cost P P₀ := by
  exact div_nonneg (Finset.sum_nonneg fun _ _ => Finset.sum_nonneg fun _ _ => sq_nonneg _) (by norm_num)

@[simp] theorem sqDist_self {m : ℕ} (X : Matrix (Fin n) (Fin m) 𝕜) : sqDist X X = 0 := by
  simp [sqDist]

@[simp] theorem cost_self (P : Mat 𝕜 n) : cost P P = 0 := by simp [cost]

theorem continuous_cost (P₀ : Mat 𝕜 n) :
    Continuous (fun P => cost P P₀) := by
  unfold cost sqDist
  fun_prop

/-- Nested square roots express the fourth root of a nonnegative argument. -/
def objective (b : Target n d) (lam : ℝ) (P₀ P : Mat 𝕜 n) : ℝ :=
  Real.sqrt (Real.sqrt (error b P / error b P₀)) +
    lam * cost P P₀ / Real.sqrt ((d : ℝ) * error b P₀)

theorem continuous_objective (b : Target n d) (lam : ℝ) (P₀ : Mat 𝕜 n) :
    Continuous (objective b lam P₀) := by
  unfold objective
  have := continuous_error (𝕜 := 𝕜) b
  have := continuous_cost P₀
  fun_prop

theorem objective_self (b : Target n d) (lam : ℝ) (P₀ : Mat 𝕜 n)
    (hH₀ : error b P₀ ≠ 0) : objective b lam P₀ P₀ = 1 := by
  simp [objective, hH₀]

/-- The compactness/minimization step in Section 3.2. -/
theorem exists_minimizer (b : Target n d) {P₀ : Mat 𝕜 n}
    (hP₀ : IsRankProjection d P₀) (lam : ℝ) :
    ∃ P : Mat 𝕜 n, IsRankProjection d P ∧
      ∀ R : Mat 𝕜 n, IsRankProjection d R → objective b lam P₀ P ≤ objective b lam P₀ R := by
  exact (isCompact_rankProjections (𝕜 := 𝕜) n d).exists_isMinOn ⟨P₀, hP₀⟩
    (continuous_objective b lam P₀).continuousOn

/-- The displacement bound, keeping the factor of two in the final distance explicit. -/
theorem minimizer_cost_bound {P₀ P : Mat 𝕜 n} {lam : ℝ}
    (hd : 0 < d) (hlam : 0 < lam) (hH₀ : 0 < error b P₀)
    (hm : objective b lam P₀ P ≤ 1) :
    cost P P₀ ≤ Real.sqrt ((d : ℝ) * error b P₀) / lam := by
  have hdR : 0 < (d : ℝ) := by exact_mod_cast hd
  have hs : 0 < Real.sqrt ((d : ℝ) * error b P₀) := by positivity
  have hn := Real.sqrt_nonneg (Real.sqrt (error b P / error b P₀))
  have hc : lam * cost P P₀ / Real.sqrt ((d : ℝ) * error b P₀) ≤ 1 := by
    unfold objective at hm
    linarith
  have hc' := (div_le_iff₀ hs).mp hc
  apply (le_div_iff₀ hlam).mpr
  nlinarith

theorem minimizer_distance_bound {P₀ P : Mat 𝕜 n} {lam : ℝ}
    (hd : 0 < d) (hlam : 0 < lam) (hH₀ : 0 < error b P₀)
    (hm : objective b lam P₀ P ≤ 1) :
    sqDist P P₀ ≤ (2 / lam) * Real.sqrt ((d : ℝ) * error b P₀) := by
  have h := minimizer_cost_bound hd hlam hH₀ hm
  unfold cost at h
  have he : (2 / lam) * Real.sqrt ((d : ℝ) * error b P₀) =
      2 * (Real.sqrt ((d : ℝ) * error b P₀) / lam) := by ring
  rw [he]
  linarith

theorem minimizer_error_le {P₀ P : Mat 𝕜 n} {lam : ℝ}
    (hlam : 0 ≤ lam) (hH₀ : 0 < error b P₀)
    (hm : objective b lam P₀ P ≤ 1) : error b P ≤ error b P₀ := by
  have hc : 0 ≤ lam * cost P P₀ / Real.sqrt ((d : ℝ) * error b P₀) :=
    div_nonneg (mul_nonneg hlam (cost_nonneg P P₀)) (Real.sqrt_nonneg _)
  have hr : Real.sqrt (Real.sqrt (error b P / error b P₀)) ≤ 1 := by
    unfold objective at hm
    linarith
  have hratio : 0 ≤ error b P / error b P₀ := div_nonneg (error_nonneg b P) hH₀.le
  have hs₁ := Real.sq_sqrt (Real.sqrt_nonneg (error b P / error b P₀))
  have hs₂ := Real.sq_sqrt hratio
  have hroot₁ := Real.sqrt_nonneg (Real.sqrt (error b P / error b P₀))
  have hroot₂ := Real.sqrt_nonneg (error b P / error b P₀)
  have hinner : Real.sqrt (error b P / error b P₀) ≤ 1 := by nlinarith
  have hratio_le : error b P / error b P₀ ≤ 1 := by nlinarith
  simpa using (div_le_iff₀ hH₀).mp hratio_le

end
end Paulsen.Dec23
