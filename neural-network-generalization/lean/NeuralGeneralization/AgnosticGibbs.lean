import NeuralGeneralization.AgnosticRawRisk
import NeuralGeneralization.AgnosticCalibration
import Mathlib.MeasureTheory.Integral.DominatedConvergence
import Mathlib.MeasureTheory.Integral.Bochner.ContinuousLinearMap

/-! The actual raw Gaussian likelihood, its normalization, and its free energy.
The parameter law is arbitrary in these lemmas. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Filter
open scoped Topology ENNReal

noncomputable section

variable {W : Type*} [MeasurableSpace W]

def lossWeight (L : W → ℝ) (t : ℝ) (w : W) : ℝ := Real.exp (-L w / t)

def partition (μ : Measure W) (L : W → ℝ) (t : ℝ) : ℝ :=
  ∫ w, lossWeight L t w ∂μ

def freeEnergy (μ : Measure W) (L : W → ℝ) (t : ℝ) : ℝ :=
  -t * Real.log (partition μ L t)

/-- (t=2lambda/omega) for empirical mean loss, or (t=T_n/n)
for the manuscript using the sum of squared residuals. -/
def gibbs (μ : Measure W) (L : W → ℝ) (t : ℝ) : Measure W :=
  μ.withDensity (fun w => ENNReal.ofReal (lossWeight L t w / partition μ L t))

lemma lossWeight_integrable (μ : Measure W) [IsFiniteMeasure μ] {L : W → ℝ}
    (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) {t : ℝ} (ht : 0 < t) :
    Integrable (lossWeight L t) μ := by
  apply (integrable_const (1:ℝ)).mono'
  · exact (Real.measurable_exp.comp (hL.neg.div_const t)).aestronglyMeasurable
  · exact Eventually.of_forall fun w => by
      rw [lossWeight, Real.norm_eq_abs, abs_of_pos (Real.exp_pos _), Real.exp_le_one_iff]
      exact div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (h0 w)) ht.le

lemma partition_pos (μ : Measure W) [IsProbabilityMeasure μ] {L : W → ℝ}
    (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) {t : ℝ} (ht : 0 < t) :
    0 < partition μ L t :=
  integral_exp_pos (lossWeight_integrable μ hL h0 ht)

lemma partition_le_one (μ : Measure W) [IsProbabilityMeasure μ] {L : W → ℝ}
    (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) {t : ℝ} (ht : 0 < t) :
    partition μ L t ≤ 1 := by
  simpa only [partition, integral_const, probReal_univ, one_smul] using
    integral_mono (lossWeight_integrable μ hL h0 ht) (integrable_const (1:ℝ))
      (fun w => Real.exp_le_one_iff.mpr
        (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (h0 w)) ht.le))

lemma gibbs_probability (μ : Measure W) [IsProbabilityMeasure μ] {L : W → ℝ}
    (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) {t : ℝ} (ht : 0 < t) :
    IsProbabilityMeasure (gibbs μ L t) := by
  have hZ := partition_pos μ hL h0 ht
  have hf : Integrable (fun w => lossWeight L t w / partition μ L t) μ :=
    (lossWeight_integrable μ hL h0 ht).div_const _
  constructor
  rw [gibbs, withDensity_apply _ MeasurableSet.univ, Measure.restrict_univ,
    ← ofReal_integral_eq_lintegral_ofReal hf
      (Eventually.of_forall fun _ => div_nonneg (Real.exp_pos _).le hZ.le),
    integral_div, ← partition, div_self hZ.ne', ENNReal.ofReal_one]

theorem integral_gibbs (μ : Measure W) [IsProbabilityMeasure μ] {L : W → ℝ}
    (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) {t : ℝ} (ht : 0 < t)
    (f : W → ℝ) :
    (∫ w, f w ∂gibbs μ L t) = (∫ w, lossWeight L t w * f w ∂μ) / partition μ L t := by
  have hZ := partition_pos μ hL h0 ht
  have hm : Measurable (fun w => ENNReal.ofReal (lossWeight L t w / partition μ L t)) :=
    ENNReal.measurable_ofReal.comp ((Real.measurable_exp.comp (hL.neg.div_const t)).div_const _)
  unfold gibbs
  rw [integral_withDensity_eq_integral_toReal_smul hm
    (Eventually.of_forall fun _ => ENNReal.ofReal_lt_top)]
  rw [← integral_div]
  apply integral_congr_ae
  filter_upwards [] with w
  rw [ENNReal.toReal_ofReal
    (div_nonneg (show 0 ≤ lossWeight L t w from (Real.exp_pos _).le) hZ.le), smul_eq_mul]
  ring

theorem partition_mono (μ : Measure W) [IsProbabilityMeasure μ] {L : W → ℝ}
    (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) :
    MonotoneOn (partition μ L) (Ioi 0) := by
  intro a ha b hb hab
  apply integral_mono (lossWeight_integrable μ hL h0 ha) (lossWeight_integrable μ hL h0 hb)
  intro w
  unfold lossWeight
  apply Real.exp_le_exp.mpr
  rw [neg_div, neg_div, neg_le_neg_iff]
  exact div_le_div_of_nonneg_left (h0 w) ha hab

theorem partition_continuousOn (μ : Measure W) [IsProbabilityMeasure μ] {L : W → ℝ}
    (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) :
    ContinuousOn (partition μ L) (Ioi 0) := by
  intro t ht
  have ht' : 0 < t := ht
  apply tendsto_integral_filter_of_dominated_convergence (bound := fun _ : W => 1)
  · exact Eventually.of_forall fun u =>
      (Real.measurable_exp.comp (hL.neg.div_const u)).aestronglyMeasurable
  · filter_upwards [self_mem_nhdsWithin (s := Ioi (0:ℝ)) (a := t)] with u hu
    exact Eventually.of_forall fun w => by
      rw [lossWeight, Real.norm_eq_abs, abs_of_pos (Real.exp_pos _), Real.exp_le_one_iff]
      exact div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (h0 w)) (le_of_lt hu)
  · exact integrable_const _
  · exact Eventually.of_forall fun w => by
      unfold lossWeight
      exact Real.continuous_exp.continuousAt.tendsto.comp
        ((continuousAt_const.div continuousAt_id ht'.ne').continuousWithinAt)

theorem freeEnergy_nonneg (μ : Measure W) [IsProbabilityMeasure μ] {L : W → ℝ}
    (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) {t : ℝ} (ht : 0 < t) :
    0 ≤ freeEnergy μ L t := by
  rw [freeEnergy, neg_mul, ← mul_neg]
  exact mul_nonneg ht.le (neg_nonneg.mpr (Real.log_nonpos
    (partition_pos μ hL h0 ht).le (partition_le_one μ hL h0 ht)))

theorem freeEnergy_le_prior (μ : Measure W) [IsProbabilityMeasure μ] {L : W → ℝ}
    (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) (hI : Integrable L μ) {t : ℝ} (ht : 0 < t) :
    freeEnergy μ L t ≤ ∫ w, L w ∂μ := by
  let M := ∫ w, L w ∂μ
  have hleft : Integrable (fun w => Real.exp (-M/t) * (1 + (M-L w)/t)) μ :=
    ((integrable_const _).add (((integrable_const M).sub hI).div_const t)).const_mul _
  have hpoint (w : W) : Real.exp (-M/t) * (1 + (M-L w)/t) ≤ lossWeight L t w := by
    rw [lossWeight, show -L w / t = -M/t + (M-L w)/t by ring, Real.exp_add]
    exact mul_le_mul_of_nonneg_left (by linarith [Real.add_one_le_exp ((M - L w)/t)])
      (Real.exp_pos _).le
  have h := integral_mono hleft (lossWeight_integrable μ hL h0 ht) hpoint
  have hdiff : Integrable (fun w => M - L w) μ := (integrable_const M).sub hI
  rw [integral_const_mul, integral_add (integrable_const (1:ℝ)) (hdiff.div_const t),
    integral_div, integral_sub (integrable_const M) hI] at h
  simp only [integral_const, probReal_univ, one_smul] at h
  change Real.exp (-M/t) * (1+(M-M)/t) ≤ partition μ L t at h
  simp at h
  have hh := Real.log_le_log (Real.exp_pos _) h
  rw [Real.log_exp] at hh
  unfold freeEnergy
  nlinarith [(div_le_iff₀ ht).mp hh]

theorem freeEnergy_calibration (μ : Measure W) [IsProbabilityMeasure μ] {L : W → ℝ}
    (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) (hI : Integrable L μ)
    {ω b ρ q θ : ℝ} (hω : 0 < ω) (hb : 0 < b) (hρ : 0 < ρ)
    (hq : 0 ≤ q) (hθ : 0 < θ) :
    let F := fun l => freeEnergy μ L (2*l/ω)
    ∃! l : ℝ, 0 < l ∧ l ^ (ρ+q) = θ * (2*F l + l*b)^q := by
  intro F
  have hdomain (l : ℝ) (hl : l ∈ Ioi (0:ℝ)) : 2*l/ω ∈ Ioi (0:ℝ) := by
    have : 0 < l := hl
    exact div_pos (mul_pos two_pos this) hω
  have hscale : ContinuousOn (fun l : ℝ => 2*l/ω) (Ioi 0) :=
    (continuousOn_const.mul continuousOn_id).div_const _
  have hZ : ContinuousOn (fun l => partition μ L (2*l/ω)) (Ioi 0) :=
    (partition_continuousOn μ hL h0).comp hscale hdomain
  have hzpos (l : ℝ) (hl : l ∈ Ioi (0:ℝ)) : 0 < partition μ L (2*l/ω) :=
    partition_pos μ hL h0 (hdomain l hl)
  have hcont : ContinuousOn F (Ioi 0) :=
    hscale.neg.mul (hZ.log fun l hl => (hzpos l hl).ne')
  refine calibration_existsUnique F hb hρ hq hθ (integral_nonneg h0)
    (fun l hl => ⟨freeEnergy_nonneg μ hL h0 (hdomain l hl),
      freeEnergy_le_prior μ hL h0 hI (hdomain l hl)⟩) hcont ?_
  intro a ha b' hb' hab
  have hlog := Real.log_le_log (hzpos a ha)
    (partition_mono μ hL h0 (hdomain a ha) (hdomain b' hb')
      (div_le_div_of_nonneg_right (by linarith) hω.le))
  have ha' : a ≠ 0 := (show 0 < a from ha).ne'
  have hb'' : b' ≠ 0 := (show 0 < b' from hb').ne'
  have heq (x : ℝ) (hx : x ≠ 0) :
      F x / x = -(2/ω) * Real.log (partition μ L (2*x/ω)) := by
    dsimp [F, freeEnergy]
    field_simp
  dsimp only
  rw [heq a ha', heq b' hb'']
  exact mul_le_mul_of_nonpos_left hlog (neg_nonpos.mpr (div_nonneg (by norm_num) hω.le))

end
end NeuralGeneralization.Agnostic
