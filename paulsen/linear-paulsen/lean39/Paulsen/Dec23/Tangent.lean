module

public import Paulsen.Dec23.Optimality
public import Paulsen.Dec23.CostCalculus
public import Paulsen.Dec23.SecondVariation

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P P₀ : Mat 𝕜 n} {h h₀ e D : ℝ}

def root4 (h h₀ : ℝ) := Real.sqrt (Real.sqrt (h/h₀))
def ratio (d : ℕ) (h : ℝ) := Real.sqrt d / Real.sqrt h
def alpha (e : ℝ) (d : ℕ) (h h₀ : ℝ) := e/2 * root4 h h₀ / ratio d h

/-- Ψ plus the constant αd on rank-d projections. -/
def tangent (b : Target n d) (a : ℝ) (P₀ R : Mat 𝕜 n) := error b R + a * cost R P₀

theorem tangent_eq {a : ℝ} (hP : IsRankProjection d P) (h₀ : IsRankProjection d P₀) :
    tangent b a P₀ P = error b P - a * re (trace (P * P₀)) + a * d := by
  rw [tangent,cost_eq_rank_sub_inner hP h₀]; ring

theorem root4_sq (hh : 0 ≤ h) :
    root4 h h₀ ^ 2 = Real.sqrt h / Real.sqrt h₀ := by
  rw [root4, Real.sq_sqrt (Real.sqrt_nonneg _), Real.sqrt_div hh]

theorem root4_four (hh : 0 ≤ h) (hb : 0 < h₀) : root4 h h₀ ^ 4 * h₀ = h := by
  rw [show (4 : ℕ) = 2*2 by decide, pow_mul, root4_sq hh, div_pow,
    Real.sq_sqrt hh, Real.sq_sqrt hb.le, div_mul_cancel₀ _ hb.ne']

theorem fourth_tangent {r : ℝ} (hh : 0 < h) (hb : 0 < h₀) (hr : 0 ≤ r) :
    4 * root4 h h₀ ^ 3 * h₀ * (root4 r h₀ - root4 h h₀) ≤ r - h := by
  have hx : 0 < root4 h h₀ := by unfold root4; positivity
  have hy : 0 ≤ root4 r h₀ := Real.sqrt_nonneg _
  have hn := mul_nonneg hb.le (mul_nonneg (sq_nonneg (root4 r h₀ - root4 h h₀))
    (show 0 ≤ root4 r h₀ ^ 2 + 2 * root4 r h₀ * root4 h h₀ + 3 * root4 h h₀ ^ 2 by
      positivity))
  linarith only [hn, root4_four hr hb, root4_four hh.le hb]

theorem ratio_pos (hd : 0 < d) (hh : 0 < h) : 0 < ratio d h := by unfold ratio; positivity

theorem ratio_eq (hd : 0 < d) (hh : 0 < h) :
    ratio d h ^ 2 * h = d ∧ ratio d h * h = Real.sqrt ((d : ℝ) * h) := by
  have hd' : 0 < (d : ℝ) := by exact_mod_cast hd
  rw [ratio, div_pow, Real.sq_sqrt hh.le, Real.sq_sqrt hd'.le, div_mul_cancel₀ _ hh.ne',
    Real.sqrt_mul hd'.le]
  refine ⟨rfl, ?_⟩
  have hp := Real.sqrt_pos.mpr hh
  rw [div_mul_eq_mul_div, div_eq_iff hp.ne', mul_assoc, ← sq, Real.sq_sqrt hh.le]

theorem alpha_eq (hd : 0 < d) (hh : 0 < h) (hb : 0 < h₀) :
    alpha e d h h₀ = 4 * root4 h h₀ ^ 3 * h₀ * (e/8) / Real.sqrt ((d : ℝ) * h₀) := by
  have hd' : 0 < (d : ℝ) := by exact_mod_cast hd
  have hp := Real.sqrt_pos.mpr hb
  have hs := Real.sqrt_pos.mpr hd'
  rw [alpha,ratio,Real.sqrt_mul hd'.le,pow_succ,root4_sq hh.le]
  field_simp
  simp only [Real.sq_sqrt hb.le]
  ring

theorem objective_identity (hd : 0 < d) (hh : 0 < h) (hb : 0 < h₀) :
    2*alpha e d h h₀*ratio d h + alpha e d h h₀ ^ 2/(4*h)*D*ratio d h =
      e * (root4 h h₀ + e/8 * (D/2) / Real.sqrt ((d : ℝ) * h₀)) := by
  have hd' : 0 < (d : ℝ) := by exact_mod_cast hd
  have hp := Real.sqrt_pos.mpr hb
  have hs := Real.sqrt_pos.mpr hd'
  have ht := Real.sqrt_pos.mpr hh
  rw [alpha, div_pow, mul_pow, root4_sq hh.le, ratio, Real.sqrt_mul hd'.le]
  field_simp
  simp only [Real.sq_sqrt hh.le]
  ring

theorem tangent_minimum (hd : 0 < d) (hb : 0 < error b P₀) (hh : 0 < error b P)
    (hm : ∀ R, IsRankProjection d R → objective b (b.η/8) P₀ P ≤ objective b (b.η/8) P₀ R) :
    ∀ R, IsRankProjection d R →
      tangent b (alpha b.η d (error b P) (error b P₀)) P₀ P ≤
      tangent b (alpha b.η d (error b P) (error b P₀)) P₀ R := by
  intro R hR
  have h := hm R hR
  have hx : 0 < root4 (error b P) (error b P₀) := by unfold root4; positivity
  change root4 _ _ + _ ≤ root4 _ _ + _ at h
  have ht := mul_le_mul_of_nonneg_left h
    (show 0 ≤ 4 * root4 (error b P) (error b P₀) ^ 3 * error b P₀ by positivity)
  rw [tangent,tangent,alpha_eq hd hh hb]
  simp only [div_eq_mul_inv] at ht ⊢
  linarith only [ht, fourth_tangent hh hb (error_nonneg b R)]

end
end Paulsen.Dec23
