module

public import Paulsen.Dec23.Sharpness
public import Paulsen.Dec23.GcdChoice

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

theorem capped_min {n d ε : ℝ} (hd : 0 < d) (hn : 0 < n) (he : 0 < ε)
    (hgap : d/n ≤ n-d) :
    let k := min (ε*d) (n-d)
    min (n*k^2/d) k = min (n*ε^2*d) k := by
  dsimp only
  rcases le_total (ε*d) (n-d) with h|h
  · rw [min_eq_left h]
    congr 1
    field_simp
  rw [min_eq_right h]
  have h₀ : 0 ≤ n-d := (div_nonneg hd.le hn.le).trans hgap
  have ha : n-d ≤ n*(n-d)^2/d := by
    apply (le_div_iff₀ hd).mpr
    linarith only [mul_le_mul_of_nonneg_left ((div_le_iff₀ hn).mp hgap) h₀]
  have hb : n-d ≤ n*ε^2*d := by
    have hc := (div_le_iff₀ hn).mp (hgap.trans h)
    have hne : 1 ≤ n*ε := by
      apply le_of_mul_le_mul_right _ hd
      linarith only [hc]
    linarith only [h,mul_le_mul_of_nonneg_right hne (mul_pos he hd).le]
  rw [min_eq_right ha,min_eq_right hb]

theorem coprime_numeric {n d ε b : ℝ} (hd : 0 < d) (hn : 0 < n) (he : 0 < ε)
    (hgap : d/n ≤ n-d) (hb : 0 ≤ b) (hu : b < d/n) :
    min (n*ε^2*d) (min (ε*d) (n-d)) / 96 ≤ obstruction b (min (ε*d) (n-d)/3) := by
  let k := min (ε*d) (n-d)
  have hk : 0 < k := lt_min (mul_pos he hd) ((div_pos hd hn).trans_le hgap)
  have ht : 0 < k/3 := by positivity
  have hc : min (n*k^2/d) k = min (n*ε^2*d) k := capped_min hd hn he hgap
  change min (n*ε^2*d) k / 96 ≤ obstruction b (k/3)
  rw [← hc]
  apply le_trans _ (obstruction_rational hb ht)
  let m := min (n*k^2/d) k
  have hm : 0 ≤ m := le_min (by positivity) hk.le
  have h₁ : m*b ≤ k^2 := by
    have hm' : m*d ≤ n*k^2 := (le_div_iff₀ hd).mp (min_le_left _ _)
    apply le_of_mul_le_mul_right _ hn
    linarith only [hm',mul_le_mul_of_nonneg_left ((lt_div_iff₀ hn).mp hu).le hm]
  have h₂ : m*k ≤ k^2 := by
    rw [sq]; exact mul_le_mul_of_nonneg_right (min_le_right _ _) hk.le
  apply (le_div_iff₀ (by positivity : 0 < 8*(b+k/3))).mpr
  change m/96 * _ ≤ _
  linarith only [h₁,h₂]

theorem flat_transfer (S : Finset (Fin n)) (hd : 2 ≤ d) (hn : d < n)
    (hk : S.card = topSize d n) {ε : ℝ} (he : 0 < ε) :
    0 < (∑ i ∈ S, flat n d i) ∧ (∑ i ∈ S, flat n d i) < (d : ℝ) ∧
    min (ε*d) ((n : ℝ)-d) / 3 ≤ transfer d (flat n d) S ε := by
  have hp : 0 < (d : ℝ) := by exact_mod_cast (show 0 < d by omega)
  have hq : (d : ℝ) < n := by exact_mod_cast hn
  have hnp := hp.trans hq
  obtain ⟨hl,hu⟩ := size_bounds hd hn
  have hl' : (n : ℝ) ≤ 3*(S.card : ℝ) := by rw [hk]; exact_mod_cast hl
  have hu' : 3*(S.card : ℝ) ≤ 2*(n : ℝ) := by rw [hk]; exact_mod_cast hu
  have hx : (d : ℝ) ≤ 3*((S.card : ℝ)*(d/n : ℝ)) := by
    have h := mul_le_mul_of_nonneg_right hl' (div_pos hp hnp).le
    rw [mul_div_cancel₀ _ hnp.ne'] at h
    linarith only [h]
  have hy : 3*((S.card : ℝ)*(d/n : ℝ)) ≤ 2*d := by
    have h := mul_le_mul_of_nonneg_right hu' (div_pos hp hnp).le
    rw [mul_assoc 2,mul_div_cancel₀ _ hnp.ne'] at h
    linarith only [h]
  simp only [transfer,flat,Finset.sum_const,nsmul_eq_mul]
  refine ⟨by linarith,by linarith,le_min ?_ ?_⟩
  · linarith only [min_le_left (ε*d) ((n : ℝ)-d),mul_le_mul_of_nonneg_left hy he.le]
  · rw [mul_min_of_nonneg _ _ (Nat.cast_nonneg _)]
    apply le_min
    · linarith only [min_le_left (ε*d) ((n : ℝ)-d),mul_le_mul_of_nonneg_left hx he.le]
    · have h := mul_le_mul_of_nonneg_right hl' (sub_nonneg.mpr ((div_lt_one hnp).mpr hq).le)
      rw [mul_sub,mul_one,mul_div_cancel₀ _ hnp.ne'] at h
      linarith only [min_le_right (ε*d) ((n : ℝ)-d),h]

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
  obtain ⟨hz,hz',ht⟩ := flat_transfer S hd hn hk he
  obtain ⟨U,hU,hr,h,_⟩ := prescribed_lower 𝕜
    (fun i => show 0 ≤ flat n d i by unfold flat; positivity)
    (fun _ => (div_lt_one hnp).mpr hq) (flat_sum (by omega) hn.le) he he' hz hz'
  have ht₀ : 0 ≤ min (ε*d) ((n : ℝ)-d) / 3 :=
    div_nonneg (le_min (mul_pos he hp).le (sub_nonneg.mpr hq.le)) (by norm_num)
  have hb := (obstruction_mono ht₀ ht).trans h
  have heq : (∑ i ∈ S, flat n d i) = (topSize d n : ℝ) * ((d : ℝ)/n) := by
    simp [flat,hk]
  rw [heq] at hb
  obtain ⟨_,hu,h₀,h₁⟩ := fractional_part hd hn
  refine ⟨U,hU,hr,?_,?_⟩
  · intro hg
    rw [h₀ hg,obstruction,Real.sqrt_zero,sub_zero,zero_add,Real.sq_sqrt ht₀] at hb
    unfold F
    linarith only [hb]
  · intro hg
    exact (coprime_numeric hp hnp he hgap (h₁ hg).le hu).trans hb

end
end Paulsen.Dec23
