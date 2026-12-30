module

public import Paulsen.Dec23.DiagonalPositivity


@[expose] public section

/-! Varying the phase recovers complex stationarity from the real derivative tests. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P Q P₀ : Mat 𝕜 n} {lam : ℝ}

open scoped Topology

theorem Plane.tangent_local_min (D : Plane P) (hP : IsRankProjection d P)
    (hm : ∀ R : Mat 𝕜 n, IsRankProjection d R → tangent b lam P₀ P ≤ tangent b lam P₀ R) :
    IsLocalMin (fun t => tangent b lam P₀ (D.path t)) 0 := by
  apply Filter.Eventually.of_forall
  intro t
  simpa only [path_zero] using hm (D.path t) (D.isRankProjection_path hP t)

theorem Plane.stationarity (D : Plane P) (hP : IsRankProjection d P)
    (h₀ : IsRankProjection d P₀) (hp : ∀ i, 0 < p P i)
    (hm : ∀ R : Mat 𝕜 n, IsRankProjection d R → tangent b lam P₀ P ≤ tangent b lam P₀ R) :
    (∑ i, weight b P i * re (conj (D.x i) * D.y i)) = lam * form P₀ D.y D.x := by
  have he := D.hasDerivAt_error_zero b hp
  have hc := (D.hasDerivAt_cost_zero hP h₀).const_mul lam
  have h := (he.add hc).deriv.symm.trans (D.tangent_local_min hP hm).deriv_eq_zero
  linarith only [h]

theorem Plane.tangent_second (D : Plane P) (hP : IsRankProjection d P)
    (h₀ : IsRankProjection d P₀) (hp : ∀ i, 0 < p P i) (a : ℝ) :
    HasDerivAt (deriv (fun t => tangent b a P₀ (D.path t)))
      (D.secondVariation b + a * D.costAcceleration P₀) 0 := by
  have hc := (D.hasDerivAt_costVelocity_zero P₀).const_mul a
  apply ((D.hasDerivAt_errorVelocity_zero b hp).add hc).congr_of_eventuallyEq
  have hpos : ∀ᶠ t in 𝓝 (0 : ℝ), ∀ i, 0 < p (D.path t) i := by
    apply Filter.eventually_all.mpr
    intro i
    have hpi : 0 < p (D.path 0) i := by simpa using hp i
    exact (D.hasDerivAt_diagonal 0 i).continuousAt.eventually (Ioi_mem_nhds hpi)
  filter_upwards [hpos] with t ht
  exact ((D.hasDerivAt_error b t ht).add ((D.hasDerivAt_cost hP h₀ t).const_mul a)).deriv

theorem Plane.second_bound (D : Plane P) (hP : IsRankProjection d P)
    (h₀ : IsRankProjection d P₀) (hp : ∀ i, 0 < p P i) (hl : 0 < lam)
    (hm : ∀ R : Mat 𝕜 n, IsRankProjection d R → tangent b lam P₀ P ≤ tangent b lam P₀ R) :
    -2*lam ≤ D.secondVariation b := by
  have hc := ((D.hasDerivAt_error_zero b hp).add
    ((D.hasDerivAt_cost_zero hP h₀).const_mul lam)).continuousAt
  have hs := localMin_second_derivative_nonneg (D.tangent_local_min hP hm) hc
  rw [(D.tangent_second hP h₀ hp lam).deriv] at hs
  linarith only [hs,mul_le_mul_of_nonneg_left (D.costAcceleration_le h₀) hl.le]

theorem form_diagonal (b : Target n d) (P : Mat 𝕜 n) (x y : Vec 𝕜 n) :
    form (weights b P) y x = ∑ i, weight b P i * re (conj (x i) * y i) := by
  simp only [form, weights, dotProduct, mulVec_diagonal, map_sum, Pi.star_apply, RCLike.star_def]
  apply Finset.sum_congr rfl
  intro i _
  rw [mul_left_comm, re_ofReal_times]
  simp only [RCLike.mul_re, conj_re, conj_im]
  ring

def Plane.phase (D : Plane P) (u : 𝕜) (hu : ‖u‖ = 1) : Plane P where
  x := u • D.x
  y := D.y
  px := by rw [Matrix.mulVec_smul, D.px]
  py := D.py
  xx := by
    rw [star_smul, smul_dotProduct, dotProduct_smul, D.xx, smul_eq_mul, smul_eq_mul,
      mul_one, RCLike.star_def, RCLike.conj_mul, hu]
    simp
  yy := D.yy
  xy := by rw [star_smul, smul_dotProduct, D.xy, smul_zero]

theorem eq_zero_of_re_phases (z : 𝕜) (h : ∀ u : 𝕜, ‖u‖ = 1 → re (u * z) = 0) : z = 0 := by
  by_contra hn
  have hp := norm_pos_iff.mpr hn
  have hm := h (conj z / (‖z‖ : 𝕜)) (by
    rw [norm_div, norm_conj, norm_ofReal, abs_of_pos hp, div_self hp.ne'])
  have ht := congrArg (fun t : ℝ => ‖z‖ * t) hm
  have hne : (‖z‖ : 𝕜) ≠ 0 := ofReal_ne_zero.mpr hp.ne'
  rw [← re_ofReal_times, ← mul_assoc, mul_div_cancel₀ _ hne, mul_comm (conj z),
    re_mul_conj_self, mul_zero] at ht
  exact (sq_pos_of_pos hp).ne' ht

theorem Plane.full_stationarity (D : Plane P) (hP : IsRankProjection d P)
    (h₀ : IsRankProjection d P₀) (hp : ∀ i, 0 < p P i)
    (hm : ∀ R : Mat 𝕜 n, IsRankProjection d R → tangent b lam P₀ P ≤ tangent b lam P₀ R) :
    star D.y ⬝ᵥ (weights b P *ᵥ D.x) =
      (lam : 𝕜) * (star D.y ⬝ᵥ (P₀ *ᵥ D.x)) := by
  apply sub_eq_zero.mp
  apply eq_zero_of_re_phases
  intro u hu
  have he := (D.phase u hu).stationarity hP h₀ hp hm
  rw [← form_diagonal] at he
  simp only [form, phase, Matrix.mulVec_smul, dotProduct_smul, smul_eq_mul] at he
  rw [mul_sub, map_sub, mul_left_comm u (↑lam), re_ofReal_times]
  exact sub_eq_zero.mpr he

theorem form_normalized_columns (A : Mat 𝕜 n) {e : ℕ} (hQ : IsRankProjection e Q)
    (P : Mat 𝕜 n) (i j : Fin n) :
    star (normalizedColumn Q i) ⬝ᵥ (A *ᵥ normalizedColumn P j) =
      (Q * A * P) i j / ((Real.sqrt (p Q i) : 𝕜) * (Real.sqrt (p P j) : 𝕜)) := by
  rw [Matrix.mul_assoc]
  simp only [Matrix.mulVec, dotProduct, normalizedColumn, Matrix.mul_apply,
    Finset.mul_sum, Finset.sum_div, Pi.star_apply, RCLike.star_def, map_div₀, conj_ofReal]
  apply Finset.sum_congr rfl
  intro k _
  apply Finset.sum_congr rfl
  intro l _
  rw [hQ.symm k i]
  simp only [div_eq_mul_inv, _root_.mul_inv_rev]
  ring

theorem stationarity_matrix (hdn : d ≤ n) (hP : IsRankProjection d P)
    (h₀ : IsRankProjection d P₀) (hp : ∀ i, 0 < p P i)
    (hm : ∀ R : Mat 𝕜 n, IsRankProjection d R → tangent b lam P₀ P ≤ tangent b lam P₀ R) :
    (1 - P) * weights b P * P =
      (lam : 𝕜) • ((1 - P) * P₀ * P) := by
  let Q : Mat 𝕜 n := 1 - P
  have hQ : IsRankProjection (n - d) Q := hP.complement hdn
  apply Matrix.ext
  intro i j
  rw [Matrix.smul_apply, smul_eq_mul]
  rcases (hQ.diagonal_nonneg i).eq_or_lt with hz | hi
  · have he (A : Mat 𝕜 n) : (Q * A * P) i j = 0 := by
      rw [Matrix.mul_assoc]
      simp [Matrix.mul_apply, hQ.zero_row hz.symm]
    rw [he, he, mul_zero]
  have hi' : p P i < 1 := sub_pos.mp (by simpa [Q, p_complement] using hi)
  let D := sampledPlane hP hdn j i (hp j) hi'
  have he := D.full_stationarity hP h₀ hp hm
  change star (normalizedColumn Q i) ⬝ᵥ (weights b P *ᵥ normalizedColumn P j) =
    (lam : 𝕜) *
      (star (normalizedColumn Q i) ⬝ᵥ (P₀ *ᵥ normalizedColumn P j)) at he
  rw [form_normalized_columns _ hQ, form_normalized_columns _ hQ, ← mul_div_assoc] at he
  exact (div_left_inj' (mul_ne_zero (ofReal_ne_zero.mpr (Real.sqrt_pos.mpr hi).ne')
    (ofReal_ne_zero.mpr (Real.sqrt_pos.mpr (hp j)).ne'))).mp he

end
end Paulsen.Dec23
