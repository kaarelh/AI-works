module

public import Paulsen.Dec23.Sharpness
public import Paulsen.Dec23.GcdChoice

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

/-- Rationalization in §5, with no cancellation at Δ = 0. -/
theorem obstruction_quotient {r Δ : ℝ} (hr : 0 ≤ r) (ht : 0 < Δ) :
    obstruction r Δ = Δ^2 / (2*(Real.sqrt (r+Δ) + Real.sqrt r)^2) := by
  have hp := add_pos_of_nonneg_of_pos hr ht
  have he : (Real.sqrt (r+Δ) - Real.sqrt r)*(Real.sqrt (r+Δ) + Real.sqrt r) = Δ := by
    linarith only [Real.sq_sqrt hp.le,Real.sq_sqrt hr]
  rw [eq_div_iff (by positivity),obstruction]
  calc
    _ = ((Real.sqrt (r+Δ) - Real.sqrt r)*(Real.sqrt (r+Δ) + Real.sqrt r))^2 := by ring
    _ = _ := by rw [he]

theorem obstruction_antitone {r b Δ : ℝ} (hr : 0 ≤ r) (hb : r ≤ b) (ht : 0 < Δ) :
    obstruction b Δ ≤ obstruction r Δ := by
  rw [obstruction_quotient (hr.trans hb) ht,obstruction_quotient hr ht]
  exact div_le_div_of_nonneg_left (sq_nonneg _) (by positivity)
    (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (by positivity)
      (add_le_add (Real.sqrt_le_sqrt (by linarith only [hb] : r+Δ ≤ b+Δ))
        (Real.sqrt_le_sqrt hb)) 2) (by norm_num))

/-- The max bound on d/n + Δ and the intermediate minimum in §5. -/
theorem coprime_intermediate {n d Δ : ℝ} (hd : 0 < d) (hn : 0 < n) (ht : 0 < Δ) :
    min (3*Δ) (n/d*(3*Δ)^2) / 96 ≤ obstruction (d/n) Δ := by
  let m := min (3*Δ) (n/d*(3*Δ)^2)
  have hm : 0 ≤ m := by unfold m; positivity
  have hmax : d/n + Δ ≤ 4/3 * max (d/n) (3*Δ) := by
    linarith only [le_max_left (d/n) (3*Δ),le_max_right (d/n) (3*Δ)]
  have hmul : m * max (d/n) (3*Δ) ≤ (3*Δ)^2 := by
    rcases le_total (d/n) (3*Δ) with h|h
    · rw [max_eq_right h,sq (3*Δ)]
      exact mul_le_mul_of_nonneg_right (min_le_left _ _) (by positivity)
    · rw [max_eq_left h]
      refine (mul_le_mul_of_nonneg_right (min_le_right _ _) (div_pos hd hn).le).trans_eq ?_
      field_simp
  apply le_trans _ (obstruction_rational (div_pos hd hn).le ht)
  change m / 96 ≤ _
  apply (le_div_iff₀ (by positivity)).mpr
  linarith only [mul_le_mul_of_nonneg_left hmax hm,hmul]

theorem coprime_numeric {n d ε r Δ : ℝ} (hd : 0 < d) (hn : 0 < n) (he : 0 < ε)
    (hgap : d/n ≤ n-d) (hr : 0 ≤ r) (hu : r < d/n)
    (hΔ : min (ε*d) (n-d) / 3 ≤ Δ) :
    min (n*ε^2*d) (min (ε*d) (n-d)) / 96 ≤ obstruction r Δ := by
  have hk : 0 < min (ε*d) (n-d) := lt_min (mul_pos he hd) ((div_pos hd hn).trans_le hgap)
  have ht := (div_pos hk (by norm_num : (0:ℝ) < 3)).trans_le hΔ
  have hmin : min (ε*d) (n-d) ≤ 3*Δ := by linarith only [hΔ]
  apply le_trans _ ((coprime_intermediate hd hn ht).trans (obstruction_antitone hr hu.le ht))
  apply div_le_div_of_nonneg_right _ (by norm_num)
  refine le_min ((min_le_right _ _).trans hmin) ?_
  apply le_trans _ (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hk.le hmin 2) (div_pos hn hd).le)
  rcases le_total (ε*d) (n-d) with h|h
  · rw [min_eq_left h]
    exact (min_le_left _ _).trans_eq (by field_simp)
  · rw [min_eq_right h]
    apply le_trans (min_le_right _ _)
    have hd' := (div_le_iff₀ hn).mp hgap
    have hg := (div_pos hd hn).trans_le hgap
    field_simp
    linarith only [hd']

/-- Exact transfer formula for n₁ = |S| in the equal-norm case. -/
theorem flat_delta (S : Finset (Fin n)) (d : ℕ) (hn : 0 < n) (ε : ℝ) :
    transfer d (flat n d) S ε =
      min (((n : ℝ)-S.card)*ε*d) (min ((S.card : ℝ)*ε*d) (S.card*((n : ℝ)-d))) / n := by
  have hp : 0 < (n : ℝ) := by exact_mod_cast hn
  simp only [transfer,flat,Finset.sum_const,nsmul_eq_mul]
  rw [mul_min_of_nonneg _ _ (Nat.cast_nonneg _),← min_div_div_right hp.le,
    ← min_div_div_right hp.le]
  congr 1
  · field_simp
  · congr 1 <;> field_simp

theorem flat_transfer (S : Finset (Fin n)) (hd : 2 ≤ d) (hn : d < n)
    (hl : n ≤ 3*S.card) (hu : 3*S.card ≤ 2*n) {ε : ℝ} (he : 0 < ε) :
    min (ε*d) ((n : ℝ)-d) / 3 ≤ transfer d (flat n d) S ε := by
  have hp : 0 < (d : ℝ) := by exact_mod_cast (show 0 < d by omega)
  have hq : (d : ℝ) < n := by exact_mod_cast hn
  have hnp := hp.trans hq
  have hl' : (n : ℝ) ≤ 3*(S.card : ℝ) := by exact_mod_cast hl
  have hu' : 3*(S.card : ℝ) ≤ 2*(n : ℝ) := by exact_mod_cast hu
  rw [flat_delta S d (by omega),le_div_iff₀ hnp]
  have h₁ := mul_le_mul_of_nonneg_right (min_le_left (ε*d) ((n : ℝ)-d)) hnp.le
  have h₂ := mul_le_mul_of_nonneg_right (min_le_right (ε*d) ((n : ℝ)-d)) hnp.le
  refine le_min ?_ (le_min ?_ ?_)
  · linarith only [h₁,mul_le_mul_of_nonneg_right hu' (mul_pos he hp).le]
  · linarith only [h₁,mul_le_mul_of_nonneg_right hl' (mul_pos he hp).le]
  · linarith only [h₂,mul_le_mul_of_nonneg_right hl' (sub_nonneg.mpr hq.le)]

theorem equal_lower (𝕜 : Type*) [RCLike 𝕜] (hd : 2 ≤ d) (hn : d < n)
    {ε : ℝ} (he : 0 < ε) (he' : ε ≤ 1) :
    ∃ U : Frame 𝕜 n d, IsParseval U ∧ IsNearlyEqualNorm ε U ∧
      (1 < d.gcd n → min (ε*d) ((n : ℝ)-d) / 6 ≤ F U) ∧
      (d.gcd n = 1 → min (n*ε^2*d) (min (ε*d) ((n : ℝ)-d)) / 96 ≤ F U) := by
  have hp : 0 < (d : ℝ) := by exact_mod_cast (show 0 < d by omega)
  have hq : (d : ℝ) < n := by exact_mod_cast hn
  have hnp := hp.trans hq
  have hgap : (d : ℝ)/n ≤ (n : ℝ)-d := by
    have h : (d : ℝ)+1 ≤ n := by exact_mod_cast hn
    linarith only [h,(div_lt_one hnp).mpr hq]
  obtain ⟨S,_,hk⟩ := Finset.le_card_iff_exists_subset_card.mp
    (show topSize d n ≤ (Finset.univ : Finset (Fin n)).card by
      rw [Finset.card_univ,Fintype.card_fin]; have := (size_bounds hd hn).2; omega)
  obtain ⟨hl,hu'⟩ := size_bounds hd hn
  rw [← hk] at hl hu'
  have ht := flat_transfer S hd hn hl hu' he
  obtain ⟨U,hU,hr,h,hb⟩ := prescribed_lower 𝕜
    (fun i => show 0 ≤ flat n d i by unfold flat; positivity)
    (fun _ => (div_lt_one hnp).mpr hq) (flat_sum (by omega) hn.le) he he' S
  have heq : (∑ i ∈ S, flat n d i) = (topSize d n : ℝ) * ((d : ℝ)/n) := by
    simp [flat,hk]
  rw [heq] at h hb
  obtain ⟨_,hu,h₀,h₁⟩ := fractional_part hd hn
  refine ⟨U,hU,hr,?_,?_⟩
  · intro hg
    unfold F
    exact le_trans (by linarith only [ht]) (hb (h₀ hg))
  · intro hg
    exact (coprime_numeric hp hnp he hgap (h₁ hg).le hu ht).trans h

end
end Paulsen.Dec23
