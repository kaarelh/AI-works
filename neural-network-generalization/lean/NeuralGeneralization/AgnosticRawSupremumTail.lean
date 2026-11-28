import NeuralGeneralization.AgnosticNormalizedReadoutTail
import NeuralGeneralization.AgnosticSupportedComparison

/-! Width-uniform tails of the native raw envelope, including its integrated
contribution to the likelihood transfer. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped BigOperators ENNReal ProbabilityTheory

noncomputable section

variable {W : Type*} [MeasurableSpace W]

/-- Gaussian-form tail from all even moments with the stated growth. -/
theorem even_moment_tail (μ : Measure W) [IsProbabilityMeasure μ]
    (U : W → ℝ) (hU : Measurable U) (hU0 : ∀ w, 0 ≤ U w)
    {A : ℝ} (hA : 0 < A)
    (hMom : ∀ k : ℕ, 0 < k → Integrable (fun w => (U w)^(2*k)) μ ∧
      (∫ w, (U w)^(2*k) ∂μ) ≤ (A*k)^k)
    {M : ℝ} (hM : 0 ≤ M) :
    μ.real {w | M < U w} ≤ 2*Real.exp (-Real.log 2*(M^2/(2*A))) := by
  let s := M^2/(2*A)
  have hℓ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have h2exp : 2*Real.exp (-Real.log 2) = 1 := by
    rw [Real.exp_neg, Real.exp_log (by norm_num), mul_inv_cancel₀ (by norm_num)]
  by_cases hs : 1 ≤ s
  · let k := ⌊s⌋₊
    have hk : 0 < k := Nat.floor_pos.mpr hs
    have hK : (k:ℝ) ≤ s := Nat.floor_le (by dsimp [s]; positivity)
    have hK' : s < (k:ℝ)+1 := Nat.lt_floor_add_one s
    have hM' : 0 < M := by
      by_contra h
      have hz : M = 0 := le_antisymm (le_of_not_gt h) hM
      norm_num [s,hz] at hs
    obtain ⟨hi,hm⟩ := hMom k hk
    have hSet : MeasurableSet {w | M < U w} := measurableSet_lt measurable_const hU
    have hp := markov_real_event μ hi (ae_of_all _ (fun w => pow_nonneg (hU0 w) _)) hSet
      (pow_pos hM' (2*k)) (fun w hw => pow_le_pow_left₀ hM (le_of_lt hw) _)
    apply hp.trans
    apply (div_le_div_of_nonneg_right hm (pow_nonneg hM _)).trans
    have hAK : A*(k:ℝ)/M^2 ≤ 1/2 := by
      have h := (le_div_iff₀ (show 0 < 2*A by positivity)).mp hK
      apply (div_le_iff₀ (sq_pos_of_pos hM')).mpr
      nlinarith only [h]
    have hhalf : ((A*(k:ℝ))^k)/M^(2*k) ≤ (1/2:ℝ)^k := by
      rw [pow_mul M, ← div_pow]
      exact pow_le_pow_left₀ (by positivity) hAK k
    apply hhalf.trans
    have hE : (1/2:ℝ)^k = Real.exp (-(Real.log 2)*(k:ℝ)) := by
      rw [show -Real.log 2*(k:ℝ) = (k:ℝ)*(-Real.log 2) by ring,
        Real.exp_nat_mul, Real.exp_neg, Real.exp_log (by norm_num), one_div]
    rw [hE]
    change Real.exp (-Real.log 2*(k:ℝ)) ≤ 2*Real.exp (-Real.log 2*s)
    nth_rw 2 [← Real.exp_log (by norm_num : 0 < (2:ℝ))]
    rw [← Real.exp_add]
    exact Real.exp_le_exp.mpr (by nlinarith only [mul_nonneg hℓ.le (sub_nonneg.mpr hK'.le)])
  · have hMass := (measureReal_mono (μ := μ) (subset_univ {w | M < U w})).trans_eq probReal_univ
    apply hMass.trans
    change 1 ≤ 2*Real.exp (-Real.log 2*s)
    rw [← h2exp]
    apply mul_le_mul_of_nonneg_left _ (by norm_num)
    exact Real.exp_le_exp.mpr (by nlinarith only [mul_nonneg hℓ.le (sub_nonneg.mpr (le_of_not_ge hs))])

/-- The integrated tail is also Gaussian in the cutoff, with a constant
depending only on the even-moment bound. -/
theorem even_moment_integrated_tail (μ : Measure W) [IsProbabilityMeasure μ]
    (U : W → ℝ) (hU : Measurable U) (hUI : Integrable U μ) (hU0 : ∀ w, 0 ≤ U w)
    {A : ℝ} (hA : 0 < A)
    (hMom : ∀ k : ℕ, 0 < k → Integrable (fun w => (U w)^(2*k)) μ ∧
      (∫ w, (U w)^(2*k) ∂μ) ≤ (A*k)^k)
    {M : ℝ} (hM : 0 ≤ M) :
    (∫ w in {w | M < U w}, U w+M ∂μ) ≤
      2*Real.sqrt (2*A)*Real.exp (-Real.log 2*(M^2/(4*A))) := by
  let S := {w | M < U w}
  have hS : MeasurableSet S := measurableSet_lt measurable_const hU
  let u := μ.real S
  have hu : 0 ≤ u := ENNReal.toReal_nonneg
  have hAint : Integrable (fun w => (U w)^2) μ := by
    simpa only [Nat.mul_one] using (hMom 1 (by decide)).1
  have hAM : (∫ w, (U w)^2 ∂μ) ≤ A := by
    simpa only [Nat.mul_one, Nat.cast_one, mul_one, pow_one] using (hMom 1 (by decide)).2
  have htr : (∫ w in S, U w+M ∂μ) ≤ 2*(∫ w in S, U w ∂μ) := by
    rw [← integral_const_mul]
    refine setIntegral_mono_on (hUI.add (integrable_const M)).integrableOn
      (hUI.const_mul 2).integrableOn hS ?_
    intro w hw
    have hh : M < U w := hw
    linarith
  have hC : (∫ w in S, U w ∂μ) ≤ Real.sqrt (A*u) := by
    by_cases h0 : μ S = 0
    · rw [Measure.restrict_eq_zero.mpr h0, integral_zero_measure]
      exact Real.sqrt_nonneg _
    · let q := μ[|S]
      letI : IsProbabilityMeasure q := cond_isProbabilityMeasure h0
      have hqU : Integrable U q := by
        unfold q ProbabilityTheory.cond
        exact hUI.restrict.smul_measure (ENNReal.inv_ne_top.mpr h0)
      have hqU2 : Integrable (fun w => (U w)^2) q := by
        unfold q ProbabilityTheory.cond
        exact hAint.restrict.smul_measure (ENNReal.inv_ne_top.mpr h0)
      have hUq := sq_integral_le_integral_sq q U hqU hqU2
      have hform (f : W → ℝ) : (∫ w, f w ∂q) = (∫ w in S, f w ∂μ)/u := by
        unfold q ProbabilityTheory.cond u
        rw [integral_smul_measure, ENNReal.toReal_inv, smul_eq_mul, div_eq_inv_mul]
        rfl
      rw [hform U, hform (fun w => (U w)^2), div_pow] at hUq
      have h2 : (∫ w in S, (U w)^2 ∂μ) ≤ A :=
        (setIntegral_le_integral hAint (ae_of_all _ fun _ => sq_nonneg _)).trans hAM
      have hu' : 0 < u := ENNReal.toReal_pos h0 (measure_ne_top _ _)
      apply (sq_le_sq₀ (integral_nonneg hU0) (Real.sqrt_nonneg _)).mp
      rw [Real.sq_sqrt (mul_nonneg hA.le hu)]
      have hh := (div_le_iff₀ (sq_pos_of_pos hu')).mp (hUq.trans (div_le_div_of_nonneg_right h2 hu))
      have he : A/u*u^2 = A*u := by field_simp
      rwa [he] at hh
  have ht := even_moment_tail μ U hU hU0 hA hMom hM
  change u ≤ 2*Real.exp (-Real.log 2*(M^2/(2*A))) at ht
  apply htr.trans
  apply (mul_le_mul_of_nonneg_left (hC.trans (Real.sqrt_le_sqrt
    (mul_le_mul_of_nonneg_left ht hA.le))) (by norm_num)).trans_eq
  rw [← mul_assoc A (2:ℝ), Real.sqrt_mul (by positivity), ← Real.exp_half,
    mul_comm A (2:ℝ)]
  have he : (-Real.log 2*(M^2/(2*A)))/2 = -Real.log 2*(M^2/(4*A)) := by
    field_simp
    ring
  rw [he]
  ring

/-- The native absolutely bounded envelope has an integrated Gaussian tail
whose constants are uniform over the hidden architecture and Student scale. -/
theorem sharedRawEnvelope_integrated_tail {θ : ℝ} (hθ : 0 < θ) (hθ1 : θ ≤ 1) :
    ∃ A : ℝ, 0 < A ∧ ∀ {d N r : ℕ}, 0 < N → ∀ {α a : ℝ}, 0 < α → ∀ {M : ℝ}, 0 ≤ M →
      let μ := sharedRawPrior d N r α a θ
      let U := sharedRawEnvelope (d := d) (N := N) (r := r)
      μ.real {w | M < U w} ≤ 2*Real.exp (-Real.log 2*(M^2/(2*A))) ∧
      (∫ w in {w | M < U w}, U w+M ∂μ) ≤
        2*Real.sqrt (2*A)*Real.exp (-Real.log 2*(M^2/(4*A))) := by
  obtain ⟨A,hA,h⟩ := sharedRawEnvelope_uniform_moments hθ hθ1
  refine ⟨A,hA,?_⟩
  intro d N r hN α a hα M hM μ U
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hα hθ
  exact ⟨even_moment_tail μ U sharedRawEnvelope_measurable sharedRawEnvelope_nonneg hA
      (fun k hk => h hN hα hk) hM,
    even_moment_integrated_tail μ U sharedRawEnvelope_measurable
      (sharedRawEnvelope_integrable hN hα hθ) sharedRawEnvelope_nonneg hA
      (fun k hk => h hN hα hk) hM⟩

end
end NeuralGeneralization.Agnostic
