module

public import Paulsen.Dec23.EqualLower

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

/-- Two runs of length ⌊n/2⌋. The trailing run has length 0 or 1. -/
def imbalance (n : ℕ) (ε : ℝ) (i : ℕ) : ℝ :=
  if i < n/2 then 1+ε else if i < n/2+n/2 then 1-ε else 1

theorem sum_imbalance (n : ℕ) (ε : ℝ) (f : ℝ → ℝ) :
    (∑ i : Fin n, f (imbalance n ε i)) =
      ((n/2 : ℕ) : ℝ)*(f (1+ε) + f (1-ε)) + ((n%2 : ℕ) : ℝ)*f 1 := by
  let k := n/2
  have h : n = k + k + n%2 := by unfold k; omega
  rw [Fin.sum_univ_eq_sum_range (fun i => f (imbalance n ε i))]
  conv_lhs => arg 1; rw [h]
  rw [Finset.sum_range_add, Finset.sum_range_add]
  have h₁ (i : ℕ) (hi : i ∈ Finset.range k) : imbalance n ε i = 1+ε := by
    exact if_pos (Finset.mem_range.mp hi)
  have h₂ (i : ℕ) (hi : i ∈ Finset.range k) : imbalance n ε (k+i) = 1-ε := by
    have := Finset.mem_range.mp hi
    unfold imbalance k at *
    rw [if_neg (by omega),if_pos (by omega)]
  have h₃ (i : ℕ) : imbalance n ε (k+k+i) = 1 := by
    unfold imbalance k
    rw [if_neg (by omega),if_neg (by omega)]
  rw [Finset.sum_congr rfl (fun i hi => congrArg f (h₁ i hi)),
    Finset.sum_congr rfl (fun i hi => congrArg f (h₂ i hi))]
  simp only [h₃,Finset.sum_const,Finset.card_range,nsmul_eq_mul,k,mul_add]

/-- Supporting line at 1 for the convex function in the last paragraph of §5. -/
theorem inverse_tangent {x : ℝ} (hx : 0 ≤ x) :
    (3-x)/8 ≤ 1/(1+Real.sqrt x)^2 := by
  apply (le_div_iff₀ (by positivity)).mpr
  calc
    _ = 1 - (Real.sqrt x-1)^2*(x+4*Real.sqrt x+5)/8 := by
      conv => lhs; arg 1; arg 1; arg 2; rw [← Real.sq_sqrt hx]
      conv => rhs; arg 2; arg 1; arg 2; arg 1; arg 1; rw [← Real.sq_sqrt hx]
      ring
    _ ≤ 1 := sub_le_self _ (by positivity)

theorem one_pair {ε : ℝ} (he : 0 < ε) (hu : ε ≤ 1) :
    ε^2/2 ≤ (Real.sqrt (1+ε)-1)^2 + (Real.sqrt (1-ε)-1)^2 := by
  have hp : 0 ≤ 1+ε := by positivity
  have hm := sub_nonneg.mpr hu
  have h : 1/2 ≤ 1/(1+Real.sqrt (1+ε))^2 + 1/(1+Real.sqrt (1-ε))^2 := by
    linarith only [inverse_tangent hp, inverse_tangent hm]
  have aux (x : ℝ) (hx : 0 ≤ x) :
      (Real.sqrt x-1)^2 = (x-1)^2*(1/(1+Real.sqrt x)^2) := by
    rw [← mul_div_assoc,mul_one,eq_div_iff (by positivity),← mul_pow,
      show (Real.sqrt x-1)*(1+Real.sqrt x) = x-1 by nlinarith [Real.sq_sqrt hx]]
  rw [aux _ hp,aux _ hm]
  linarith only [mul_le_mul_of_nonneg_left h (sq_nonneg ε)]

/-- The real, nonnegative one-column construction, over either scalar field. -/
def oneColumn (𝕜 : Type*) [RCLike 𝕜] (n : ℕ) (ε : ℝ) : Frame 𝕜 n 1 :=
  Matrix.of fun i _ => ((Real.sqrt (imbalance n ε i) / Real.sqrt n : ℝ) : 𝕜)

variable {ε : ℝ}

theorem imbalance_bounds (n : ℕ) (i : ℕ) (he : 0 ≤ ε) :
    1-ε ≤ imbalance n ε i ∧ imbalance n ε i ≤ 1+ε := by
  unfold imbalance
  split_ifs <;> constructor <;> linarith

theorem oneColumn_row (𝕜 : Type*) [RCLike 𝕜] (i : Fin n) (he : 0 ≤ ε) (hu : ε ≤ 1) :
    rowNormSq (oneColumn 𝕜 n ε) i = imbalance n ε i / n := by
  have hx := (sub_nonneg.mpr hu).trans (imbalance_bounds n i he).1
  simp [rowNormSq,oneColumn,div_pow,Real.sq_sqrt hx]

theorem oneColumn_parseval (𝕜 : Type*) [RCLike 𝕜] (hn : 1 < n)
    (he : 0 ≤ ε) (hu : ε ≤ 1) : IsParseval (oneColumn 𝕜 n ε) := by
  have hp : 0 < (n : ℝ) := by exact_mod_cast (show 0 < n by omega)
  have ht : (∑ i : Fin n, imbalance n ε i / n) = 1 := by
    rw [← Finset.sum_div, sum_imbalance n ε (fun x => x), div_eq_iff hp.ne']
    have hk : (n : ℝ) = (↑(n/2 : ℕ) : ℝ) + ↑(n/2 : ℕ) + ↑(n%2 : ℕ) := by
      exact_mod_cast (show n = n/2 + n/2 + n%2 by omega)
    linarith only [hk]
  apply Matrix.ext
  intro i j
  rw [Subsingleton.elim i j,Matrix.one_apply_eq,Matrix.mul_apply,← RCLike.ofReal_one (K := 𝕜)]
  refine Eq.trans ?_ (congrArg (fun x : ℝ => (x : 𝕜)) ht)
  rw [ofReal_sum]
  apply Finset.sum_congr rfl
  intro k _
  have hx := (sub_nonneg.mpr hu).trans (imbalance_bounds n k he).1
  simp only [oneColumn,conjTranspose_apply,Matrix.of_apply,star_def,conj_ofReal,
    ← sq,← ofReal_pow,div_pow,Real.sq_sqrt hx,Real.sq_sqrt (Nat.cast_nonneg n)]

theorem oneColumn_near (𝕜 : Type*) [RCLike 𝕜] (n : ℕ) (he : 0 ≤ ε) (hu : ε ≤ 1) :
    IsNearlyEqualNorm ε (oneColumn 𝕜 n ε) := by
  intro i
  rw [oneColumn_row 𝕜 i he hu,Nat.cast_one,← mul_div_assoc,← mul_div_assoc,mul_one,mul_one]
  exact ⟨div_le_div_of_nonneg_right (imbalance_bounds n i he).1 (by positivity),
    div_le_div_of_nonneg_right (imbalance_bounds n i he).2 (by positivity)⟩

/-- The all-positive constant vector attains the minimum even against arbitrary phases. -/
theorem oneColumn_min (𝕜 : Type*) [RCLike 𝕜] (hn : 1 < n) (ε : ℝ) :
    F (oneColumn 𝕜 n ε) = sqDist (oneColumn 𝕜 n ε) (oneColumn 𝕜 n 0) := by
  have hW := oneColumn_parseval 𝕜 hn le_rfl zero_le_one
  have hw (i : Fin n) : rowNormSq (oneColumn 𝕜 n 0) i = flat n 1 i := by
    rw [oneColumn_row 𝕜 i le_rfl zero_le_one]
    simp [imbalance,flat]
  obtain ⟨Y,_,hy,hmin⟩ := frameMin_attained (oneColumn 𝕜 n ε) ⟨_,hW,hw⟩
  unfold F
  refine le_antisymm (frameMin_le _ hW hw) ?_
  rw [← hmin]
  apply Finset.sum_le_sum
  intro i _
  simp only [Fin.sum_univ_one]
  have hnY : ‖Y i 0‖ = ‖oneColumn 𝕜 n 0 i 0‖ := by
    have hs := (hy i).trans (hw i).symm
    simp only [rowNormSq,Fin.sum_univ_one] at hs
    nlinarith [norm_nonneg (Y i 0),norm_nonneg (oneColumn 𝕜 n 0 i 0)]
  have h := abs_norm_sub_norm_le (oneColumn 𝕜 n ε i 0) (Y i 0)
  rw [hnY] at h
  apply pow_le_pow_left₀ (norm_nonneg _) _ 2
  refine le_trans (le_of_eq ?_) h
  simp only [oneColumn,Matrix.of_apply,← ofReal_sub,norm_ofReal]
  rw [abs_of_nonneg (show 0 ≤ Real.sqrt (imbalance n ε i) / Real.sqrt n by positivity),
    abs_of_nonneg (show 0 ≤ Real.sqrt (imbalance n 0 i) / Real.sqrt n by positivity)]

theorem oneColumn_exact (𝕜 : Type*) [RCLike 𝕜] (hn : 1 < n) (ε : ℝ) :
    F (oneColumn 𝕜 n ε) = (↑(n/2 : ℕ) : ℝ)/n *
      ((Real.sqrt (1+ε)-1)^2 + (1-Real.sqrt (1-ε))^2) := by
  rw [oneColumn_min 𝕜 hn,sqDist]
  have h (i : Fin n) : imbalance n 0 i = 1 := by simp [imbalance]
  simp only [Fin.sum_univ_one,oneColumn,Matrix.of_apply,h,Real.sqrt_one,
    ← ofReal_sub,norm_ofReal,sq_abs,← sub_div,div_pow,Real.sq_sqrt (Nat.cast_nonneg n)]
  rw [← Finset.sum_div,sum_imbalance n ε (fun x => (Real.sqrt x-1)^2),Real.sqrt_one]
  ring

theorem oneColumn_lower (𝕜 : Type*) [RCLike 𝕜] (hn : 1 < n)
    (he : 0 < ε) (hu : ε ≤ 1) : ε^2/6 ≤ F (oneColumn 𝕜 n ε) := by
  have hp : 0 < (n : ℝ) := by exact_mod_cast (show 0 < n by omega)
  have hk : (1:ℝ)/3 ≤ (↑(n/2 : ℕ) : ℝ)/n := by
    apply (le_div_iff₀ hp).mpr
    have h : (n : ℝ) ≤ 3*↑(n/2 : ℕ) := by exact_mod_cast (show n ≤ 3*(n/2) by omega)
    linarith
  rw [oneColumn_exact 𝕜 hn,sub_sq_comm 1]
  exact le_trans (by ring_nf; exact le_rfl)
    (mul_le_mul hk (one_pair he hu) (by positivity) (by positivity))

/-- The three alternatives of Theorem 1.3 at one and the same witness. -/
theorem equal_lower_all (𝕜 : Type*) [RCLike 𝕜] (hd : 0 < d) (hn : d < n)
    (he : 0 < ε) (hu : ε ≤ 1) :
    ∃ U : Frame 𝕜 n d, IsParseval U ∧ IsNearlyEqualNorm ε U ∧
      (1 < d.gcd n → min (ε*d) ((n : ℝ)-d) / 6 ≤ F U) ∧
      (d.gcd n = 1 → 2 ≤ d → min (n*ε^2*d) (min (ε*d) ((n : ℝ)-d)) / 96 ≤ F U) ∧
      (d = 1 → ε^2/6 ≤ F U) := by
  by_cases h : d = 1
  · subst d
    exact ⟨_,oneColumn_parseval 𝕜 hn he.le hu,oneColumn_near 𝕜 n he.le hu,
      by simp, by simp,fun _ => oneColumn_lower 𝕜 hn he hu⟩
  obtain ⟨U,hU,hr,hg,hc⟩ := equal_lower 𝕜 (by omega : 2 ≤ d) hn he hu
  exact ⟨U,hU,hr,hg,fun hg _ => hc hg,fun h' => (h h').elim⟩

end
end Paulsen.Dec23
