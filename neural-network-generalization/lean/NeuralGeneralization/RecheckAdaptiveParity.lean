import NeuralGeneralization.RecheckAdaptiveThreshold
import NeuralGeneralization.RecheckAdaptiveSpectral
import NeuralGeneralization.RecheckAdaptiveGram

/-!
# Adaptive cutoff and a short additional band

The exponential sample constant is α/8. The two little-o statements are
uniform epsilon estimates. Probability is asserted separately for each
sample size, with constants uniform across the admissible sample interval.
-/

noncomputable section
namespace NeuralGeneralization.AdaptiveCutoff
open Filter SmallSampleCutoff ConcreteModel
open scoped Matrix.Norms.L2Operator

private lemma band_errors {d r : ℕ} {C ε : ℝ}
    (hC : 0 < C) (hε : 0 < ε) (hr : 0 < r) (hlog : 0 < logDimension d)
    (hd : 44*(1+C)/ε ≤ logDimension d)
    (hb : (shortBand d:ℝ)/r ≤ 44/logDimension d) :
    |((r + shortBand d:ℕ):ℝ)/r - 1| ≤ ε ∧ C*((shortBand d:ℝ)/r) ≤ ε := by
  have h : (1+C)*(44/logDimension d) ≤ ε := by
    rw [← mul_div_assoc, div_le_iff₀ hlog]
    linarith only [(div_le_iff₀ hε).mp hd]
  have hh := (mul_le_mul_of_nonneg_left hb (by positivity : 0 ≤ 1+C)).trans h
  have hpos : 0 ≤ (shortBand d:ℝ)/r := by positivity
  constructor
  · rw [show ((r+shortBand d:ℕ):ℝ)/r - 1 = (shortBand d:ℝ)/r by
      push_cast
      field_simp
      ring, abs_of_nonneg hpos]
    linarith only [hh, mul_nonneg hC.le hpos]
  · linarith only [hh, hpos]

private lemma upper_band_small {d : ℕ} {C A H X T : ℝ}
    (hd : 1 ≤ d) (hlog : 1 ≤ logDimension d)
    (hH : 0 < H) (hT : 0 < T)
    (hCA : C*A ≤ (d:ℝ)) (hHd : H ≤ (d:ℝ)+1)
    (hX : X / T ≤ C*A*H / (2:ℝ)^(shortBand d)) :
    X ≤ T / (d:ℝ)^10 := by
  have hd0 : (0:ℝ) < d := by exact_mod_cast hd
  have hpow := shortBand_pow_lower hlog
  have hlim : X / T ≤ 1 / (d:ℝ)^10 := by
    apply hX.trans
    calc
      _ ≤ ((d:ℝ)+1)^2 / ((d:ℝ)+1)^12 := by
        have hh : C*A*H ≤ ((d:ℝ)+1)^2 := by
          rw [sq]
          exact mul_le_mul (by linarith only [hCA]) hHd hH.le (by positivity)
        exact (div_le_div_of_nonneg_right hh (by positivity)).trans
          (div_le_div_of_nonneg_left (by positivity) (by positivity) hpow)
      _ = 1 / ((d:ℝ)+1)^10 := by field_simp
      _ ≤ _ := by gcongr; linarith
  exact ((div_le_iff₀ hT).mp hlim).trans_eq (by ring)

/-- Exact adaptive cutoff, both normalized spectral bounds, short-band
trace stability and damping, and the sampled operator norm estimate.
The spectral constant C depends only on depth. The probability constant B
may also depend on δ. Both are independent of A, α, d and n. -/
theorem adaptive_cutoff_and_short_band (k : ℕ) :
    ∃ C : ℝ, 0 < C ∧ ∀ δ : ℝ, 0 < δ → ∃ B : ℝ, 0 < B ∧
      ∀ A α : ℝ, 1 ≤ A → 0 < α → α < 1/256 →
      ∀ ε : ℝ, 0 < ε → ∀ᶠ d : ℕ in atTop, ∀ n : ℕ,
      Real.exp (logDimension d^3) ≤ (n:ℝ) →
      (n:ℝ) ≤ Real.exp ((α/8)*d) →
      ∃ r : ℕ, IsGreatest {j : ℕ | Odd j ∧
        A * (lowDimension d j:ℝ) * Real.log (2 * (lowDimension d j:ℝ)) ≤ n} r ∧
        let ρ := (r:ℝ) / ((d:ℝ)+1)
        let H := Real.log (Real.exp 1 / ρ)
        let u := r + 2 * ⌈10 * Real.log ((d:ℝ)+1)⌉₊
        (Real.log d)^2/4 ≤ (r:ℝ) ∧ (r:ℝ) ≤ α*d ∧
        |(u:ℝ)/r - 1| ≤ ε ∧ 64*u ≤ d ∧
        (n:ℝ) < A * (lowDimension d (r+2):ℝ) * Real.log (2 * (lowDimension d (r+2):ℝ)) ∧
        (n:ℝ)*nextWeight d k r / tailTrace d k r ≤ C*A*H ∧
        (n:ℝ)*d*tailMoment d k r / tailTrace d k r ^ 2 ≤ C*A*ρ⁻¹*H ∧
        |tailTrace d k u / tailTrace d k r - 1| ≤ ε ∧
        (n:ℝ)*nextWeight d k u ≤ tailTrace d k r / (d:ℝ)^10 ∧
        1-δ ≤ sampleProbability (uniformLaw d) n
          (fun s => ‖(Matrix.of (fun i j => arcsineTailCovariance d (k+1) (r+1) (s i) (s j)) :
            Matrix (Fin n) (Fin n) ℝ)‖ ≤ B*(1+Real.sqrt (A*ρ⁻¹*H)+A*H)*tailTrace d k r) := by
  obtain ⟨C, hC, hspec⟩ := sampled_spectral_bounds k
  obtain ⟨V, hV, htrace⟩ := trace_band_ratio k
  refine ⟨C, hC, ?_⟩
  intro δ hδ
  obtain ⟨B, hB, hgram⟩ := RandomRestriction.eventually_adaptive_gram_probability k C δ hC hδ
  refine ⟨B, hB, ?_⟩
  intro A α hA hα0 hα ε hε
  have hA0 : 0 < A := zero_lt_one.trans_le hA
  have hdim : Tendsto (fun d : ℕ => (d:ℝ)) atTop atTop := tendsto_natCast_atTop_atTop
  filter_upwards [eventually_exact_cutoff hA hα0 hα, hgram, eventually_ge_atTop 1,
    hdim.eventually_ge_atTop (C*A), logDimension_tendsto.eventually_ge_atTop 1,
    logDimension_tendsto.eventually_ge_atTop (44*(1+V)/ε)]
    with d hcut hg hd hCA hlog hlarge n hmin hmax
  obtain ⟨r, hrange⟩ := hcut n hmin hmax
  let u := r + shortBand d
  have hr : Odd r := hrange.greatest.1.1
  have hr1 : 1 ≤ r := hr.pos
  have hu : Odd u := hr.add_even (shortBand_even d)
  have hru : r ≤ u := Nat.le_add_right _ _
  have hdu : 64*u ≤ d := hrange.dim
  have hρ := (cutoffFraction_bounds hr1 (by omega : r ≤ d)).1
  have hHb := cutoffLog_bounds hr1 (by omega : r ≤ d)
  have hH := zero_lt_one.trans_le hHb.1
  obtain ⟨hℓ, hs, huℓ⟩ := hspec d n r u A (cutoffLog d r) hr hu hru hdu hA0 hH hrange.budget
  have hτ := htrace d r u hr hru hdu
  have he : u-r = shortBand d := Nat.add_sub_cancel_left _ _
  rw [he] at huℓ hτ
  have herr := band_errors hV hε hr1 (zero_lt_one.trans_le hlog) hlarge hrange.short
  have hsmall := upper_band_small hd hlog hH
    (tailTrace_pos (k:=k) hr (by omega : 8*r ≤ d+1)) hCA hHb.2 huℓ
  have hp := hg n r hrange.sample_min hrange.sample_max hr (by omega) hrange.lower
    A (cutoffFraction d r) (cutoffLog d r) hA hρ hH hℓ hs
  exact ⟨r, hrange.greatest, hrange.lower, hrange.upper, herr.1, hdu, hrange.next,
    hℓ, hs, hτ.trans herr.2, hsmall, hp⟩

#print axioms adaptive_cutoff_and_short_band

end NeuralGeneralization.AdaptiveCutoff
