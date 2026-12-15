import NeuralGeneralization.RecheckParityMinimum
import NeuralGeneralization.IteratedArcsineLevelBounds

/-!
# Spectrum lower bounds for interpolation

For times larger than log d, every cube endpoint has probability at least
one half of the uniform full-cube mass. Integrating only these times gives
the floor of order (d log d)^(-β) for the matrix eigenvalues.
-/

noncomputable section
namespace NeuralGeneralization
open MeasureTheory Set

private lemma oddPoissonEndpoint_log_floor {d : ℕ} (hd : 3 ≤ d)
    {u : ℝ} (hu : Real.log d < u) (S : Finset (Fin d)) :
    1 / (4 * (2 : ℝ)^d) ≤ oddPoissonEndpoint d u S := by
  have hd3 : (3 : ℝ) ≤ d := by exact_mod_cast hd
  have hd0 : 0 < (d : ℝ) := by linarith
  have hu0 : 0 < u := (Real.log_pos (by linarith : 1 < (d : ℝ))).trans hu
  have hexp : Real.exp (-2*u) ≤ 1 / (d : ℝ)^2 := by
    calc
      _ ≤ Real.exp (-(Real.log d + Real.log d)) := Real.exp_le_exp.mpr (by linarith)
      _ = _ := by rw [Real.exp_neg, Real.exp_add, Real.exp_log hd0, one_div, sq]
  have hsmall : ((d : ℝ) + 1) * Real.exp (-2*u) ≤ 1/2 := by
    apply (mul_le_mul_of_nonneg_left hexp (by positivity : 0 ≤ (d : ℝ) + 1)).trans
    field_simp
    nlinarith
  have hpow : (1 : ℝ)/2 ≤ (1 - Real.exp (-2*u))^(d+1) := by
    have h : -2 ≤ -Real.exp (-2*u) := by
      linarith [Real.exp_le_one_iff.mpr (by linarith : -2*u ≤ 0)]
    have hb := one_add_mul_le_pow h (d+1)
    rw [Nat.cast_add, Nat.cast_one, ← sub_eq_add_neg, mul_neg] at hb
    linarith
  let p := poissonFlipProbability u
  let j := pairedWalshDegree S
  have hj : j ≤ d + 1 := (pairedWalshDegree_bounds S).2
  have hp0 : 0 ≤ p := poissonFlipProbability_nonneg hu0.le
  have hp : p ≤ 1 - p := by
    have : p < 1 / 2 := poissonFlipProbability_lt_half u
    linarith
  rw [oddPoissonEndpoint_eq_paired]
  calc
    _ = ((1 : ℝ)/2) / (2 : ℝ)^(d+1) := by rw [pow_succ]; ring
    _ ≤ p^(d+1) := by
      dsimp [p, poissonFlipProbability]
      rw [div_pow]
      exact div_le_div_of_nonneg_right hpow (by positivity)
    _ = p^j * p^(d+1-j) := by rw [← pow_add, Nat.add_sub_of_le hj]
    _ ≤ p^j * (1-p)^(d+1-j) := by gcongr

private lemma oddPoissonIntegral_log_floor {d : ℕ} (hd : 3 ≤ d)
    {β : ℝ} (hβ0 : 0 < β) (hβ1 : β < 1) (S : Finset (Fin d)) :
    (Real.log d)^(-β) / β * (1 / (4 * (2 : ℝ)^d)) ≤
      ∫ u : ℝ in Ioi 0, u^(-1-β)*oddPoissonEndpoint d u S := by
  have hlog : 0 < Real.log d := Real.log_pos (by exact_mod_cast (show 1 < d by omega))
  have hF := oddPoissonEndpoint_rpow_integrable d hβ0 hβ1 S
  have hsub : Ioi (Real.log d) ⊆ Ioi 0 := Ioi_subset_Ioi hlog.le
  have htail := hF.mono_set hsub
  have hpos : 0 ≤ᵐ[volume.restrict (Ioi 0)]
      (fun u : ℝ => u^(-1-β)*oddPoissonEndpoint d u S) := by
    filter_upwards [ae_restrict_mem measurableSet_Ioi] with u hu
    exact mul_nonneg (Real.rpow_nonneg (le_of_lt hu) _) (oddPoissonEndpoint_bounds d (le_of_lt hu) S).1
  have hrest := setIntegral_mono_set hF hpos (Filter.Eventually.of_forall (fun _ hu => hsub hu))
  have hint := (integrableOn_Ioi_rpow_of_lt (by linarith : -1-β < -1) hlog).mul_const
    (1 / (4 * (2 : ℝ)^d))
  have hh := setIntegral_mono_on hint htail measurableSet_Ioi (fun u hu =>
    mul_le_mul_of_nonneg_left (oddPoissonEndpoint_log_floor hd hu S)
      (Real.rpow_nonneg (le_of_lt (hsub hu)) (-1-β)))
  rw [integral_mul_const, integral_Ioi_rpow_of_lt (by linarith : -1-β < -1) hlog,
    show -1-β+1 = -β by ring, neg_div_neg_eq] at hh
  exact hh.trans hrest

/-- Every normalized mode, multiplied by the matrix size, has a floor
uniform in the dimension and the choice of character. -/
theorem iteratedArcsine_all_modes_log_floor (k : ℕ) :
    ∃ c : ℝ, 0 < c ∧ ∀ d : ℕ, 3 ≤ d → ∀ S : Finset (Fin d),
      c * ((d : ℝ) * Real.log d)^(-(1/(2 : ℝ)^(k+1))) ≤
        (2 : ℝ)^d * walshCoefficients (arcsineProfile d (k+1)) S := by
  let β := 1/(2 : ℝ)^(k+1)
  have hβ := arcsineDepthExponent_bounds k
  have hβ0 : 0 < β := hβ.1
  obtain ⟨c, C, hc, _, hcoeff⟩ := iteratedArcsine_coefficient_gamma_bounds k
  refine ⟨c * (2 : ℝ)^(-β) / (4 * β), by positivity, ?_⟩
  intro d hd S
  have hd3 : (3 : ℝ) ≤ d := by exact_mod_cast hd
  have hd0 : 0 < (d : ℝ) := by linarith
  have hl : 0 < Real.log d := Real.log_pos (by linarith)
  have hlo := (IteratedArcsineSpectrum.poisson_integral_comparison d (k+1)
    hβ.1 hβ.2 hcoeff S).1
  have hint := oddPoissonIntegral_log_floor hd hβ.1 hβ.2 S
  have hpow : (2 * (d : ℝ))^(-β) ≤ ((d : ℝ)+1)^(-β) :=
    Real.rpow_le_rpow_of_nonpos (by positivity) (by linarith) (by linarith)
  calc
    _ = (2 : ℝ)^d * (c * ((2 * (d : ℝ))^(-β) *
        ((Real.log d)^(-β) / β * (1 / (4 * (2 : ℝ)^d))))) := by
      rw [Real.mul_rpow hd0.le hl.le, Real.mul_rpow (by norm_num : (0 : ℝ) ≤ 2) hd0.le]
      simp only [β]
      field_simp
    _ ≤ (2 : ℝ)^d * (c * (((d : ℝ)+1)^(-β) *
        (∫ u : ℝ in Ioi 0, u^(-1-β)*oddPoissonEndpoint d u S))) := by
      exact mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left
        (mul_le_mul hpow hint (by positivity) (by positivity)) hc.le) (by positivity)
    _ ≤ _ := mul_le_mul_of_nonneg_left hlo (by positivity)

/-- The exact logarithmic floor for the least matrix eigenvalue. -/
theorem arcsineMatrixMinimum_log_floor (k : ℕ) :
    ∃ c : ℝ, 0 < c ∧ ∀ d : ℕ, 3 ≤ d →
      c * ((d : ℝ) * Real.log d)^(-(1/(2 : ℝ)^(k+1))) ≤
        arcsineMatrixMinimum d (k+1) := by
  obtain ⟨c, hc, h⟩ := iteratedArcsine_all_modes_log_floor k
  exact ⟨c, hc, fun d hd => h d hd Finset.univ⟩

/-- Every actual low reduced Fourier level has the polynomial mass needed
for localized comparison fields, at every finite positive depth. -/
private theorem inclusive_low_level_floor (k : ℕ) :
    ∃ c : ℝ,0 < c ∧ ∀ (d : ℕ),101 ≤ d → ∀ S : Finset (Fin d),
      100*S.card ≤ 49*d →
      c/((d : ℝ)+1)^(1+1/(2 : ℝ)^(k+1)) ≤
        (d.choose S.card : ℝ)*walshCoefficients (arcsineProfile d (k+1)) S := by
  obtain ⟨c,C,hc,hC,hlevels⟩ := iteratedArcsine_paired_level_bounds k
  refine ⟨c,hc,?_⟩
  intro d hd S hdeg
  let β : ℝ := 1/(2 : ℝ)^(k+1)
  let j := pairedWalshDegree S
  let lam := walshCoefficients (arcsineProfile d (k+1)) S
  have hβ := arcsineDepthExponent_bounds k
  have hlam : 0 ≤ lam := arcsineProfile_coefficient_nonneg d (k+1) S
  have hj := pairedWalshDegree_bounds S
  have hjle : j ≤ S.card+1 := by dsimp [j,pairedWalshDegree]; split_ifs <;> omega
  have hcut : 200*j ≤ 99*(d+1) := by omega
  have hhalf : 2*j ≤ d+1 := by omega
  have hj0 : 0 < (j : ℝ) := by exact_mod_cast (show 0 < j by dsimp [j]; omega)
  have hD0 : 0 < (d : ℝ)+1 := by positivity
  have hp : (j : ℝ)^β ≤ ((d : ℝ)+1)^β := by
    apply Real.rpow_le_rpow hj0.le _ hβ.1.le
    exact_mod_cast hj.2
  have hm := pairedWalshMultiplicity_lower S hhalf
  have hh := (hlevels d S hcut).1
  apply (div_le_iff₀ (Real.rpow_pos_of_pos hD0 (1+β))).mpr
  apply hh.trans
  have he (x : ℝ) (hx : 0 < x) : x^(1+β)=x^β*x := by
    rw [Real.rpow_add hx,Real.rpow_one]
    ring
  rw [he (j : ℝ) hj0,he ((d : ℝ)+1) hD0]
  calc
    _ = (j : ℝ)^β*((j : ℝ)*((d+1).choose j : ℝ))*lam := by ring
    _ ≤ ((d : ℝ)+1)^β*(((d : ℝ)+1)*(d.choose S.card : ℝ))*lam := by gcongr
    _ = _ := by ring

private theorem empty_mode_floor (k : ℕ) :
    ∃ c : ℝ, 0 < c ∧ ∀ d : ℕ, 101 ≤ d →
      c / (d : ℝ) ≤ walshCoefficients (arcsineProfile d (k+1)) ∅ := by
  obtain ⟨l, U, hl, _, hlevels⟩ := iteratedArcsine_paired_level_bounds k
  refine ⟨l / 2, by positivity, ?_⟩
  intro d hd
  have hpair : pairedWalshDegree (∅ : Finset (Fin d)) = 1 := by simp [pairedWalshDegree]
  have h := (hlevels d ∅ (by rw [hpair]; omega)).1
  simp only [hpair, Nat.cast_one, Real.one_rpow, one_mul, Nat.choose_one_right, Nat.cast_add] at h
  have hdR : (1 : ℝ) ≤ d := by exact_mod_cast (show 1 ≤ d by omega)
  have hd0 : (0 : ℝ) < d := by linarith
  rw [div_div]
  calc
    _ ≤ l / ((d : ℝ) + 1) := div_le_div_of_nonneg_left hl.le (by positivity) (by linarith)
    _ ≤ _ := (div_le_iff₀ (by positivity : 0 < (d : ℝ) + 1)).mpr (by rwa [mul_comm])

/-- All three interpolation bounds hold with a common positive constant.
The low-degree endpoint is inclusive, and the matrix minimum tends to zero. -/
theorem iteratedArcsine_interpolation_spectrum (k : ℕ) :
    (∃ c : ℝ, 0 < c ∧ ∀ d : ℕ, 101 ≤ d →
      c / (d : ℝ) ≤ walshCoefficients (arcsineProfile d (k+1)) ∅ ∧
      (∀ S : Finset (Fin d), 100*S.card ≤ 49*d →
        c * (d : ℝ)^(-1-1/(2 : ℝ)^(k+1)) / (d.choose S.card : ℝ) ≤
          walshCoefficients (arcsineProfile d (k+1)) S) ∧
      c * ((d : ℝ) * Real.log d)^(-(1/(2 : ℝ)^(k+1))) ≤
        arcsineMatrixMinimum d (k+1)) ∧
    Filter.Tendsto (fun d => arcsineMatrixMinimum d (k+1)) Filter.atTop (nhds 0) := by
  refine ⟨?_, arcsineMatrixMinimum_tendsto_zero _⟩
  obtain ⟨a, ha, hconst⟩ := empty_mode_floor k
  obtain ⟨b, hb, hlow⟩ := inclusive_low_level_floor k
  obtain ⟨v, hv, hmin⟩ := arcsineMatrixMinimum_log_floor k
  let p := 1 + 1/(2 : ℝ)^(k+1)
  let c := min a (min (b / (2 : ℝ)^p) v)
  have hca : c ≤ a := min_le_left _ _
  have hcb : c ≤ b / (2 : ℝ)^p := (min_le_right _ _).trans (min_le_left _ _)
  have hcv : c ≤ v := (min_le_right _ _).trans (min_le_right _ _)
  refine ⟨c, by dsimp [c]; positivity, ?_⟩
  intro d hd
  have hdR : (1 : ℝ) ≤ d := by exact_mod_cast (show 1 ≤ d by omega)
  have hd0 : (0 : ℝ) < d := by linarith
  have hlog : 0 < Real.log d := Real.log_pos (by exact_mod_cast (show 1 < d by omega))
  refine ⟨(div_le_div_of_nonneg_right hca hd0.le).trans (hconst d hd), ?_,
    (mul_le_mul_of_nonneg_right hcv (by positivity)).trans (hmin d (by omega))⟩
  intro S hS
  have hj : S.card ≤ d := (Finset.card_le_univ S).trans_eq (Fintype.card_fin d)
  have hchoose : 0 < (d.choose S.card : ℝ) := by exact_mod_cast Nat.choose_pos hj
  apply (div_le_iff₀ hchoose).mpr
  rw [mul_comm (walshCoefficients _ _)]
  calc
    _ ≤ (b / (2 : ℝ)^p) * (d : ℝ)^(-p) := by
      rw [show -1-1/(2 : ℝ)^(k+1) = -p by dsimp [p]; ring]
      exact mul_le_mul_of_nonneg_right hcb (by positivity)
    _ = b / (2 * (d : ℝ))^p := by
      rw [Real.rpow_neg hd0.le, Real.mul_rpow (by norm_num) hd0.le]
      ring
    _ ≤ b / ((d : ℝ)+1)^p := by
      apply div_le_div_of_nonneg_left hb.le (by positivity)
      exact Real.rpow_le_rpow (by positivity) (by linarith) (by dsimp [p]; positivity)
    _ ≤ _ := hlow d hd S hS

#print axioms arcsineMatrixMinimum_log_floor
#print axioms iteratedArcsine_interpolation_spectrum

end NeuralGeneralization
