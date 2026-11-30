import NeuralGeneralization.AgnosticGibbs
import Mathlib.Probability.Distributions.Gaussian.Real

/-! Constant-input Gaussian regression. The first lemma integrates the actual
finite-scale scalar posterior, including a degenerate zero-variance readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open scoped NNReal

noncomputable section

def repeatedLoss (y z : ℝ) : ℝ := (z - y)^2

theorem gaussian_repeated_evidence_and_mean (v : ℝ≥0) (y : ℝ) {t : ℝ} (ht : 0 < t) :
    partition (gaussianReal 0 v) (repeatedLoss y) t =
      Real.sqrt (t/(t+2*v))*Real.exp (-y^2/(t+2*v)) ∧
    (∫ z, z ∂gibbs (gaussianReal 0 v) (repeatedLoss y) t) =
      2*(v:ℝ)*y/(t+2*v) := by
  have hL : Measurable (repeatedLoss y) := by unfold repeatedLoss; fun_prop
  have hn (z : ℝ) : 0 ≤ repeatedLoss y z := sq_nonneg _
  by_cases hv : v = 0
  · subst v
    rw [integral_gibbs _ hL hn ht]
    simp [gaussianReal_zero_var,partition,lossWeight,repeatedLoss,ht.ne']
  have hvR : 0 < (v:ℝ) := by exact_mod_cast bot_lt_iff_ne_bot.mpr hv
  let m := 2*(v:ℝ)*y/(t+2*v)
  have hs : 0 < t*(v:ℝ)/(t+2*v) := by positivity
  let s : ℝ≥0 := ⟨t*(v:ℝ)/(t+2*v), hs.le⟩
  have hsR : (s:ℝ) = t*(v:ℝ)/(t+2*v) := rfl
  have hs0 : s ≠ 0 := by
    intro hz
    have hz' : (s:ℝ) = 0 := by rw [hz]; rfl
    exact hs.ne' (hsR.symm.trans hz')
  let C := (Real.sqrt (2*Real.pi*v))⁻¹ * Real.sqrt (2*Real.pi*s) *
    Real.exp (-y^2/(t+2*v))
  have hC : 0 < C := by dsimp [C]; positivity
  have hcomplete (z : ℝ) :
      -(z - 0)^2/(2*v) + -(z-y)^2/t =
      -(z-m)^2/(2*s) + -y^2/(t+2*v) := by
    have hden : 0 < t+2*(v:ℝ) := by positivity
    rw [hsR]
    dsimp [m]
    field_simp [hvR.ne', ht.ne', hden.ne']
    ring
  have hpdf (z : ℝ) :
      gaussianPDFReal 0 v z * lossWeight (repeatedLoss y) t z =
      C * gaussianPDFReal m s z := by
    rw [gaussianPDFReal_def, gaussianPDFReal_def]
    unfold lossWeight repeatedLoss
    dsimp [C]
    have hroot : 0 < Real.sqrt (2*Real.pi*s) := by positivity
    rw [mul_assoc, ← Real.exp_add, hcomplete, Real.exp_add]
    field_simp [hroot.ne']
  have hZ : partition (gaussianReal 0 v) (repeatedLoss y) t = C := by
    unfold partition
    rw [integral_gaussianReal_eq_integral_smul hv]
    simp_rw [smul_eq_mul, hpdf]
    rw [integral_const_mul, integral_gaussianPDFReal_eq_one _ hs0, mul_one]
  constructor
  · rw [hZ]
    unfold C
    congr 1
    rw [mul_comm,← div_eq_mul_inv,← Real.sqrt_div (by positivity)]
    congr 1
    rw [hsR]
    have hv' : (v:ℝ) ≠ 0 := hvR.ne'
    have hD : 0 < t+2*(v:ℝ) := by positivity
    field_simp [hv',hD.ne',Real.pi_ne_zero]
  rw [integral_gibbs _ hL hn ht,hZ, integral_gaussianReal_eq_integral_smul hv]
  simp_rw [smul_eq_mul, mul_assoc, ← mul_assoc (gaussianPDFReal 0 v _), hpdf]
  simp_rw [mul_assoc C]
  have hmean : (∫ z, gaussianPDFReal m s z * z) = m := by
    simpa only [integral_gaussianReal_eq_integral_smul hs0, smul_eq_mul] using
      (integral_id_gaussianReal (μ := m) (v := s))
  rw [integral_const_mul, hmean]
  dsimp [m]
  field_simp [hC.ne']

theorem gaussian_repeated_mean (v : ℝ≥0) (y : ℝ) {t : ℝ} (ht : 0 < t) :
    (∫ z, z ∂gibbs (gaussianReal 0 v) (repeatedLoss y) t) =
      2*(v:ℝ)*y/(t+2*v) :=
  (gaussian_repeated_evidence_and_mean v y ht).2

/-- Arbitrary posterior averaging of conditional Gaussian readout means. In
the repeated-input example (t=2V/n); the measure on variances is the
posterior law of the hidden weights' output variance. -/
theorem fixed_variance_obstruction {Ω : Type*} [MeasurableSpace Ω]
    (π : Measure Ω) [IsProbabilityMeasure π] (v : Ω → ℝ≥0) (hv : Measurable v)
    {n V s : ℝ} (hn : 0 < n) (hV : 0 < V) (hs : 0 ≤ s)
    (hbound : ∀ᵐ a ∂π, (v a:ℝ) ≤ s) :
    let m := ∫ a, ∫ z, z ∂gibbs (gaussianReal 0 (v a)) (repeatedLoss 1) (2*V/n) ∂π
    0 ≤ m ∧ m ≤ n*s/(V+n*s) ∧ (V/(V+n*s))^2 ≤ (m-1)^2 := by
  have ht : 0 < 2*V/n := by positivity
  simp only [gaussian_repeated_mean _ _ ht, mul_one]
  have heq (a : Ω) : 2*(v a:ℝ)/(2*V/n+2*v a) = n*v a/(V+n*v a) := by
    have hden : 0 < V+n*(v a:ℝ) := by positivity
    have hden' : 0 < 2*V/n+2*(v a:ℝ) := by positivity
    field_simp [hn.ne', hden.ne', hden'.ne']
  simp_rw [heq]
  have hm : Measurable (fun a => n*(v a:ℝ)/(V+n*v a)) := by fun_prop
  have hpos (a : Ω) : 0 ≤ n*(v a:ℝ)/(V+n*v a) := by positivity
  have hmax : 0 ≤ n*s/(V+n*s) := by positivity
  have hle : ∀ᵐ a ∂π, n*(v a:ℝ)/(V+n*v a) ≤ n*s/(V+n*s) := by
    filter_upwards [hbound] with a ha
    apply (div_le_div_iff₀ (by positivity) (by positivity)).2
    have hmul := mul_nonneg (mul_nonneg hn.le hV.le) (sub_nonneg.mpr ha)
    nlinarith
  have hint : Integrable (fun a => n*(v a:ℝ)/(V+n*v a)) π := by
    apply (integrable_const (n*s/(V+n*s))).mono' hm.aestronglyMeasurable
    filter_upwards [hle] with a ha
    simpa only [Real.norm_eq_abs, abs_of_nonneg (hpos a)] using ha
  have hm0 := integral_nonneg (μ := π) (f := fun a => n*(v a:ℝ)/(V+n*v a)) hpos
  have hmle := integral_mono_ae hint (integrable_const _) hle
  simp only [integral_const, probReal_univ, one_smul] at hmle
  have hcomp : 1 - n*s/(V+n*s) = V/(V+n*s) := by
    field_simp
    ring
  refine ⟨hm0, hmle, ?_⟩
  have hsq := pow_le_pow_left₀ (show 0 ≤ V/(V+n*s) by positivity)
    (show V/(V+n*s) ≤ 1 - (∫ a, n*(v a:ℝ)/(V+n*v a) ∂π) by linarith) 2
  nlinarith

end
end NeuralGeneralization.Agnostic
