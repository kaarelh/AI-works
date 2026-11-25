import NeuralGeneralization.AgnosticGibbs

/-! Two reusable comparisons under the actual finite posterior. The first
is the weighted objective tail estimate before substituting the Gaussian
moment. The second is the free-energy comparison with a prior neighborhood. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Filter

noncomputable section

variable {W : Type*} [MeasurableSpace W]

theorem weighted_objective_tail (μ : Measure W) [IsProbabilityMeasure μ]
    (L Q R : W → ℝ) (hL : Measurable L) (hn : ∀ w, 0 ≤ L w)
    (hQ : Measurable Q) (hR : Measurable R) (hR₀ : ∀ w, 0 ≤ R w)
    {s l : ℝ} (hs : 0 < s) (hl : 0 < l) (u : ℝ)
    (hI : Integrable (fun w => Real.exp (Q w/(4*s))*R w) μ) :
    let t := 2*l*s
    let bad := {w | u < L w + l*Q w}
    (∫ w in bad, R w ∂gibbs μ L t) ≤
      Real.exp (freeEnergy μ L t/t-u/(2*t)) *
        ∫ w, Real.exp (Q w/(4*s))*R w ∂μ := by
  intro t bad
  have ht : 0 < t := by dsimp [t]; positivity
  have hbad : MeasurableSet bad := measurableSet_lt measurable_const (hL.add (hQ.const_mul l))
  rw [← integral_indicator hbad, integral_gibbs μ hL hn ht]
  have hz := partition_pos μ hL hn ht
  have hscale : Real.exp (freeEnergy μ L t/t-u/(2*t)) =
      Real.exp (-u/(2*t)) / partition μ L t := by
    rw [freeEnergy, show -t * Real.log (partition μ L t) / t =
      -(Real.log (partition μ L t)) by field_simp,
      show -Real.log (partition μ L t) - u/(2*t) =
        -u/(2*t) - Real.log (partition μ L t) by ring,
      Real.exp_sub, Real.exp_log hz]
  rw [hscale]
  have hbound (w : W) : lossWeight L t w * bad.indicator R w ≤
      Real.exp (-u/(2*t))*(Real.exp (Q w/(4*s))*R w) := by
    by_cases hw : w ∈ bad
    · rw [indicator_of_mem hw, ← mul_assoc, ← Real.exp_add]
      apply mul_le_mul_of_nonneg_right _ (hR₀ w)
      unfold lossWeight
      apply Real.exp_le_exp.mpr
      have hh : u < L w + l*Q w := hw
      have hEq : (l*Q w)/(2*t) = Q w/(4*s) := by
        dsimp [t]
        field_simp [hs.ne', hl.ne']
        ring
      rw [← hEq, ← add_div]
      rw [show -L w/t = (-2*L w)/(2*t) by field_simp]
      apply div_le_div_of_nonneg_right _ (by positivity)
      linarith [hn w]
    · rw [indicator_of_notMem hw, mul_zero]
      positivity [hR₀ w]
  have hRight := hI.const_mul (Real.exp (-u/(2*t)))
  have hLeft : Integrable (fun w => lossWeight L t w * bad.indicator R w) μ := by
    apply hRight.mono'
    · apply Measurable.aestronglyMeasurable
      exact (Real.measurable_exp.comp (hL.neg.div_const t)).mul (hR.indicator hbad)
    · filter_upwards [] with w
      have hnon : 0 ≤ bad.indicator R w := by by_cases hw : w ∈ bad <;> simp [hw, hR₀]
      rw [Real.norm_eq_abs, abs_of_nonneg (mul_nonneg (show 0 ≤ lossWeight L t w from (Real.exp_pos _).le) hnon)]
      exact hbound w
  rw [div_mul_eq_mul_div]
  apply div_le_div_of_nonneg_right _ hz.le
  rw [← integral_const_mul]
  exact integral_mono hLeft hRight hbound

theorem freeEnergy_le_neighborhood (μ : Measure W) [IsProbabilityMeasure μ]
    (L : W → ℝ) (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w)
    {t u : ℝ} (ht : 0 < t) (G : Set W) (hG : MeasurableSet G)
    (hp : 0 < μ.real G) (hG_loss : ∀ w ∈ G, L w ≤ u) :
    freeEnergy μ L t ≤ u + t * (-Real.log (μ.real G)) := by
  have hI := lossWeight_integrable μ hL h0 ht
  have hLow : Real.exp (-u/t) * μ.real G ≤ partition μ L t := by
    rw [mul_comm, ← smul_eq_mul, ← setIntegral_const]
    refine (setIntegral_mono_on (integrable_const _).integrableOn hI.integrableOn hG ?_).trans ?_
    · intro w hw
      apply Real.exp_le_exp.mpr
      exact div_le_div_of_nonneg_right (neg_le_neg (hG_loss w hw)) ht.le
    · exact setIntegral_le_integral hI (Eventually.of_forall fun _ => (Real.exp_pos _).le)
  have hh := Real.log_le_log (mul_pos (Real.exp_pos _) hp) hLow
  rw [Real.log_mul (Real.exp_pos _).ne' hp.ne', Real.log_exp] at hh
  unfold freeEnergy
  have h := mul_le_mul_of_nonneg_left hh ht.le
  rw [mul_add, show t*(-u/t) = -u by field_simp] at h
  linarith

end
end NeuralGeneralization.Agnostic
