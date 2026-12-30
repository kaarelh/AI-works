module

public import Paulsen.Dec23.GradientBound
public import Paulsen.Dec23.Minima
public import Paulsen.Dec23.PsiMean
public import Paulsen.Dec23.LinearTerm
public import Paulsen.Dec23.Overlap
public import Paulsen.Dec23.Contradiction

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P P₀ : Mat 𝕜 n}

theorem SamplingData.average_formula (S : SamplingData b P) :
    expectedVariation b P =
      2 * (linearMean b P + overlapRaw b P / (excessMass b P * deficitMass b P)) := by
  have ha := S.excess_pos
  have hb := S.deficit_pos
  rw [expectedVariation, S.pairSum_variation, linearMean, overlapRaw]
  simp only [mul_sub, Finset.sum_sub_distrib,
    mul_left_comm (weight b P _) (excessMass b P),mul_left_comm (weight b P _) (deficitMass b P),
    ← Finset.mul_sum]
  field_simp

theorem minimizing_error_zero (hd : 0 < d) (ht : ∀ i, 0 < b i)
    (h₀ : IsRankProjection d P₀) (hP : IsRankProjection d P)
    (hb : 0 < error b P₀)
    (hm : ∀ R, IsRankProjection d R → objective b (b.η/8) P₀ P ≤ objective b (b.η/8) P₀ R) :
    error b P = 0 := by
  by_contra hn
  have hh := lt_of_le_of_ne (error_nonneg b P) (Ne.symm hn)
  have htang := tangent_minimum hd hb hh hm
  have hp := minimizer_diagonal_pos ht hd b.d_le hP h₀ htang
  have S : SamplingData b P := ⟨hd,hP,hp,hh⟩
  let a := alpha b.η d (error b P) (error b P₀)
  let q := ratio d (error b P)
  have hq : 0 < q := ratio_pos hd hh
  have he := b.pos
  have ha : 0 < a := by unfold a alpha root4; exact div_pos (by positivity) hq
  have hobj : 2*a*q + a^2/(4*error b P)*sqDist P P₀*q ≤ b.η := by
    have h := hm P₀ h₀
    rw [objective_self _ _ _ hb.ne'] at h
    exact (objective_identity hd hh hb).trans_le (mul_le_of_le_one_right he.le h)
  have hu : a*q ≤ b.η/2 := by
    have hc := sqDist_nonneg P P₀
    linarith only [hobj, show 0 ≤ a^2/(4*error b P)*sqDist P P₀*q by positivity]
  have hg := gradient_bound b.d_le hP h₀ hp htang
  have hr := ratio_eq hd hh
  have h2 := S.normalizing_squares
  rw [← hr.2] at h2
  have heq : 1 ≤ q * spread b P := by
    have h := S.sampling_bounds.2.trans S.sampling_bounds.1
    refine le_trans (le_of_eq ?_) (mul_le_mul_of_nonneg_left h hq.le)
    have hd' : 0 < (d:ℝ) := by exact_mod_cast hd
    unfold q ratio
    rw [Real.sqrt_div hh.le]
    field_simp
  have hneg := contradiction_scalar S.excess_pos S.deficit_pos hh S.spread_pos hq he b.le ha
    (gradient_nonneg b P) h2 heq S.spread_bounds.1 S.spread_bounds.2 hr.1 hu hg
    S.linear_bound S.overlap_bound hobj
  have hupp := S.psi_upper h₀ ha
  rw [S.average_formula] at hupp
  have hpsi : psiMean b P P₀ a < 0 := by linarith only [hupp,hneg]
  exact hpsi.not_ge (S.psi_nonneg h₀ htang)

theorem positive_projection_bound (b : Target n d) (hd : 0 < d) (ht : ∀ i, 0 < b i)
    (P₀ : Mat 𝕜 n) (h₀ : IsRankProjection d P₀) :
    ∃ R : Mat 𝕜 n, IsRankProjection d R ∧ (∀ i, p R i = b i) ∧
      sqDist R P₀ ≤ 16 / b.η * Real.sqrt ((d : ℝ) * error b P₀) := by
  rcases (error_nonneg b P₀).eq_or_lt with hz|hb
  · exact ⟨P₀,h₀,(b.error_zero h₀).mp hz.symm, by simp [← hz]⟩
  obtain ⟨P,hP,hm⟩ := exists_minimizer b h₀ (b.η/8)
  refine ⟨P,hP,(b.error_zero hP).mp (minimizing_error_zero hd ht h₀ hP hb hm),?_⟩
  have he := b.pos
  have h := hm P₀ h₀
  rw [objective_self _ _ _ hb.ne'] at h
  have hdist := minimizer_distance_bound hd (by positivity) hb h
  rwa [show 2/(b.η/8) = 16/b.η by ring] at hdist

end
end Paulsen.Dec23
