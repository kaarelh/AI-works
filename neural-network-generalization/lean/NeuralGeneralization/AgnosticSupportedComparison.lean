import NeuralGeneralization.AgnosticLeaveOneOut
import Mathlib.Probability.ConditionalProbability
import Mathlib.Analysis.Convex.Integral

/-! Conditioning lemmas for the analysis-only truncation in the raw oracles. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Filter Set
open scoped ProbabilityTheory ENNReal

noncomputable section

variable {W : Type*} [MeasurableSpace W]

private theorem cond_density (μ : Measure W) {S : Set W} (hS : MeasurableSet S) :
    μ[|S] = μ.withDensity (S.indicator (fun _ => (μ S)⁻¹)) := by
  unfold ProbabilityTheory.cond
  rw [← withDensity_indicator_one hS,
    ← withDensity_smul _ (measurable_one.indicator hS)]
  congr 1
  ext w
  by_cases hw : w ∈ S <;> simp [hw, Pi.smul_apply]

/-- Conditioning the analysis prior on a set already supporting the comparison
decreases the cost by exactly minus the log mass of the set. -/
theorem supported_comparison_kl (μ ρ : Measure W) [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    {S : Set W} (hS : MeasurableSet S) (hμ : μ S ≠ 0) (hρ : ∀ᵐ w ∂ρ, w ∈ S)
    (hKL : klDiv ρ μ ≠ ∞) :
    klDiv ρ (μ[|S]) ≠ ∞ ∧
      (klDiv ρ (μ[|S])).toReal = (klDiv ρ μ).toReal+Real.log (μ.real S) := by
  let q := μ[|S]
  letI : IsProbabilityMeasure q := cond_isProbabilityMeasure hμ
  obtain ⟨hAC, hI⟩ := klDiv_ne_top_iff.mp hKL
  have hqAC : q ≪ μ := cond_absolutelyContinuous
  have hρAC : ρ ≪ q := by
    unfold q ProbabilityTheory.cond
    have h := ((hAC.restrict S).trans (Measure.absolutelyContinuous_smul
      (μ := μ.restrict S) (c := (μ S)⁻¹) (ENNReal.inv_ne_zero.mpr (measure_ne_top μ S))))
    rwa [Measure.restrict_eq_self_of_ae_mem hρ] at h
  have hrn : q.rnDeriv μ =ᵐ[μ] S.indicator (fun _ => (μ S)⁻¹) := by
    rw [show q = μ.withDensity _ from cond_density μ hS]
    exact Measure.rnDeriv_withDensity _ (measurable_const.indicator hS)
  have hllr : llr ρ q =ᵐ[ρ] fun w => llr ρ μ w + Real.log (μ.real S) := by
    filter_upwards [hAC.ae_le (Measure.rnDeriv_mul_rnDeriv hρAC), hAC.ae_le hrn, hρ,
      Measure.rnDeriv_pos hρAC, hρAC.ae_le (Measure.rnDeriv_lt_top ρ q)] with w hmul hq hw hpos hfin
    have hmass : (μ S).toReal ≠ 0 := (ENNReal.toReal_pos hμ (measure_ne_top _ _)).ne'
    have hDeriv : (ρ.rnDeriv q w).toReal ≠ 0 := (ENNReal.toReal_pos hpos.ne' hfin.ne).ne'
    rw [Set.indicator_of_mem hw] at hq
    rw [Pi.mul_apply, hq] at hmul
    simp only [llr_def, ← hmul, ENNReal.toReal_mul, ENNReal.toReal_inv, Measure.real]
    rw [Real.log_mul hDeriv (inv_ne_zero hmass), Real.log_inv]
    ring
  have hIq : Integrable (llr ρ q) ρ := (hI.add (integrable_const _)).congr hllr.symm
  refine ⟨klDiv_ne_top hρAC hIq, ?_⟩
  rw [toReal_klDiv hρAC hIq, toReal_klDiv hAC hI, probReal_univ, probReal_univ,
    probReal_univ, add_sub_cancel_right, add_sub_cancel_right, integral_congr_ae hllr,
    integral_add hI (integrable_const _), integral_const, probReal_univ, one_smul]

private theorem cond_integral (μ : Measure W) (S : Set W) {F : W → ℝ} :
    (∫ w, F w ∂μ[|S]) = (∫ w in S, F w ∂μ)/μ.real S := by
  rw [ProbabilityTheory.cond, integral_smul_measure, ENNReal.toReal_inv, smul_eq_mul, div_eq_inv_mul]
  rfl

/-- Conditioning by a deterministic parameter event commutes with the
normalized likelihood update. This holds for every measurable test function. -/
theorem gibbs_cond_integral (μ : Measure W) [IsProbabilityMeasure μ]
    {L : W → ℝ} (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) {t : ℝ} (ht : 0 < t)
    {S : Set W} (hS : MeasurableSet S) (hμ : μ S ≠ 0) (F : W → ℝ) :
    (∫ w, F w ∂gibbs (μ[|S]) L t) = ∫ w, F w ∂(gibbs μ L t)[|S] := by
  let p := gibbs μ L t
  letI : IsProbabilityMeasure p := gibbs_probability μ hL h0 ht
  letI : IsProbabilityMeasure (μ[|S]) := cond_isProbabilityMeasure hμ
  let Z := partition μ L t
  have hZ : 0 < Z := partition_pos μ hL h0 ht
  let A := ∫ w in S, lossWeight L t w ∂μ
  have hSR : 0 < μ.real S := ENNReal.toReal_pos hμ (measure_ne_top _ _)
  have hA : 0 < A := by
    have h := partition_pos (μ[|S]) hL h0 ht
    unfold partition at h
    rw [cond_integral] at h
    exact (div_pos_iff_of_pos_right hSR).mp h
  have hD : Measurable (fun w => ENNReal.ofReal (lossWeight L t w/Z)) :=
    (Real.measurable_exp.comp (hL.neg.div_const t)).div_const Z |>.ennreal_ofReal
  have hrestrict (f : W → ℝ) : (∫ w in S, f w ∂p) =
      (∫ w in S, lossWeight L t w*f w ∂μ)/Z := by
    change (∫ w, f w ∂((μ.withDensity (fun w => ENNReal.ofReal (lossWeight L t w/Z))).restrict S)) = _
    rw [restrict_withDensity hS, integral_withDensity_eq_integral_toReal_smul hD
      (Eventually.of_forall fun _ => ENNReal.ofReal_lt_top), ← integral_div]
    apply integral_congr_ae
    filter_upwards [] with w
    have hf : 0 ≤ lossWeight L t w := (Real.exp_pos _).le
    rw [ENNReal.toReal_ofReal (div_nonneg hf hZ.le), smul_eq_mul]
    ring
  have hpS : p.real S = A/Z := by
    simpa only [setIntegral_const, smul_eq_mul, mul_one] using hrestrict (fun _ => 1)
  rw [integral_gibbs _ hL h0 ht, partition, cond_integral, cond_integral,
    cond_integral (gibbs μ L t), hrestrict F]
  change (_/μ.real S)/(A/μ.real S) = (_/Z)/p.real S
  rw [hpS]
  field_simp [hA.ne', hSR.ne', hZ.ne']

/-- Explicit normalizer bound from the prior's first and second moments. -/
theorem partition_ge_exp_neg_expectation (μ : Measure W) [IsProbabilityMeasure μ]
    {L : W → ℝ} (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w)
    (hLI : Integrable L μ) {t : ℝ} (ht : 0 < t) :
    Real.exp (-(∫ w, L w ∂μ)/t) ≤ partition μ L t := by
  have h := convexOn_exp.map_integral_le Real.continuous_exp.continuousOn
    isClosed_univ (Eventually.of_forall fun w => mem_univ (-L w/t)) (hLI.neg.div_const t)
    (lossWeight_integrable μ hL h0 ht)
  rw [integral_div, integral_neg] at h
  exact h

/-- Difference between the unrestricted posterior mean and the analysis-only
conditioned mean, bounded by the prior tail divided by the actual normalizer. -/
theorem gibbs_conditioned_mean_gap (μ : Measure W) [IsProbabilityMeasure μ]
    {L F U : W → ℝ} (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) (hF : Measurable F)
    (hU : Integrable U μ) (hFU : ∀ᵐ w ∂μ, |F w| ≤ U w) {t M : ℝ} (ht : 0 < t)
    {S : Set W} (hS : MeasurableSet S) (hμ : μ S ≠ 0) (hUS : ∀ w ∈ S, U w ≤ M) :
    |(∫ w, F w ∂gibbs μ L t)-(∫ w, F w ∂gibbs (μ[|S]) L t)| ≤
      (∫ w in Sᶜ, U w+M ∂μ)/partition μ L t := by
  let p := gibbs μ L t
  letI : IsProbabilityMeasure p := gibbs_probability μ hL h0 ht
  letI : IsProbabilityMeasure (μ[|S]) := cond_isProbabilityMeasure hμ
  have hp : p ≪ μ := withDensity_absolutelyContinuous _ _
  have hp' : μ ≪ p := absolutelyContinuous_tilted (lossWeight_integrable μ hL h0 ht)
  have hpS : p S ≠ 0 := fun h => hμ (hp' h)
  have hpSR : 0 < p.real S := ENNReal.toReal_pos hpS (measure_ne_top _ _)
  letI : IsProbabilityMeasure (p[|S]) := cond_isProbabilityMeasure hpS
  let m := ∫ w, F w ∂p[|S]
  have hm : |m| ≤ M := by
    have hbound : ∀ᵐ w ∂p[|S], ‖F w‖ ≤ M := by
      have hFU' : ∀ᵐ w ∂p[|S], |F w| ≤ U w := (cond_absolutelyContinuous.trans hp).ae_le hFU
      filter_upwards [hFU', ae_cond_mem (μ := p) hS] with w hw hs
      rw [Real.norm_eq_abs]
      exact hw.trans (hUS w hs)
    simpa [m, Real.norm_eq_abs] using norm_integral_le_of_norm_le_const hbound
  have hFI : Integrable F μ := hU.mono' hF.aestronglyMeasurable (by
    simpa only [Real.norm_eq_abs] using hFU)
  have hpFI := integrable_gibbs μ hL h0 ht hFI
  have hUp := integrable_gibbs μ hL h0 ht hU
  let D := fun w => F w-m
  let V := fun w => U w+M
  have hDI : Integrable D p := hpFI.sub (integrable_const m)
  have hVI : Integrable V p := hUp.add (integrable_const M)
  have hVμ : Integrable V μ := hU.add (integrable_const M)
  have hmeanS : (∫ w in S, D w ∂p) = 0 := by
    have h : m = (∫ w in S, F w ∂p)/p.real S := cond_integral p S
    have h' := (eq_div_iff hpSR.ne').mp h
    change (∫ w in S, F w-m ∂p) = 0
    rw [integral_sub hpFI.restrict (integrable_const m), setIntegral_const, smul_eq_mul]
    linarith only [h']
  have hmean : (∫ w, F w ∂p)-m = ∫ w in Sᶜ, D w ∂p := by
    have h : (∫ w, D w ∂p) = (∫ w, F w ∂p)-m := by
      change (∫ w, F w-m ∂p) = _
      rw [integral_sub hpFI (integrable_const m), integral_const, probReal_univ, one_smul]
    rw [← h, ← integral_add_compl hS hDI, hmeanS, zero_add]
  have hpoint : ∀ᵐ w ∂p.restrict Sᶜ, |D w| ≤ V w := by
    have h := hp.ae_le hFU
    filter_upwards [ae_mono Measure.restrict_le_self h] with w hw
    exact (abs_sub _ _).trans (add_le_add hw hm)
  have h1 : |∫ w in Sᶜ, D w ∂p| ≤ ∫ w in Sᶜ, V w ∂p :=
    abs_integral_le_integral_abs.trans (integral_mono_ae hDI.restrict.abs hVI.restrict hpoint)
  rw [gibbs_cond_integral μ hL h0 ht hS hμ]
  change |(∫ w, F w ∂p)-m| ≤ _
  rw [hmean]
  apply h1.trans
  rw [← integral_indicator hS.compl, integral_gibbs μ hL h0 ht]
  apply div_le_div_of_nonneg_right _ (partition_pos μ hL h0 ht).le
  rw [← integral_indicator hS.compl]
  have hP : ∀ᵐ w ∂μ, 0 ≤ Sᶜ.indicator V w := by
    filter_upwards [hFU] with w hw
    classical
    by_cases hwS : w ∈ Sᶜ
    · rw [indicator_of_mem hwS]
      exact add_nonneg ((abs_nonneg _).trans hw) ((abs_nonneg _).trans hm)
    · rw [indicator_of_notMem hwS]
  have hP' : ∀ᵐ w ∂μ, |lossWeight L t w*Sᶜ.indicator V w| ≤ |Sᶜ.indicator V w| := by
    filter_upwards [] with w
    rw [abs_mul, abs_of_nonneg (show 0 ≤ lossWeight L t w from (Real.exp_pos _).le)]
    exact mul_le_of_le_one_left (abs_nonneg _) (Real.exp_le_one_iff.mpr
      (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (h0 w)) ht.le))
  have hI := hVμ.indicator hS.compl
  have hprod : Integrable (fun w => lossWeight L t w*Sᶜ.indicator V w) μ := by
    have hW : AEStronglyMeasurable (lossWeight L t) μ :=
      (Real.measurable_exp.comp (hL.neg.div_const t)).aestronglyMeasurable
    exact hI.norm.mono' (hW.mul hI.aestronglyMeasurable) (by
      simpa only [Real.norm_eq_abs] using hP')
  exact integral_mono_ae hprod hI (by
    filter_upwards [hP, hP'] with w hw hw'
    exact (le_abs_self _).trans (hw'.trans_eq (abs_of_nonneg hw)))

/-- The loss incurred by transferring from a bounded analysis-only mean to
an unrestricted prediction, with an explicit uniform bound on their gap. -/
theorem risk_of_nearby_predictors {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] {f g : X → ℝ}
    (hf : Measurable f) (hg : Measurable g) (hY : Integrable (fun z : X × ℝ => z.2^2) D)
    {M a : ℝ} (hM : 0 ≤ M) (hgB : ∀ x, |g x| ≤ M)
    (hgap : ∀ x, |f x-g x| ≤ a) :
    Integrable (fun z : X × ℝ => (g z.1-z.2)^2) D ∧
    Integrable (fun z : X × ℝ => (f z.1-z.2)^2) D ∧
    risk D f ≤ risk D g+2*(M+(∫ z, |z.2| ∂D))*a+a^2 := by
  have hy : Integrable (fun z : X × ℝ => |z.2|) D := by
    apply ((integrable_const (1:ℝ)).add hY).mono'
      (continuous_abs.measurable.comp measurable_snd).aestronglyMeasurable
    exact Eventually.of_forall fun z => by
      change ‖|z.2|‖ ≤ 1+z.2^2
      rw [Real.norm_eq_abs, abs_abs, ← sq_abs]
      nlinarith [sq_nonneg (|z.2|-1)]
  have hI {v : X → ℝ} (hv : Measurable v) {B : ℝ} (hB : ∀ x, |v x| ≤ B) :
      Integrable (fun z : X × ℝ => (v z.1-z.2)^2) D := by
    apply (((integrable_const (B^2)).add hY).const_mul 2).mono'
      (((hv.comp measurable_fst).sub measurable_snd).pow_const 2).aestronglyMeasurable
    exact Eventually.of_forall fun z => by
      change ‖(v z.1-z.2)^2‖ ≤ 2*(B^2+z.2^2)
      rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]
      have hsq : (v z.1)^2 ≤ B^2 := (sq_le_sq).mpr ((hB z.1).trans (le_abs_self _))
      nlinarith only [hsq, sq_nonneg (v z.1+z.2)]
  have hF (x : X) : |f x| ≤ M+a := by
    have h := abs_add_le (f x-g x) (g x)
    rw [sub_add_cancel] at h
    linarith only [h, hgap x, hgB x]
  have hfI := hI hf hF
  have hgI := hI hg hgB
  have hpoint (z : X × ℝ) : (f z.1-z.2)^2 ≤
      (g z.1-z.2)^2 + 2*a*(M+|z.2|)+a^2 := by
    have h1 : |g z.1-z.2| ≤ M+|z.2| :=
      (abs_sub _ _).trans (add_le_add (hgB _) le_rfl)
    have h2 : |2*(g z.1-z.2)*(f z.1-g z.1)| ≤ 2*(M+|z.2|)*a := by
      rw [abs_mul, abs_mul, abs_of_nonneg (by norm_num : (0:ℝ) ≤ 2)]
      exact mul_le_mul (mul_le_mul_of_nonneg_left h1 (by norm_num)) (hgap _) (abs_nonneg _)
        (by positivity)
    have h3 : (f z.1-g z.1)^2 ≤ a^2 := by
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hgap z.1) 2
    nlinarith only [(le_abs_self _).trans h2, h3]
  refine ⟨hgI, hfI, ?_⟩
  have hY' : Integrable (fun z : X × ℝ => M+|z.2|) D := (integrable_const M).add hy
  have hlinear := hY'.const_mul (2*a)
  have h : (∫ z, (f z.1-z.2)^2 ∂D) ≤ ∫ z, (g z.1-z.2)^2+2*a*(M+|z.2|)+a^2 ∂D :=
    integral_mono hfI ((hgI.add hlinear).add (integrable_const (a^2))) hpoint
  have hYeq : (∫ z, M+|z.2| ∂D) = M+∫ z, |z.2| ∂D := by
    rw [integral_add (integrable_const M) hy, integral_const, probReal_univ, one_smul]
  have hadd := integral_add (hgI.add hlinear) (integrable_const (a^2))
  change (∫ z, (g z.1-z.2)^2+2*a*(M+|z.2|)+a^2 ∂D) =
    (∫ z, (g z.1-z.2)^2+2*a*(M+|z.2|) ∂D) + ∫ _, a^2 ∂D at hadd
  have hadd' := integral_add hgI hlinear
  change (∫ z, (g z.1-z.2)^2+2*a*(M+|z.2|) ∂D) =
    (∫ z, (g z.1-z.2)^2 ∂D) + ∫ z, 2*a*(M+|z.2|) ∂D at hadd'
  rw [hadd, hadd', integral_const_mul, hYeq, integral_const, probReal_univ, one_smul] at h
  unfold risk
  linarith only [h]

end
end NeuralGeneralization.Agnostic
