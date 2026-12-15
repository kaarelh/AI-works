import NeuralGeneralization.NeuralRadialSpectrum
import NeuralGeneralization.RecheckParityPosterior
import NeuralGeneralization.RecheckParityMoment

/-!
# Adaptive spectral estimates at the exact odd cutoff

Only the failed next threshold enters through the bound on the sample size.
The comparison of the two endpoint eigenvalues uses one uniform bound at each
endpoint, so no depth-dependent constant is raised to the band width.
-/

noncomputable section
namespace NeuralGeneralization.AdaptiveCutoff
open NeuralRadialSpectrum

def tailTrace (d k r : ℕ) : ℝ :=
  walshSpectralTail (arcsineProfile d (k+1)) (r+1)

def tailMoment (d k r : ℕ) : ℝ :=
  ∑ S ∈ Finset.univ.filter (fun S : Finset (Fin d) => r+1 ≤ S.card),
    walshCoefficients (arcsineProfile d (k+1)) S ^ 2

def nextWeight (d k r : ℕ) : ℝ := levelWeight d (k+1) (r+1)

lemma tailTrace_antitone {d k r u : ℕ} (hru : r ≤ u) :
    tailTrace d k u ≤ tailTrace d k r := by
  unfold tailTrace walshSpectralTail
  exact Finset.sum_le_sum_of_subset_of_nonneg
    (Finset.monotone_filter_right _ (fun _ _ h => (Nat.succ_le_succ hru).trans h))
    (fun _ _ _ => arcsineProfile_coefficient_nonneg _ _ _)

lemma tailTrace_pos {d k r : ℕ} (hr : Odd r) (hd : 8*r ≤ d+1) :
    0 < tailTrace d k r := by
  obtain ⟨t, ht, h⟩ := iteratedArcsine_trace_bounds_odd_cutoff k
  have hr0 : 0 < r := hr.pos
  exact (show 0 < t * (r:ℝ)^(-(1/(2:ℝ)^(k+1))) by positivity).trans_le (h d r hr hd).1

private lemma paired_choose_dominates {d : ℕ} (S : Finset (Fin d)) :
    d.choose S.card ≤ (d+1).choose (pairedWalshDegree S) := by
  unfold pairedWalshDegree
  split_ifs
  · rw [Nat.choose_succ_succ']
    omega
  · exact Nat.choose_le_choose _ (Nat.le_succ d)

/-- Each omitted reduced level in the band has mass at most
a constant times r^(-β)/r. -/
private lemma reduced_band_level_upper (k : ℕ) :
    ∃ U : ℝ, 0 < U ∧ ∀ d r j : ℕ, 0 < r → r < j → 64*j ≤ d →
      (d.choose j : ℝ) * levelWeight d (k+1) j ≤
        U * (r : ℝ)^(-(1/(2 : ℝ)^(k+1))) / r := by
  obtain ⟨_, U, _, hU, hlevel⟩ := iteratedArcsine_paired_level_bounds k
  refine ⟨U, hU, ?_⟩
  intro d r j hr hj hd
  let β := 1/(2 : ℝ)^(k+1)
  let S := degreeSet d j
  have hS : S.card = j := degreeSet_card (by omega)
  have hp : j ≤ pairedWalshDegree S ∧ pairedWalshDegree S ≤ j+1 := by
    unfold pairedWalshDegree
    rw [hS]
    split_ifs <;> omega
  have hc : (d.choose j : ℝ) ≤ (d+1).choose (pairedWalshDegree S) := by
    have h := paired_choose_dominates S
    rw [hS] at h
    exact_mod_cast h
  have hr0 : (0 : ℝ) < r := by exact_mod_cast hr
  have hpow : (r : ℝ)^(1+β) ≤ (pairedWalshDegree S : ℝ)^(1+β) :=
    Real.rpow_le_rpow hr0.le (by exact_mod_cast (show r ≤ pairedWalshDegree S by omega))
      (by dsimp [β]; positivity)
  have hcoeff : 0 ≤ levelWeight d (k+1) j := levelWeight_nonneg _ _ _
  have hu : (r : ℝ)^(1+β) * (d.choose j : ℝ) * levelWeight d (k+1) j ≤ U := by
    apply le_trans _ (hlevel d S (by omega)).2
    exact mul_le_mul_of_nonneg_right (mul_le_mul hpow hc (by positivity) (by positivity)) hcoeff
  rw [Real.rpow_add hr0, Real.rpow_one] at hu
  change _ ≤ U * (r : ℝ)^(-β) / r
  rw [Real.rpow_neg hr0.le, ← div_eq_mul_inv, div_div]
  apply (le_div_iff₀ (by positivity : 0 < (r : ℝ)^β * r)).mpr
  exact le_trans (le_of_eq (by ring)) hu

private lemma tailTrace_difference (d k r u : ℕ) (hru : r ≤ u) (hd : u ≤ d) (B : ℝ)
    (hB : ∀ j, r < j → j ≤ u → (d.choose j : ℝ) * levelWeight d (k+1) j ≤ B) :
    tailTrace d k r - tailTrace d k u ≤ (↑(u-r) : ℝ) * B := by
  unfold tailTrace
  rw [spectral_tail_degree_sum, spectral_tail_degree_sum, ← Finset.sum_sub_distrib]
  calc
    _ ≤ ∑ j ∈ Finset.range (d+1), if j ∈ Finset.Ioc r u then B else 0 := by
      apply Finset.sum_le_sum
      intro j _
      by_cases hj : j ≤ r
      · rw [if_neg (by omega), if_neg (by omega), if_neg (by simp; omega)]
        simp
      by_cases hu : j ≤ u
      · rw [if_pos (by omega), if_neg (by omega), if_pos (Finset.mem_Ioc.mpr ⟨by omega, hu⟩)]
        simpa using hB j (by omega) hu
      · rw [if_pos (by omega), if_pos (by omega), if_neg (by simp; omega)]
        simp
    _ = _ := by
      rw [← Finset.sum_filter]
      have he : (Finset.range (d+1)).filter (fun j => j ∈ Finset.Ioc r u) = Finset.Ioc r u := by
        ext j
        simp only [Finset.mem_filter, Finset.mem_range, Finset.mem_Ioc]
        omega
      rw [he, Finset.sum_const, Nat.card_Ioc, nsmul_eq_mul]

/-- The trace loss relative to the trace at r is controlled by the
relative width of the band, uniformly throughout the cutoff range. -/
theorem trace_band_ratio (k : ℕ) :
    ∃ C : ℝ, 0 < C ∧ ∀ d r u : ℕ, Odd r → r ≤ u → 64*u ≤ d →
      |tailTrace d k u / tailTrace d k r - 1| ≤ C * ((↑(u-r) : ℝ) / r) := by
  obtain ⟨U, hU, hupp⟩ := reduced_band_level_upper k
  obtain ⟨t, ht, hlow⟩ := iteratedArcsine_trace_bounds_odd_cutoff k
  refine ⟨U/t, by positivity, ?_⟩
  intro d r u hr hru hd
  let T := (r:ℝ)^(-(1/(2:ℝ)^(k+1)))
  have hr0 : 0 < r := hr.pos
  have hT : 0 < T := by dsimp [T]; positivity
  have hτ : 0 < tailTrace d k r := tailTrace_pos hr (by omega)
  have hlo : t*T ≤ tailTrace d k r := (hlow d r hr (by omega)).1
  have hh := tailTrace_difference d k r u hru (by omega) (U*T/r)
    (fun j hj hju => hupp d r j hr0 hj (by omega))
  rw [abs_sub_comm, abs_of_nonneg (sub_nonneg.mpr ((div_le_one hτ).mpr
    (tailTrace_antitone hru))), ← div_self hτ.ne', ← sub_div]
  calc
    _ ≤ (↑(u-r) : ℝ) * (U*T/r) / (t*T) :=
      (div_le_div_of_nonneg_right hh hτ.le).trans
        (div_le_div_of_nonneg_left (by positivity) (by positivity) hlo)
    _ = _ := by field_simp

/-- The second moment divided by the square of the trace gains two
powers of r in addition to the binomial denominator. -/
private theorem moment_trace_ratio (k : ℕ) :
    ∃ C : ℝ, 0 < C ∧ ∀ d r : ℕ, Odd r → 8*r ≤ d+1 →
      tailMoment d k r / tailTrace d k r ^ 2 ≤
        C / ((r:ℝ)^2 * ((d+1).choose (r+2):ℝ)) := by
  obtain ⟨U, hU, hupp⟩ := iteratedArcsine_second_moment_odd_eighth k
  obtain ⟨t, ht, hlow⟩ := iteratedArcsine_trace_bounds_odd_cutoff k
  refine ⟨U/t^2, by positivity, ?_⟩
  intro d r hr hd
  have hr0 : 0 < r := hr.pos
  let β := 1 / (2 : ℝ)^(k+1)
  let T := (r : ℝ)^(-β)
  let K := ((d+1).choose (r+2):ℝ)
  have hK : 0 < K := by dsimp [K]; exact_mod_cast Nat.choose_pos (show r+2 ≤ d+1 by omega)
  have hT : 0 < T := by dsimp [T]; positivity
  have hlo : t*T ≤ tailTrace d k r := (hlow d r hr hd).1
  have hm : tailMoment d k r ≤ U * ((r : ℝ)⁻¹^2 * T^2) / K := by
    have he : (r : ℝ)^(-2-2/(2 : ℝ)^(k+1)) = (r : ℝ)⁻¹^2 * T^2 := by
      have hrR : 0 < (r : ℝ) := by positivity
      dsimp [T]
      rw [show -2-2/(2 : ℝ)^(k+1) = -(2:ℝ) + (-β)*2 by dsimp [β]; ring,
        Real.rpow_add hrR, Real.rpow_neg hrR.le, Real.rpow_mul hrR.le]
      norm_num
    rw [← he]
    exact hupp d r hr hd
  calc
    _ ≤ (U * ((r : ℝ)⁻¹^2 * T^2) / K) / (t*T)^2 := by
      apply (div_le_div_of_nonneg_right hm (sq_nonneg _)).trans
      apply div_le_div_of_nonneg_left (by positivity) (by positivity)
      exact pow_le_pow_left₀ (by positivity) hlo 2
    _ = U/t^2 / ((r : ℝ)^2 * K) := by field_simp

private lemma sampled_weight_of_growth {d k n r u : ℕ} {A H C : ℝ}
    (hA : 0 < A) (hH : 0 < H) (hC : 0 < C)
    (hr : Odd r) (hu : Odd u) (hru : r ≤ u) (hd : 64*u ≤ d)
    (hn : (n:ℝ) ≤ 10*A*H*r*((d+1).choose (r+2):ℝ))
    (heig : nextWeight d k u / tailTrace d k u ≤
      C / ((u:ℝ)*((d+1).choose (u+2):ℝ))) :
    (n:ℝ) * nextWeight d k u / tailTrace d k r ≤
      (10*C)*A*H / (2:ℝ)^(u-r) := by
  have hr0 : 0 < r := hr.pos
  have hu0 : 0 < u := hu.pos
  have hK : 0 < ((d+1).choose (r+2):ℝ) :=
    Nat.cast_pos.mpr (Nat.choose_pos (by omega))
  have hτ : 0 < tailTrace d k u := tailTrace_pos hu (by omega)
  have hratio := div_le_div_of_nonneg_left (show 0 ≤ nextWeight d k u from levelWeight_nonneg _ _ _)
    hτ (tailTrace_antitone hru)
  have hK' : (2:ℝ)^(u-r)*((d+1).choose (r+2):ℝ) ≤ (d+1).choose (u+2) := by
    have hh := BinomialGeometry.choose_growth (D:=d+1) (k:=r+2) (j:=u+2) (B:=u+2)
      (by omega) le_rfl (by omega)
    rw [show u+2-(r+2)=u-r by omega] at hh
    exact_mod_cast hh
  have hden : (r:ℝ)*((2:ℝ)^(u-r)*((d+1).choose (r+2):ℝ)) ≤
      (u:ℝ)*((d+1).choose (u+2):ℝ) :=
    mul_le_mul (by exact_mod_cast hru) hK' (by positivity) (by positivity)
  rw [mul_div_assoc]
  calc
    _ ≤ (10*A*H*r*((d+1).choose (r+2):ℝ)) *
        (C / ((r:ℝ)*((2:ℝ)^(u-r)*((d+1).choose (r+2):ℝ)))) := by
      have hh := (hratio.trans heig).trans (div_le_div_of_nonneg_left hC.le (by positivity) hden)
      exact (mul_le_mul_of_nonneg_left hh (Nat.cast_nonneg _)).trans
        (mul_le_mul_of_nonneg_right hn (by positivity))
    _ = _ := by field_simp

/-- At a failed next threshold, these bounds control both terms in
the Gram estimate and the first eigenvalue after the additional band. -/
theorem sampled_spectral_bounds (k : ℕ) :
    ∃ C : ℝ, 0 < C ∧ ∀ (d n r u : ℕ) (A H : ℝ),
      Odd r → Odd u → r ≤ u → 64*u ≤ d → 0 < A → 0 < H →
      (n:ℝ) ≤ 10*A*H*r*((d+1).choose (r+2):ℝ) →
      (n:ℝ) * nextWeight d k r / tailTrace d k r ≤ C*A*H ∧
      (n:ℝ) * d * tailMoment d k r / tailTrace d k r ^ 2 ≤
        C*A*((r:ℝ)/((d:ℝ)+1))⁻¹*H ∧
      (n:ℝ) * nextWeight d k u / tailTrace d k r ≤ C*A*H / (2:ℝ)^(u-r) := by
  obtain ⟨_, E, _, hE, heig⟩ := iteratedArcsine_eigenvalue_trace_ratio k
  obtain ⟨V, hV, hmom⟩ := moment_trace_ratio k
  let C := max (10*E) (10*V)
  have hCE : 10*E ≤ C := le_max_left _ _
  have hCV : 10*V ≤ C := le_max_right _ _
  refine ⟨C, (by positivity : 0 < 10*E).trans_le hCE, ?_⟩
  intro d n r u A H hr hu hru hd hA hH hn
  have hr0 : 0 < r := hr.pos
  have hK : 0 < ((d+1).choose (r+2):ℝ) := Nat.cast_pos.mpr (Nat.choose_pos (by omega))
  have hw (j : ℕ) (hj : Odd j) (hrj : r ≤ j) (hjd : 64*j ≤ d) :
      (n:ℝ) * nextWeight d k j / tailTrace d k r ≤ C*A*H / (2:ℝ)^(j-r) := by
    have he := (heig d j hj (by omega) (degreeSet d (j+1)) (degreeSet_card (by omega))).2
    apply (sampled_weight_of_growth hA hH hE hr hj hrj hjd hn he).trans
    exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_right hCE hA.le) hH.le) (by positivity)
  refine ⟨by simpa using hw r hr le_rfl (by omega), ?_, hw u hu hru hd⟩
  have hh := hmom d r hr (by omega)
  rw [mul_div_assoc]
  calc
    _ ≤ (10*A*H*r*((d+1).choose (r+2):ℝ)) * ((d:ℝ)+1) *
        (V / ((r:ℝ)^2 * ((d+1).choose (r+2):ℝ))) := by
      apply (mul_le_mul_of_nonneg_left hh (by positivity : 0 ≤ (n:ℝ)*d)).trans
      exact mul_le_mul_of_nonneg_right
        (mul_le_mul hn (by linarith) (by positivity) (by positivity)) (by positivity)
    _ = (10*V)*A*((r:ℝ)/((d:ℝ)+1))⁻¹*H := by field_simp
    _ ≤ _ := by gcongr

#print axioms trace_band_ratio
#print axioms sampled_spectral_bounds

end NeuralGeneralization.AdaptiveCutoff
