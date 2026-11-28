import NeuralGeneralization.AgnosticAsinhRawCentering
import NeuralGeneralization.AgnosticRawWidthGrowthQuantities

/-! A logarithmic analytical cutoff has exponentially small prior mass
outside it and an exponentially small integrated first-moment tail. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2600000

theorem raw_envelope_cutoff_from_moment {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] {U : W → ℝ} (hU : Measurable U)
    {m : ℕ} (hm : 0 < m) {L M D : ℝ} (hL : 0 ≤ L) (hM : 0 < M)
    (hD : 0 < D) (hML : D*L ≤ M) (hI : Integrable (fun w => (U w)^m) μ)
    (hU₀ : ∀ w, 0 ≤ U w) (hMom : (∫ w,(U w)^m ∂μ) ≤ L^m)
    (hUI : Integrable U μ) :
    let E := {w | M < U w}
    μ.real E ≤ (D⁻¹)^m ∧
      (∫ w in E,U w+M ∂μ) ≤ 2*M*(D⁻¹)^m := by
  intro E
  have hE : MeasurableSet E := measurableSet_lt measurable_const hU
  have hM' : L/M ≤ D⁻¹ := by
    rw [inv_eq_one_div]
    exact (div_le_div_iff₀ hM hD).mpr (by linarith only [hML])
  have hpow : (L/M)^m ≤ (D⁻¹)^m :=
    pow_le_pow_left₀ (div_nonneg hL hM.le) hM' _
  have hMass := markov_real_event μ hI (ae_of_all _ fun w => pow_nonneg (hU₀ w) _) hE
    (pow_pos hM _) (fun w hw => pow_le_pow_left₀ hM.le (show M < U w from hw).le m)
  refine ⟨hMass.trans ((div_le_div_of_nonneg_right hMom (pow_nonneg hM.le _)).trans ?_),?_⟩
  · rwa [← div_pow]
  · have hE' : (∫ w in E,U w+M ∂μ) ≤ (2*M/M^m)*(∫ w in E,(U w)^m ∂μ) := by
      rw [← integral_const_mul]
      apply setIntegral_mono_on (hUI.add (integrable_const M)).integrableOn
        (hI.const_mul (2*M/M^m)).integrableOn hE
      intro w hw
      have hu : M ≤ U w := (show M < U w from hw).le
      have hq : 1 ≤ U w/M := (one_le_div₀ hM).mpr hu
      have h := le_self_pow₀ hq hm.ne'
      rw [div_pow] at h
      have h' := mul_le_mul_of_nonneg_left h (show 0 ≤ 2*M by positivity)
      have he : 2*M*(U w/M) = 2*U w := by field_simp
      have hf : 2*M*((U w)^m/M^m) = (2*M/M^m)*(U w)^m := by ring
      rw [he,hf] at h'
      exact (by linarith only [hu] : U w+M ≤ 2*U w).trans h'
    have hE'' : (∫ w in E,(U w)^m ∂μ) ≤ L^m :=
      (setIntegral_le_integral hI (ae_of_all _ fun w => pow_nonneg (hU₀ w) _)).trans hMom
    apply hE'.trans
    have hh := mul_le_mul_of_nonneg_left hE'' (show 0 ≤ 2*M/M^m by positivity)
    exact hh.trans ((by rw [div_pow]; ring :
      2*M/M^m*L^m = 2*M*(L/M)^m).le.trans
      (mul_le_mul_of_nonneg_left hpow (by positivity)))

def rawAsinhCutoff (A : ℝ) (n : ℕ) : ℝ := A*rawSampleLog n

def rawAsinhTemperature (A : ℝ) (n : ℕ) : ℝ := 256*(rawAsinhCutoff A n)^2

theorem shared_asinh_raw_tail_at_log_cutoff {d N H : ℕ} (hN : 0 < N)
    {ν a θ A : ℝ} (hν : 0 < ν) (hθ : 0 < θ) (hA : 1536 ≤ A) (n : ℕ) :
    let μ := sharedRawPrior d N H ν a θ
    let U := sharedAsinhRawEnvelope (d := d) (N := N) (H := H)
    let M := rawAsinhCutoff A n
    let E := {w | M < U w}
    μ.real E ≤ (1/16:ℝ)^(2*(n+1)) ∧
      (∫ w in E,U w+M ∂μ) ≤ 2*M*(1/16:ℝ)^(2*(n+1)) := by
  intro μ U M E
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  have hI := shared_asinh_envelope_moment (d := d) (H := H) (a := a) hN (Nat.succ_pos n) hν hθ
  have hUI := (shared_asinh_raw_output_centered (d := d) (H := H) (a := a) hN hν hθ).1
  let L := 96*rawSampleLog n
  have hL : 0 ≤ L := mul_nonneg (by norm_num) (zero_le_one.trans (raw_sample_log_ge_one n))
  have hM : 0 < M := mul_pos (by linarith only [hA]) (zero_lt_one.trans_le (raw_sample_log_ge_one n))
  have hML : 16*L ≤ M := by
    unfold L M rawAsinhCutoff
    rw [← mul_assoc,show (16:ℝ)*96=1536 by norm_num]
    exact mul_le_mul_of_nonneg_right hA (zero_le_one.trans (raw_sample_log_ge_one n))
  have hB : (∫ w,(U w)^(2*(n+1)) ∂μ) ≤ L^(2*(n+1)) := by
    have he : (((n+1:ℕ):ℝ)+1) = (n:ℝ)+2 := by push_cast; ring
    have h := hI.2
    change (∫ w,(U w)^(2*(n+1)) ∂μ) ≤
      (96*(1+Real.log ((((n+1:ℕ):ℝ)+1))))^(2*(n+1)) at h
    rw [he] at h
    exact h
  have h := raw_envelope_cutoff_from_moment μ sharedAsinhRawEnvelope_measurable
    (show 0 < 2*(n+1) by omega) hL hM (by norm_num : 0 < (16:ℝ)) hML hI.1
    sharedAsinhRawEnvelope_nonneg hB hUI
  simpa only [inv_eq_one_div] using h

end
end NeuralGeneralization.Agnostic
