import NeuralGeneralization.AgnosticRawCompilerResourceGrowth
import NeuralGeneralization.AgnosticRawVarianceGrowthRate

/-! The two remainders in the finite-variance growing-width oracle vanish
under exactly its second moment assumption. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Filter
open scoped Topology

noncomputable section

theorem raw_label_second_tail_vanishes {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) (h₂ : Integrable (fun z => z.2^2) D) :
    Tendsto (fun n => rawLabelSecondTail D (rawFiniteVarianceLabelRange n)) atTop (𝓝 0) := by
  let F (n : ℕ) (z : X × ℝ) := if rawFiniteVarianceLabelRange n < |z.2| then z.2^2 else 0
  have hRange : Tendsto rawFiniteVarianceLabelRange atTop atTop :=
    (tendsto_rpow_atTop (by norm_num : (0:ℝ) < 1/24)).comp tendsto_natCast_atTop_atTop
  have h : Tendsto (fun n => ∫ z,F n z ∂D) atTop (𝓝 (∫ _ : X × ℝ,(0:ℝ) ∂D)) := by
    apply tendsto_integral_of_dominated_convergence (fun z => z.2^2)
    · intro n
      exact (raw_label_second_tail_integrable D h₂ _).1.aestronglyMeasurable
    · exact h₂
    · intro n
      apply ae_of_all
      intro z
      unfold F
      split_ifs <;> simp [Real.norm_eq_abs,sq_nonneg]
    · apply ae_of_all
      intro z
      apply tendsto_const_nhds.congr'
      filter_upwards [tendsto_atTop.1 hRange |z.2|] with n hn
      exact (if_neg (not_lt.mpr hn)).symm
  change Tendsto (fun n => ∫ z,F n z ∂D) atTop (𝓝 0)
  simpa only [integral_zero] using h

theorem raw_variance_growth_rate_vanishes : Tendsto rawVarianceGrowthRate atTop (𝓝 0) := by
  have hR : Tendsto (fun n : ℕ => 3*(n:ℝ)^(-(1/24:ℝ))) atTop (𝓝 0) := by
    have h : Tendsto (fun n : ℕ => (n:ℝ)^(-(1/24:ℝ))) atTop (𝓝 0) :=
      (tendsto_rpow_neg_atTop (by norm_num : (0:ℝ) < 1/24)).comp tendsto_natCast_atTop_atTop
    simpa only [mul_zero] using (tendsto_const_nhds (x := (3:ℝ))).mul h
  apply tendsto_of_tendsto_of_tendsto_of_le_of_le' tendsto_const_nhds hR
  · exact Filter.Eventually.of_forall (fun n => by unfold rawVarianceGrowthRate; positivity)
  · filter_upwards [raw_sample_log_eventually_absorbed 1 one_pos 66 (by norm_num : (0:ℝ) < 1/24),
      eventually_ge_atTop (1:ℕ)] with n hn hn₁
    have hn₀ : 0 < n := hn₁
    have hp : (0:ℝ) < n := Nat.cast_pos.mpr hn₀
    rw [one_mul] at hn
    unfold rawVarianceGrowthRate
    have h := hn.trans (raw_sample_rpow_convert hn₀ (by norm_num : (0:ℝ) ≤ 1/24) (by norm_num))
    apply (div_le_div_of_nonneg_right h (Real.rpow_nonneg hp.le _)).trans_eq
    rw [mul_div_assoc,← Real.rpow_sub hp]
    congr 2
    norm_num

end
end NeuralGeneralization.Agnostic
