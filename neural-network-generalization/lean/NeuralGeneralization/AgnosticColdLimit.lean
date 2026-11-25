import NeuralGeneralization.AgnosticEntropy
import Mathlib.Topology.Algebra.Order.Field

/-! Weighted concentration of positive-temperature posteriors at a
continuous objective's fixed-width minimum. No boundedness of the raw
risk on the full parameter space is used. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Filter
open scoped Topology

noncomputable section

variable {W : Type*} [TopologicalSpace W]

/-- Continuous coercive objectives have global minimizers. It suffices that
one sublevel containing a reference parameter be compact. -/
theorem minimize_of_compact_sublevel (J : W → ℝ) (hJ : Continuous J)
    (v : W) (hK : IsCompact {w | J w ≤ J v}) :
    ∃ w, ∀ u, J w ≤ J u := by
  have hKne : ({w | J w ≤ J v} : Set W).Nonempty := ⟨v, by simp⟩
  obtain ⟨w, hw, hmin⟩ := hK.exists_isMinOn hKne hJ.continuousOn
  refine ⟨w, fun u => ?_⟩
  by_cases hu : J u ≤ J v
  · exact hmin hu
  · exact (show J w ≤ J v from hw).trans (le_of_not_ge hu)

/-- A continuous risk bounded on every minimizer remains bounded, up to
any positive slack, throughout a sufficiently low objective sublevel. -/
theorem exists_near_minimum_risk_bound (J R : W → ℝ) (hJ : Continuous J)
    (hR : Continuous R) (j B : ℝ) (hmin : ∀ w, j ≤ J w)
    (hK : IsCompact {w | J w ≤ j+1})
    (hRisk : ∀ w, J w = j → R w ≤ B) {ε : ℝ} (hε : 0 < ε) :
    ∃ δ > 0, ∀ w, J w ≤ j+δ → R w ≤ B+ε := by
  let S := {w | J w ≤ j+1} ∩ {w | B+ε ≤ R w}
  have hs : IsCompact S := hK.inter_right (isClosed_le continuous_const hR)
  by_cases hne : S.Nonempty
  · obtain ⟨w, hw, hwmin⟩ := hs.exists_isMinOn hne hJ.continuousOn
    have hwgt : j < J w := by
      refine lt_of_le_of_ne (hmin w) (fun he => ?_)
      exact (not_le_of_gt (show B < B+ε by linarith)) (hw.2.trans_eq rfl |>.trans (hRisk w he.symm))
    let δ := min 1 ((J w-j)/2)
    have hδ : 0 < δ := lt_min zero_lt_one (by linarith)
    refine ⟨δ, hδ, fun u hu => ?_⟩
    by_contra! h
    have huS : u ∈ S :=
      ⟨hu.trans (add_le_add (le_refl _) (min_le_left _ _)), h.le⟩
    have hJ₀ : J w ≤ J u := hwmin huS
    have hδ₀ : δ ≤ (J w-j)/2 := min_le_right _ _
    linarith
  · refine ⟨1, zero_lt_one, fun w hw => ?_⟩
    by_contra! h
    exact hne ⟨w, hw, h.le⟩

variable [MeasurableSpace W] [BorelSpace W]

/-- For a fixed full-support reference probability, the raw-risk tail on
a strict objective gap is exponentially small. The risk can be unbounded
provided its prior moment is finite. -/
theorem gibbs_weighted_gap (μ : Measure W) [IsProbabilityMeasure μ]
    (J R : W → ℝ) (hJ : Continuous J) (hJ₀ : ∀ w, 0 ≤ J w)
    (hRI : Integrable R μ) (hR₀ : ∀ w, 0 ≤ R w)
    (w₀ : W) {δ t : ℝ} (ht : 0 < t)
    (hμ : 0 < μ.real {w | J w < J w₀+δ/2}) :
    (∫ w in {w | J w₀+δ < J w}, R w ∂gibbs μ J t) ≤
      Real.exp (-δ/(2*t)) * (∫ w, R w ∂μ) / μ.real {w | J w < J w₀+δ/2} := by
  let U := {w | J w < J w₀+δ/2}
  let V := {w | J w₀+δ < J w}
  have hU : MeasurableSet U := (isOpen_lt hJ continuous_const).measurableSet
  have hV : MeasurableSet V := (isOpen_lt continuous_const hJ).measurableSet
  have hw := lossWeight_integrable μ hJ.measurable hJ₀ ht
  have hZ : 0 < partition μ J t := partition_pos μ hJ.measurable hJ₀ ht
  have hlo : Real.exp (-(J w₀+δ/2)/t)*μ.real U ≤ partition μ J t := by
    rw [mul_comm, ← smul_eq_mul, ← setIntegral_const]
    refine (setIntegral_mono_on (integrable_const _).integrableOn hw.integrableOn hU ?_).trans
      (setIntegral_le_integral hw (Eventually.of_forall fun _ => (Real.exp_pos _).le))
    intro w hwU
    unfold lossWeight
    exact Real.exp_le_exp.mpr (div_le_div_of_nonneg_right (neg_le_neg hwU.le) ht.le)
  have hI : Integrable (fun w => lossWeight J t w * V.indicator R w) μ := by
    have hr := hRI.indicator hV
    apply hr.norm.mono'
    · exact hw.aestronglyMeasurable.mul hr.aestronglyMeasurable
    · exact Eventually.of_forall fun w => by
        rw [norm_mul, Real.norm_eq_abs (lossWeight J t w), lossWeight, abs_of_pos (Real.exp_pos _)]
        exact mul_le_of_le_one_left (norm_nonneg (V.indicator R w))
          (Real.exp_le_one_iff.mpr (div_nonpos_of_nonpos_of_nonneg
            (neg_nonpos.mpr (hJ₀ w)) ht.le))
  have hhi : (∫ w, lossWeight J t w*V.indicator R w ∂μ) ≤
      Real.exp (-(J w₀+δ)/t)*(∫ w, R w ∂μ) := by
    rw [← integral_const_mul]
    refine integral_mono hI (hRI.const_mul _) (fun w => ?_)
    by_cases h : w ∈ V
    · rw [indicator_of_mem h]
      exact mul_le_mul_of_nonneg_right (Real.exp_le_exp.mpr
        (div_le_div_of_nonneg_right (neg_le_neg h.le) ht.le)) (hR₀ w)
    · rw [indicator_of_notMem h, mul_zero]
      exact mul_nonneg (Real.exp_pos _).le (hR₀ w)
  change (∫ w in V, R w ∂gibbs μ J t) ≤ Real.exp (-δ/(2*t))*(∫ w, R w ∂μ)/μ.real U
  rw [← integral_indicator hV, integral_gibbs μ hJ.measurable hJ₀ ht]
  calc
    _ ≤ (Real.exp (-(J w₀+δ)/t)*(∫ w, R w ∂μ)) / partition μ J t :=
      div_le_div_of_nonneg_right hhi hZ.le
    _ ≤ (Real.exp (-(J w₀+δ)/t)*(∫ w, R w ∂μ)) /
        (Real.exp (-(J w₀+δ/2)/t)*μ.real U) :=
      div_le_div_of_nonneg_left (mul_nonneg (Real.exp_pos _).le (integral_nonneg hR₀))
        (mul_pos (Real.exp_pos _) hμ) hlo
    _ = _ := by
      rw [div_mul_eq_div_div, mul_div_right_comm, ← Real.exp_sub]
      congr 3
      ring

/-- The positive-temperature upper bound converges to at most the maximum
risk on all global minimizers. The filter formulation records exactly
that every strictly larger bound holds for all sufficiently low temperatures. -/
theorem gibbs_eventually_risk_le_of_minimizers (μ : Measure W)
    [IsProbabilityMeasure μ] (J R : W → ℝ) (hJ : Continuous J) (hR : Continuous R)
    (hJ₀ : ∀ w, 0 ≤ J w) (hR₀ : ∀ w, 0 ≤ R w) (hRI : Integrable R μ)
    (hfull : ∀ U : Set W, IsOpen U → U.Nonempty → 0 < μ.real U)
    (v : W) (hmin : ∀ w, J v ≤ J w) (hK : IsCompact {w | J w ≤ J v+1})
    {B : ℝ} (hB : ∀ w, J w = J v → R w ≤ B) :
    ∀ ε > 0, ∀ᶠ t in 𝓝[>] (0:ℝ), (∫ w, R w ∂gibbs μ J t) ≤ B+ε := by
  intro ε hε
  obtain ⟨δ, hδ, hlocal⟩ := exists_near_minimum_risk_bound J R hJ hR (J v) B
    hmin hK hB (show 0 < ε/2 by positivity)
  let U := {w | J w < J v+δ/2}
  have hU : IsOpen U := isOpen_lt hJ continuous_const
  have hv : v ∈ U := by change J v < J v+δ/2; linarith
  have hμ := hfull U hU ⟨v, hv⟩
  let K := (∫ w, R w ∂μ)/μ.real U
  have hK₀ : 0 ≤ K := div_nonneg (integral_nonneg hR₀) hμ.le
  have hneg : -(δ/2) < 0 := by linarith
  have haux : Tendsto (fun t : ℝ => Real.exp (-δ/(2*t))) (𝓝[>] (0:ℝ)) (𝓝 0) := by
    have h := Real.tendsto_exp_atBot.comp
      (tendsto_inv_nhdsGT_zero.const_mul_atTop_of_neg hneg)
    convert h using 1
    ext t
    congr 1
    ring
  have hTail : ∀ᶠ t in 𝓝[>] (0:ℝ), Real.exp (-δ/(2*t))*K < ε/2 := by
    apply (tendsto_order.mp (show Tendsto (fun t => Real.exp (-δ/(2*t))*K)
      (𝓝[>] (0:ℝ)) (𝓝 0) by simpa only [zero_mul] using haux.mul_const K)).2
    positivity
  filter_upwards [self_mem_nhdsWithin (s := Ioi (0:ℝ)), hTail] with t ht htail
  let π := gibbs μ J t
  letI : IsProbabilityMeasure π := gibbs_probability μ hJ.measurable hJ₀ ht
  have hrI := integrable_gibbs μ hJ.measurable hJ₀ ht hRI
  let G := {w | J w ≤ J v+δ}
  have hG : MeasurableSet G := measurableSet_le hJ.measurable measurable_const
  have hC : 0 ≤ B+ε/2 := by linarith [hR₀ v, hB v rfl]
  have hgood : (∫ w in G, R w ∂π) ≤ B+ε/2 := by
    refine (setIntegral_mono_on hrI.integrableOn (integrable_const _).integrableOn hG hlocal).trans ?_
    rw [setIntegral_const, smul_eq_mul]
    exact mul_le_of_le_one_left hC measureReal_le_one
  have ht' := gibbs_weighted_gap μ J R hJ hJ₀ hRI hR₀ v ht hμ
  change (∫ w in {w | J v+δ < J w}, R w ∂π) ≤ _ at ht'
  have hG' : Gᶜ = {w | J v+δ < J w} := by ext w; simp [G, not_le]
  rw [← hG', mul_div_assoc] at ht'
  have hsum := integral_add_compl hG hrI
  change (∫ w, R w ∂π) ≤ _
  linarith

end
end NeuralGeneralization.Agnostic
