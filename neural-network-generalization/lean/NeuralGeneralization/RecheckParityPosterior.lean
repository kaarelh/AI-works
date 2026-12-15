import NeuralGeneralization.GaussianAmplitudeScale
import NeuralGeneralization.IteratedArcsineLevelBounds
import Mathlib.Analysis.Complex.ExponentialBounds

/-!
# Posterior output amplitude at the exponential conditioning cost

Use the Walsh cutoff ⌊d/3⌋ for the independent auxiliary sample. A block
of levels between d/3 and 9d/20 supplies the required variance, and the
elementary second moment estimate suffices at this cutoff. For x = d/200,
scaling the sample size and entropy cost by exp(9x) reduces the finite
amplitude expression to the existing scalar estimate.
-/

noncomputable section
open Filter MeasureTheory ProbabilityTheory
open scoped BigOperators Topology

namespace NeuralGeneralization.GaussianAmplitude

set_option maxHeartbeats 400000

/-- A lower bound for each low level gives a tail of order d^(-β) at a
linear cutoff. The block of levels from d/3 to 9d/20 suffices. -/
theorem tail_third_of_level_floor {d : ℕ} (hd : 101 ≤ d)
    (P : ClippingCube d → ℝ) (hw : ∀ S, 0 ≤ walshCoefficients P S)
    {c β : ℝ} (hc : 0 < c) (hβ : 0 < β)
    (hlevel : ∀ S : Finset (Fin d), 100*S.card < 49*d →
      c/((d:ℝ)+1)^(1+β) ≤ (d.choose S.card:ℝ)*walshCoefficients P S) :
    c / (10*(2:ℝ)^(1+β)) * (d:ℝ)^(-β) ≤ walshSpectralTail P (d/3) := by
  classical
  let J := Finset.Ico (d/3) (9*d/20)
  let w := fun S : Finset (Fin d) => if d/3 ≤ S.card then walshCoefficients P S else 0
  let W := fun j => ∑ S ∈ (Finset.univ : Finset (Fin d)).powersetCard j, w S
  let L := c/((d:ℝ)+1)^(1+β)
  have hd1 : 1 ≤ (d:ℝ) := by exact_mod_cast (show 1 ≤ d by omega)
  have hd0 : 0 < (d:ℝ) := zero_lt_one.trans_le hd1
  have hlen : (d:ℝ)/10 ≤ J.card := by
    rw [div_le_iff₀ (by norm_num : (0:ℝ)<10)]
    have h : d ≤ J.card * 10 := by
      unfold J
      rw [Nat.card_Ico]
      omega
    exact_mod_cast h
  have hW (j : ℕ) : 0 ≤ W j := by
    apply Finset.sum_nonneg
    intro S _
    unfold w
    split
    · exact hw S
    · exact le_rfl
  have htrace : walshSpectralTail P (d/3) = ∑ j ∈ Finset.range (d+1), W j := by
    have hs := Finset.sum_powerset (Finset.univ : Finset (Fin d)) w
    have hu : (Finset.univ : Finset (Fin d)).powerset = Finset.univ := by ext S; simp
    rw [hu, Finset.card_univ, Fintype.card_fin] at hs
    rw [walshSpectralTail, Finset.sum_filter]
    exact hs
  have hmass (j : ℕ) (hj : j ∈ J) : L ≤ W j := by
    obtain ⟨h₁,h₂⟩ := Finset.mem_Ico.mp hj
    have hjd : j ≤ d := by omega
    have hb : 0 < (d.choose j:ℝ) := by exact_mod_cast Nat.choose_pos hjd
    calc
      L = ∑ _S ∈ (Finset.univ : Finset (Fin d)).powersetCard j,
          L / (d.choose j:ℝ) := by
        rw [Finset.sum_const, Finset.card_powersetCard, Finset.card_univ,
          Fintype.card_fin, nsmul_eq_mul]
        field_simp
      _ ≤ W j := by
        apply Finset.sum_le_sum
        intro S hS
        have hcard := (Finset.mem_powersetCard.mp hS).2
        unfold w
        rw [if_pos (by omega), div_le_iff₀ hb, mul_comm]
        rw [← hcard]
        exact hlevel S (by omega)
  calc
    _ = (d:ℝ)/10 * (c / (2*(d:ℝ))^(1+β)) := by
      rw [Real.mul_rpow (by norm_num : (0:ℝ)≤2) hd0.le,
        Real.rpow_add hd0, Real.rpow_one, Real.rpow_neg hd0.le]
      field_simp
    _ ≤ (J.card:ℝ)*L := by
      have hpow := Real.rpow_le_rpow (by positivity : 0 ≤ (d:ℝ)+1)
        (by linarith : (d:ℝ)+1 ≤ 2*d) (by positivity : 0 ≤ 1+β)
      exact mul_le_mul hlen (div_le_div_of_nonneg_left hc.le (by positivity) hpow)
        (by positivity) (by positivity)
    _ = ∑ _j ∈ J, L := by rw [Finset.sum_const, nsmul_eq_mul]
    _ ≤ ∑ j ∈ J, W j := Finset.sum_le_sum hmass
    _ ≤ _ := by
      rw [htrace]
      apply Finset.sum_le_sum_of_subset_of_nonneg _ (fun j _ _ => hW j)
      intro j hj
      have h := (Finset.mem_Ico.mp hj).2
      exact Finset.mem_range.mpr (by omega)

/-- The elementary binomial lower bound absorbs the square of the sample
size, with room for the exponential error in the scalar estimate. -/
theorem choose_third_scaled (d : ℕ) :
    Real.exp (16*((d:ℝ)/200)-Real.log 2) ≤
      (d.choose (d/3):ℝ) / (Real.exp (9*((d:ℝ)/200)))^2 := by
  have hchoose : (2:ℝ)^(d/3) ≤ (d.choose (d/3):ℝ) := by
    have h := BinomialGeometry.choose_growth (D:=d) (k:=0) (j:=d/3) (B:=d/3)
      (Nat.zero_le _) le_rfl (by omega)
    norm_num at h
    exact_mod_cast h
  rw [le_div_iff₀ (by positivity), sq, ← Real.exp_add, ← Real.exp_add]
  apply le_trans _ hchoose
  rw [← Real.exp_log (by positivity : (0:ℝ)<(2:ℝ)^(d/3)), Real.log_pow]
  apply Real.exp_le_exp.mpr
  have hfloor : (d:ℝ) ≤ 3*((↑(d/3:ℕ):ℝ)+1) := by
    exact_mod_cast (show d ≤ 3*(d/3+1) by omega)
  have hlog : (51:ℝ)/100 ≤ Real.log 2 := by linarith only [Real.log_two_gt_d9]
  have hh := mul_le_mul_of_nonneg_left hlog (by positivity : 0 ≤ (↑(d/3:ℕ):ℝ)+1)
  linarith only [hh,hfloor]

private lemma scale_ratio (D r u m B s : ℝ) (hs : 0 < s) :
    (D/s/r + u*(2*(m/s)+4*(D/s)))/(m/s) + 4*(m/s)^2/(B/s^2) =
      (D/r + u*(2*m+4*D))/m + 4*m^2/B := by
  rw [div_right_comm D s r, ← mul_div_assoc 2 m s, ← mul_div_assoc 4 D s,
    ← add_div, ← mul_div_assoc u, ← add_div, div_div_div_cancel_right₀ hs.ne',
    div_pow, ← mul_div_assoc 4, div_div_div_cancel_right₀ (sq_pos_of_pos hs).ne']

private lemma posterior_threshold_le {d c a β τ : ℝ} (hd : 0 < d) (hc : 0 < c)
    (ha : 0 ≤ a) (htail : c*d^(-β) ≤ τ) :
    Real.sqrt (c/1600) * d^((1-β)/2) ≤ (a+Real.sqrt (τ/2)*Real.sqrt (d/200))/2 := by
  have hτ : 0 < τ := lt_of_lt_of_le (by positivity) htail
  rw [add_div]
  apply le_add_of_nonneg_of_le (by positivity)
  apply (sq_le_sq₀ (by positivity) (by positivity)).mp
  rw [mul_pow, Real.sq_sqrt (by positivity), ← Real.rpow_mul_natCast hd.le,
    show (1-β)/2*(↑(2:ℕ):ℝ) = -β+1 by push_cast; ring, Real.rpow_add hd, Real.rpow_one,
    div_pow, mul_pow, Real.sq_sqrt (by positivity), Real.sq_sqrt (by positivity)]
  linarith only [mul_le_mul_of_nonneg_right htail hd.le]

private lemma fraction_mono {d : ℕ} (μ : Measure (ClippingCube d → ℝ))
    [IsProbabilityMeasure μ] {b b' : ℝ} (hle : b ≤ b') :
    (∫ z, uniformCubeMean (fun x => if |z x| ≤ b then (1:ℝ) else 0) ∂μ) ≤
      ∫ z, uniformCubeMean (fun x => if |z x| ≤ b' then (1:ℝ) else 0) ∂μ := by
  classical
  have hi (v : ℝ) : Integrable
      (fun z => uniformCubeMean (fun x => if |z x| ≤ v then (1:ℝ) else 0)) μ :=
    (integrable_smallMeanCount μ id measurable_id v).div_const _
  apply integral_mono (hi b) (hi b')
  intro z
  unfold uniformCubeMean
  apply div_le_div_of_nonneg_right _ (by positivity)
  apply Finset.sum_le_sum
  intro x _
  by_cases h : |z x| ≤ b
  · rw [if_pos h,if_pos (h.trans hle)]
  · rw [if_neg h]
    split <;> norm_num

/-- An explicit constant for the expected small-output fraction. -/
def posteriorAmplitudeConstant : ℝ :=
  200 * (8*(16*Real.sqrt (2*Real.pi)*Real.exp (3/2)) + 24 + 32*8)

theorem scalarEnvelope_le_inverse {d : ℝ} (hd : 0 < d) :
    scalarEnvelope (d/200) ≤ posteriorAmplitudeConstant / d := by
  let x := d/200
  have hx : 0 < x := by unfold x; positivity
  have he : Real.exp (-x/8) ≤ 8/x := by
    rw [neg_div, Real.exp_neg, inv_eq_one_div, div_le_div_iff₀ (Real.exp_pos _) hx]
    linarith only [Real.add_one_le_exp (x/8)]
  have he' : Real.exp (-14*x) ≤ 8/x :=
    (Real.exp_le_exp.mpr (by linarith only [hx] : -14*x ≤ -x/8)).trans he
  let C := 16*Real.sqrt (2*Real.pi)*Real.exp (3/2)
  have hC : 0 < C := by unfold C; positivity
  calc
    _ ≤ C*(8/x) + 24/x + 32*(8/x) :=
      add_le_add (add_le_add (mul_le_mul_of_nonneg_left he hC.le) le_rfl)
        (mul_le_mul_of_nonneg_left he' (by norm_num))
    _ = _ := by unfold posteriorAmplitudeConstant C x; ring

theorem amplitude_scalar_scaled (a σ D m B x : ℝ)
    (hx : 0 < x) (hσ : 0 < σ) (ha : 0 ≤ a)
    (hD0 : 0 ≤ D) (hD : D ≤ Real.exp (9*x))
    (hmlo : Real.exp x * Real.exp (9*x) ≤ m)
    (hmhi : m ≤ 2*(Real.exp x * Real.exp (9*x)))
    (hB : Real.exp (16*x-Real.log 2) ≤ B/(Real.exp (9*x))^2) :
    (D/smallBall (Real.sqrt x)+(4*σ^2/(a+σ*Real.sqrt x)^2)*(2*m+4*D))/m +
      4*m^2/B ≤ scalarEnvelope x := by
  let s := Real.exp (9*x)
  have hs : 0 < s := Real.exp_pos _
  have hD' : D/s ≤ Real.exp (x/4) :=
    ((div_le_one hs).mpr hD).trans (Real.one_le_exp (by positivity))
  have hm : m/s ≤ 2*Real.exp x := by
    rw [div_le_iff₀ hs, mul_assoc]
    exact hmhi
  have h := amplitude_scalar_bound a σ (D/s) (m/s) (B/s^2) x hx hσ ha
    (div_nonneg hD0 hs.le) hD' ((le_div_iff₀ hs).mpr hmlo) hm hB
  rwa [scale_ratio _ _ _ _ _ _ hs] at h

private lemma cutoff_third_sigma_le (d k : ℕ) :
    Real.sqrt (walshSpectralTail (arcsineProfile d (k+1)) (d/3)/2) ≤ auxiliarySigma d k := by
  apply Real.sqrt_le_sqrt
  apply div_le_div_of_nonneg_right _ (by norm_num)
  apply Finset.sum_le_sum_of_subset_of_nonneg _
    (fun S _ _ => arcsineProfile_coefficient_nonneg d (k+1) S)
  intro S hS
  obtain ⟨h,hcard⟩ := Finset.mem_filter.mp hS
  exact Finset.mem_filter.mpr ⟨h,by unfold auxiliaryCutoff; omega⟩

/-- The population amplitude estimate with the enlarged sample.
The entropy cost D is the log reciprocal probability of the original event. -/
theorem neural_population_amplitude_exp045 (d k : ℕ) (hd : 0 < d)
    (a : ℝ) (ha : 0 ≤ a)
    (hs : Real.sqrt (walshSpectralTail (arcsineProfile d (k+1)) (d/3)/2)/2 ≤ a)
    (E : Set (ClippingCube d → ℝ)) (hE : MeasurableSet E)
    (hp : GaussianFieldTilt.fieldLaw (WalshGaussianEnergy.matrix
      (walshCoefficients (arcsineProfile d (k+1)))) E ≠ 0)
    (hmargin : ∀ z ∈ E, ∀ x, a < |z x|)
    (hcost : Real.log (1/(GaussianFieldTilt.fieldLaw (WalshGaussianEnergy.matrix
      (walshCoefficients (arcsineProfile d (k+1))))).real E) ≤
        Real.exp (0.045*(d:ℝ))) :
    let σ := Real.sqrt (walshSpectralTail (arcsineProfile d (k+1)) (d/3)/2)
    (∫ z, uniformCubeMean (fun x => if |z x| ≤ (a + σ*Real.sqrt ((d:ℝ)/200))/2
      then (1:ℝ) else 0) ∂cond (GaussianFieldTilt.fieldLaw (WalshGaussianEnergy.matrix
        (walshCoefficients (arcsineProfile d (k+1))))) E) ≤ posteriorAmplitudeConstant / d := by
  let x := (d:ℝ)/200
  let M := Real.exp x * Real.exp (9*x)
  let m := ⌈M⌉₊
  have hd' : 0 < (d:ℝ) := by exact_mod_cast hd
  have hx : 0 < x := by unfold x; positivity
  have hM : 1 ≤ M := one_le_mul_of_one_le_of_one_le
    (Real.one_le_exp hx.le) (Real.one_le_exp (by positivity))
  have hmlo : M ≤ (m:ℝ) := Nat.le_ceil M
  have hm : 0 < m := by exact_mod_cast (zero_lt_one.trans_le (hM.trans hmlo))
  have hmhi : (m:ℝ) ≤ 2*M := by
    have hh : (m:ℝ) < M+1 := Nat.ceil_lt_add_one (by linarith : 0 ≤ M)
    linarith
  let A := WalshGaussianEnergy.matrix (walshCoefficients (arcsineProfile d (k+1)))
  let D := Real.log (1/(GaussianFieldTilt.fieldLaw A).real E)
  have hD0 : 0 ≤ D := by
    apply Real.log_nonneg
    have he : 0 < (GaussianFieldTilt.fieldLaw A).real E :=
      ENNReal.toReal_pos hp (measure_ne_top _ _)
    exact (le_div_iff₀ he).mpr (by simp)
  have hD : D ≤ Real.exp (9*x) := by
    rw [show 9*x = 0.045*(d:ℝ) by unfold x; ring]
    exact hcost
  have hσ := Real.sqrt_pos.mpr (half_pos (arcsineSpectralTail_pos d k (d/3) (by omega)))
  have h := neural_population_amplitude d k (d/3) m (by omega) hm a (Real.sqrt x)
    (Real.sqrt_nonneg _) hs E hE hp hmargin
  exact h.trans ((amplitude_scalar_scaled a _ D m _ x hx hσ ha hD0 hD hmlo hmhi
    (choose_third_scaled d)).trans (scalarEnvelope_le_inverse hd'))

/-- Posterior output amplitude at every fixed positive depth and margin.
The event can impose additional constraints anywhere on the cube. -/
theorem posterior_output_amplitude (k : ℕ) (a : ℝ) (ha : 0 < a) :
    ∃ b C : ℝ, 0 < b ∧ 0 < C ∧ ∀ᶠ d : ℕ in atTop,
      ∀ E : Set (ClippingCube d → ℝ), MeasurableSet E →
        GaussianFieldTilt.fieldLaw (WalshGaussianEnergy.matrix
          (walshCoefficients (arcsineProfile d (k+1)))) E ≠ 0 →
        (∀ z ∈ E, ∀ x, a < |z x|) →
        Real.log (1/(GaussianFieldTilt.fieldLaw (WalshGaussianEnergy.matrix
          (walshCoefficients (arcsineProfile d (k+1))))).real E) ≤
            Real.exp (0.045*(d:ℝ)) →
        (∫ z, uniformCubeMean (fun x =>
          if |z x| ≤ b*(d:ℝ)^((1-spectralExponent k)/2) then (1:ℝ) else 0)
          ∂cond (GaussianFieldTilt.fieldLaw (WalshGaussianEnergy.matrix
            (walshCoefficients (arcsineProfile d (k+1))))) E) ≤ C/d := by
  obtain ⟨c,hc,hlevel⟩ := iteratedArcsine_low_level_floor k
  let c' := c / (10*(2:ℝ)^(1+spectralExponent k))
  have hc' : 0 < c' := by dsimp [c']; positivity
  refine ⟨Real.sqrt (c'/1600), posteriorAmplitudeConstant, by positivity,
    by unfold posteriorAmplitudeConstant; positivity, ?_⟩
  filter_upwards [eventually_ge_atTop 101, eventually_auxiliarySigma_half_le k a ha]
    with d hd hs
  intro E hE hp hmargin hcost
  have hσ := (div_le_div_of_nonneg_right (cutoff_third_sigma_le d k)
    (by norm_num : (0:ℝ) ≤ 2)).trans hs
  have hpop := neural_population_amplitude_exp045 d k (by omega) a ha.le hσ E hE hp hmargin hcost
  have htail : c'*(d:ℝ)^(-spectralExponent k) ≤
      walshSpectralTail (arcsineProfile d (k+1)) (d/3) :=
    tail_third_of_level_floor hd _ (arcsineProfile_coefficient_nonneg d (k+1))
      hc (spectralExponent_pos k) (hlevel d hd)
  have hd0 : 0 < (d:ℝ) := by exact_mod_cast (show 0 < d by omega)
  letI := cond_isProbabilityMeasure hp
  exact (fraction_mono _ (posterior_threshold_le hd0 hc' ha.le htail)).trans hpop

end NeuralGeneralization.GaussianAmplitude

namespace NeuralGeneralization

/-- Increasing the starting degree of a nonnegative spectrum discards mass. -/
private lemma neural_trace_antitone (k d : ℕ) {r s : ℕ} (h : r ≤ s) :
    walshSpectralTail (arcsineProfile d (k+1)) s ≤
      walshSpectralTail (arcsineProfile d (k+1)) r := by
  apply Finset.sum_le_sum_of_subset_of_nonneg _
    (fun S _ _ => arcsineProfile_coefficient_nonneg d (k+1) S)
  intro S hS
  obtain ⟨hmem,hcard⟩ := Finset.mem_filter.mp hS
  exact Finset.mem_filter.mpr ⟨hmem,h.trans hcard⟩

/-- The block of levels used for posterior amplitude also removes the
sparse-cutoff restriction in the two-sided spectral trace estimate. -/
theorem iteratedArcsine_trace_bounds_third (k : ℕ) :
    ∃ c : ℝ, 0 < c ∧ ∀ d r : ℕ, 0 < r → 3*r ≤ d →
      c * (r:ℝ)^(-(1/(2:ℝ)^(k+1))) ≤ walshSpectralTail (arcsineProfile d (k+1)) r ∧
      walshSpectralTail (arcsineProfile d (k+1)) r ≤ 4 * (r:ℝ)^(-(1/(2:ℝ)^(k+1))) := by
  let β := 1/(2:ℝ)^(k+1)
  have hβ : 0 < β := by unfold β; positivity
  obtain ⟨c,hc,hlevel⟩ := iteratedArcsine_low_level_floor k
  let b := c / (10*(2:ℝ)^(1+β))
  have hb : 0 < b := by unfold b; positivity
  let T := fun d => walshSpectralTail (arcsineProfile d (k+1)) d
  obtain ⟨d₀,_,hmin⟩ := Finset.exists_min_image (Finset.range 101) T
    ⟨0, Finset.mem_range.mpr (by norm_num)⟩
  have ht : 0 < T d₀ := arcsineSpectralTail_pos d₀ k d₀ le_rfl
  let C := min (T d₀) (min (1/16384) (b*(131072:ℝ)^(-β)))
  have hC : 0 < C := by unfold C; positivity
  refine ⟨C,hC,?_⟩
  intro d r hr hrd
  refine ⟨?_,iterated_arcsine_spectral_tail_upper d (k+1) r hr⟩
  have hr' : 0 < (r:ℝ) := by exact_mod_cast hr
  have hp : 0 ≤ (r:ℝ)^(-β) := by positivity
  by_cases hd : 101 ≤ d
  · by_cases hs : 131072*r ≤ d
    · have hCs : C ≤ 1/16384 := (min_le_right _ _).trans (min_le_left _ _)
      calc
        _ ≤ (1/16384)*(r:ℝ)^(-β) := mul_le_mul_of_nonneg_right hCs hp
        _ = (r:ℝ)^(-β)/16384 := by ring
        _ ≤ _ := iterated_arcsine_spectral_tail_lower d (k+1) r (by omega) hr hs
    have hd0 : 0 < (d:ℝ) := by exact_mod_cast (show 0 < d by omega)
    have hpow : ((131072:ℝ)*r)^(-β) ≤ (d:ℝ)^(-β) := by
      apply Real.rpow_le_rpow_of_nonpos hd0 _ (neg_nonpos.mpr hβ.le)
      exact_mod_cast (show d ≤ 131072*r by omega)
    have hCb : C ≤ b*(131072:ℝ)^(-β) := (min_le_right _ _).trans (min_le_right _ _)
    calc
      _ ≤ b*(131072:ℝ)^(-β)*(r:ℝ)^(-β) := mul_le_mul_of_nonneg_right hCb hp
      _ = b*((131072:ℝ)*r)^(-β) := by rw [Real.mul_rpow (by norm_num) hr'.le,mul_assoc]
      _ ≤ b*(d:ℝ)^(-β) := mul_le_mul_of_nonneg_left hpow hb.le
      _ ≤ walshSpectralTail (arcsineProfile d (k+1)) (d/3) :=
        GaussianAmplitude.tail_third_of_level_floor hd _
          (arcsineProfile_coefficient_nonneg d (k+1)) hc hβ (hlevel d hd)
      _ ≤ _ := neural_trace_antitone k d (by omega)
  · have hr1 : 1 ≤ (r:ℝ) := by exact_mod_cast hr
    have hpow := Real.rpow_le_one_of_one_le_of_nonpos hr1 (neg_nonpos.mpr hβ.le)
    calc
      _ ≤ C := mul_le_of_le_one_right hC.le hpow
      _ ≤ T d₀ := min_le_left _ _
      _ ≤ T d := hmin d (Finset.mem_range.mpr (by omega))
      _ ≤ _ := neural_trace_antitone k d (by omega)

/-- For an odd head cutoff r the omitted reduced-cube levels start at r+1.
This uses the manuscript's powers of r on both sides. -/
theorem iteratedArcsine_trace_bounds_odd_cutoff (k : ℕ) :
    ∃ c : ℝ, 0 < c ∧ ∀ d r : ℕ, Odd r → 8*r ≤ d+1 →
      c * (r:ℝ)^(-(1/(2:ℝ)^(k+1))) ≤ walshSpectralTail (arcsineProfile d (k+1)) (r+1) ∧
      walshSpectralTail (arcsineProfile d (k+1)) (r+1) ≤ 4 * (r:ℝ)^(-(1/(2:ℝ)^(k+1))) := by
  let β := 1/(2:ℝ)^(k+1)
  have hβ : 0 < β := by unfold β; positivity
  obtain ⟨c,hc,htrace⟩ := iteratedArcsine_trace_bounds_third k
  refine ⟨c*(2:ℝ)^(-β), by positivity, ?_⟩
  intro d r hr hrd
  have hr0 : 0 < r := by obtain ⟨n,hn⟩ := hr; omega
  have hr' : 0 < (r:ℝ) := by exact_mod_cast hr0
  constructor
  · have hpow : ((2:ℝ)*r)^(-β) ≤ ((↑(r+1:ℕ)):ℝ)^(-β) := by
      apply Real.rpow_le_rpow_of_nonpos (by positivity) _ (neg_nonpos.mpr hβ.le)
      exact_mod_cast (show r+1 ≤ 2*r by omega)
    rw [Real.mul_rpow (by norm_num) hr'.le] at hpow
    rw [mul_assoc]
    exact (mul_le_mul_of_nonneg_left hpow hc.le).trans
      (htrace d (r+1) (by omega) (by omega)).1
  · exact (neural_trace_antitone k d (Nat.le_succ r)).trans
      (iterated_arcsine_spectral_tail_upper d (k+1) r hr0)

private lemma ratio_of_level_and_trace {β r j B w τ l U c : ℝ}
    (hβ : 0 < β) (hr : 0 < r) (hrj : r ≤ j) (hj : j ≤ 3*r)
    (hB : 0 < B) (hw : 0 ≤ w) (hl : 0 < l) (hU : 0 < U) (hc : 0 < c)
    (hmass : l ≤ j^(1+β)*B*w ∧ j^(1+β)*B*w ≤ U)
    (htrace : c*r^(-β) ≤ τ ∧ τ ≤ 4*r^(-β)) :
    (l/(4*(3:ℝ)^(1+β)))/(r*B) ≤ w/τ ∧ w/τ ≤ (U/c)/(r*B) := by
  have ht : 0 < τ := lt_of_lt_of_le (by positivity) htrace.1
  have hp : 0 ≤ r^(-β) := by positivity
  have hscale : r^(1+β)*B*w*r^(-β) = r*B*w := by
    calc
      _ = (r^(1+β)*r^(-β))*B*w := by ring
      _ = _ := by rw [← Real.rpow_add hr, add_neg_cancel_right, Real.rpow_one]
  have hlow : l ≤ (3:ℝ)^(1+β)*(r^(1+β)*B*w) := by
    calc
      _ ≤ j^(1+β)*B*w := hmass.1
      _ ≤ (3*r)^(1+β)*B*w := by gcongr; exact hr.le.trans hrj
      _ = _ := by rw [Real.mul_rpow (by norm_num) hr.le]; ring
  have hupp : r^(1+β)*B*w ≤ U := by
    apply le_trans _ hmass.2
    gcongr
  constructor
  · have h := mul_le_mul_of_nonneg_right hlow hp
    rw [mul_assoc ((3:ℝ)^(1+β)),hscale] at h
    rw [div_div,div_le_div_iff₀ (by positivity) ht]
    linarith only [h,mul_le_mul_of_nonneg_left htrace.2 hl.le]
  · have h := mul_le_mul_of_nonneg_right hupp hp
    rw [hscale] at h
    rw [div_div,div_le_div_iff₀ ht (by positivity)]
    linarith only [mul_le_mul_of_nonneg_left h hc.le,
      mul_le_mul_of_nonneg_left htrace.1 hU.le]

/-- The first omitted eigenvalue divided by the omitted trace has order
1/(r * choose(d+1,r+2)) for the entire odd cutoff range. -/
theorem iteratedArcsine_eigenvalue_trace_ratio (k : ℕ) :
    ∃ c C : ℝ, 0 < c ∧ 0 < C ∧ ∀ d r : ℕ, Odd r → 8*r ≤ d+1 →
      ∀ S : Finset (Fin d), S.card = r+1 →
      c / ((r:ℝ)*((d+1).choose (r+2):ℝ)) ≤
        walshCoefficients (arcsineProfile d (k+1)) S /
          walshSpectralTail (arcsineProfile d (k+1)) (r+1) ∧
      walshCoefficients (arcsineProfile d (k+1)) S /
          walshSpectralTail (arcsineProfile d (k+1)) (r+1) ≤
        C / ((r:ℝ)*((d+1).choose (r+2):ℝ)) := by
  obtain ⟨l,U,hl,hU,hlevel⟩ := iteratedArcsine_paired_level_bounds k
  obtain ⟨c,hc,htrace⟩ := iteratedArcsine_trace_bounds_odd_cutoff k
  let β := 1/(2:ℝ)^(k+1)
  refine ⟨l/(4*(3:ℝ)^(1+β)), U/c, by positivity, by positivity, ?_⟩
  intro d r hr hdim S hS
  have hr0 : 0 < r := by obtain ⟨n,hn⟩ := hr; omega
  have hdeg : pairedWalshDegree S = r+2 := by
    have he : Even (r+1) := by obtain ⟨n,hn⟩ := hr; exact ⟨n+1,by omega⟩
    rw [pairedWalshDegree,hS,if_pos he]
  have hm := hlevel d S (by rw [hdeg]; omega)
  rw [hdeg] at hm
  exact ratio_of_level_and_trace (β := β) (by unfold β; positivity)
    (by exact_mod_cast hr0)
    (by exact_mod_cast (show r ≤ r+2 by omega))
    (by exact_mod_cast (show r+2 ≤ 3*r by omega))
    (by exact_mod_cast Nat.choose_pos (show r+2 ≤ d+1 by omega))
    (arcsineProfile_coefficient_nonneg d (k+1) S) hl hU hc hm (htrace d r hr hdim)

end NeuralGeneralization
