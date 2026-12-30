module

public import Paulsen.Dec23.Tangent
public import Paulsen.Dec23.SamplingDirections

@[expose] public section

/-!
# Diagonal positivity (Claim 3.2)

At a zero row the rotated coordinate is sin² t. The two smooth expressions
obtained by replacing |sin t| by ±sin t give its two one-sided calculations.
Both bound the true objective from above, with equality at zero, so a
minimum would force both derivatives to vanish. Their difference is nonzero.
-/

open Matrix
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
variable {b : Target n d}
variable {P P₀ : Mat 𝕜 n} {lam : ℝ}

theorem IsRankProjection.positive_entry (hP : IsRankProjection d P)
    (hd : 0 < d) : ∃ j, 0 < p P j := by
  by_contra! hn
  have h := Finset.sum_nonpos (s := Finset.univ) (fun j _ => hn j)
  rw [hP.sum_diagonal] at h
  exact (not_le_of_gt (show 0 < (d : ℝ) by exact_mod_cast hd)) h

namespace Plane
variable (D : Plane P) (i : Fin n)

/-- The two differentiable expressions for the absolute-value term in Claim 3.2. -/
def signedError (b : Target n d) (σ t : ℝ) : ℝ :=
  ∑ k, if k = i then (σ * Real.sin t - Real.sqrt (b i)) ^ 2
    else (Real.sqrt (p (D.path t) k) - Real.sqrt (b k)) ^ 2

theorem signedError_zero (hi : (p P i) = 0) (b : Target n d) (σ : ℝ) :
    D.signedError i b σ 0 = error b P := by
  apply Finset.sum_congr rfl
  intro k _
  by_cases hk : k = i
  · subst k
    simp [hi]
  · simp [hk]

theorem error_le_signedError (hi : (p P i) = 0)
    (hx : D.x i = 0) (hy : D.y i = 1) (b : Target n d)
    {σ : ℝ} (hs : σ ^ 2 = 1) (t : ℝ) :
    error b (D.path t) ≤ D.signedError i b σ t := by
  apply Finset.sum_le_sum
  intro k _
  by_cases hk : k = i
  · subst k
    have hp : p (D.path t) i = (σ * Real.sin t) ^ 2 := by
      rw [D.path_diagonal, mul_pow, hs, hi, hx, hy]
      simp
    rw [if_pos rfl, hp, Real.sqrt_sq_eq_abs]
    nlinarith [sq_abs (σ * Real.sin t),
      mul_le_mul_of_nonneg_right (le_abs_self (σ * Real.sin t))
        (Real.sqrt_nonneg (b i))]
  · simp [hk]

theorem hasDerivAt_signedError_zero (b : Target n d) (hP : IsRankProjection d P)
    (hx : ∀ k, p P k = 0 → D.x k = 0) (hy : ∀ k, k ≠ i → D.y k = 0) (σ : ℝ) :
    HasDerivAt (D.signedError i b σ) (-2 * Real.sqrt (b i) * σ) 0 := by
  let a := Real.sqrt (b i)
  have hk (k : Fin n) : HasDerivAt
      (fun t => if k = i then (σ * Real.sin t - a) ^ 2
        else (Real.sqrt (p (D.path t) k) - Real.sqrt (b k)) ^ 2)
      (if k = i then -2 * a * σ else 0) 0 := by
    by_cases he : k = i
    · simp only [if_pos he]
      have ht := (((Real.hasDerivAt_sin 0).const_mul σ).sub_const a).fun_pow 2
      convert! ht using 1
      simp only [Real.sin_zero, Real.cos_zero, Nat.cast_ofNat, Nat.reduceSub, pow_one]
      ring
    · simp only [if_neg he]
      rcases (hP.diagonal_nonneg k).eq_or_lt with hz | hpos
      · have hc : ∀ t, p (D.path t) k = 0 := by
          intro t
          rw [D.path_diagonal, hx k hz.symm, hy k he, ← hz]
          simp
        simp only [hc]
        exact hasDerivAt_const _ _
      · have ht := (hasDerivAt_diagonal_error (b k)
          (show 0 < p (D.path 0) k by simpa using hpos)).comp 0
            (D.hasDerivAt_diagonal_zero k)
        simpa only [Function.comp_def, hy k he, mul_zero, map_zero] using! ht
  have ht := HasDerivAt.fun_sum (u := Finset.univ) (fun k _ => hk k)
  simpa only [signedError, a, Finset.sum_ite_eq', Finset.mem_univ, if_true] using! ht


theorem signed_stationarity (hP : IsRankProjection d P) (h₀ : IsRankProjection d P₀)
    (hm : ∀ R : Mat 𝕜 n, IsRankProjection d R → tangent b lam P₀ P ≤ tangent b lam P₀ R)
    (hi : (p P i) = 0)
    (hx : ∀ k, p P k = 0 → D.x k = 0) (hyi : D.y i = 1)
    (hy : ∀ k, k ≠ i → D.y k = 0) (σ : ℝ) (hs : σ ^ 2 = 1) :
    (-2 * Real.sqrt (b i) * σ) + lam * (-2 * form P₀ D.y D.x) = 0 := by
  let f := fun t => D.signedError i b σ t + lam * cost (D.path t) P₀
  have hz : f 0 = tangent b lam P₀ P := by
    simp only [f, D.signedError_zero i hi, path_zero, tangent]
  have hmin : IsLocalMin f 0 := by
    apply Filter.Eventually.of_forall
    intro t
    change f 0 ≤ f t
    rw [hz]
    apply (hm (D.path t) (D.isRankProjection_path hP t)).trans
    exact add_le_add_left (D.error_le_signedError i hi (hx i hi) hyi b hs t) _
  have he := D.hasDerivAt_signedError_zero i b hP hx hy σ
  have hc := (D.hasDerivAt_cost_zero hP h₀).const_mul lam
  exact (he.add hc).deriv.symm.trans hmin.deriv_eq_zero
end Plane

/-- Claim 3.2. At a positive-error minimizer every diagonal entry is positive. -/
theorem minimizer_diagonal_pos (ht : ∀ i, 0 < b i) (hd : 0 < d) (hdn : d ≤ n)
    (hP : IsRankProjection d P) (h₀ : IsRankProjection d P₀)
    (hm : ∀ R : Mat 𝕜 n, IsRankProjection d R → tangent b lam P₀ P ≤ tangent b lam P₀ R) :
    ∀ i, 0 < (p P i) := by
  intro i
  by_contra! hi
  have hz := le_antisymm hi (hP.diagonal_nonneg i)
  obtain ⟨j, hj⟩ := hP.positive_entry hd
  have hi' : (p P i) < 1 := by linarith
  let D := sampledPlane hP hdn j i hj hi'
  have hx (k : Fin n) (hk : p P k = 0) : D.x k = 0 := by
    change P k j / (Real.sqrt (p P j) : 𝕜) = 0
    rw [hP.zero_row hk j, zero_div]
  have hyi : D.y i = 1 := by
    change (1 - P) i i / (Real.sqrt (p (1 - P) i) : 𝕜) = 1
    have hz' : P i i = 0 := by rw [← hP.diag_eq, hz, ofReal_zero]
    simp [p_complement, hz, hz']
  have hy (k : Fin n) (hk : k ≠ i) : D.y k = 0 := by
    have hp : P k i = 0 := by rw [← hP.symm i k, hP.zero_row hz k, map_zero]
    change (1 - P) k i / (Real.sqrt (p (1 - P) i) : 𝕜) = 0
    simp [hk, hp]
  have he := D.signed_stationarity i hP h₀ hm hz hx hyi hy
  have hp := Real.sqrt_pos.mpr (ht i)
  linarith only [hp, he 1 (by norm_num), he (-1) (by norm_num)]

end
end Paulsen.Dec23
