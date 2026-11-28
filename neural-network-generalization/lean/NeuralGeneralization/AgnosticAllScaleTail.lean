import NeuralGeneralization.AgnosticAllScaleCalibration
import Mathlib.MeasureTheory.Function.L2Space

/-! Width-independent weighted Gibbs tails from the operator-norm tail
and the prior's second moment of the raw population risk. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set InformationTheory
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 3100000

def allScaleTailConstant (H : ℕ) (R₀ V₀ : ℝ) : ℝ :=
  R₀+Real.sqrt (V₀*((H:ℝ)+1))

def allScaleTailCutoff (H n : ℕ) (R₀ V₀ : ℝ) : ℝ :=
  max 16 (4*Real.log (allScaleTailConstant H R₀ V₀*(n:ℝ)^3))

private theorem setIntegral_nonneg_cauchy {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsFiniteMeasure μ] (R : W → ℝ) (hR : Measurable R)
    (hR0 : ∀ w, 0 ≤ R w) (hRsq : Integrable (fun w => (R w)^2) μ)
    (B : Set W) (hB : MeasurableSet B) :
    (∫ w in B, R w ∂μ) ≤ Real.sqrt (∫ w, (R w)^2 ∂μ)*Real.sqrt (μ.real B) := by
  let f := B.indicator (fun _ : W => (1:ℝ))
  have hf : Measurable f := measurable_const.indicator hB
  have hF0 (w : W) : 0 ≤ f w := indicator_nonneg (fun _ _ => zero_le_one) _
  have hfSq (w : W) : (f w)^2 = f w := by by_cases hw : w ∈ B <;> simp [f,hw]
  have hFR (w : W) : R w*f w = B.indicator R w := by
    by_cases hw : w ∈ B <;> simp [f,hw]
  have hRp := (memLp_two_iff_integrable_sq hR.aestronglyMeasurable).mpr hRsq
  have hFp : MemLp f 2 μ := by
    apply (memLp_two_iff_integrable_sq hf.aestronglyMeasurable).mpr
    simp_rw [hfSq]
    exact (integrable_const (1:ℝ)).indicator hB
  have hCp : (2:ℝ).HolderConjugate 2 := by rw [Real.holderConjugate_iff]; norm_num
  have hz : ENNReal.ofReal (2:ℝ) = 2 := by norm_num
  have h := integral_mul_le_Lp_mul_Lq_of_nonneg hCp
    (ae_of_all _ hR0) (ae_of_all _ hF0) (hz.symm ▸ hRp) (hz.symm ▸ hFp)
  simp only [Real.rpow_two,← Real.sqrt_eq_rpow,hfSq,hFR,integral_indicator hB] at h
  simpa [f,integral_indicator hB,← Real.sqrt_eq_rpow] using h

/-- Cauchy--Schwarz restricted to a measurable subset of a finite prior. -/
theorem set_integral_nonneg_cauchy_schwarz {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsFiniteMeasure μ] (R : W → ℝ) (hR : Measurable R)
    (hR0 : ∀ w, 0 ≤ R w) (hRsq : Integrable (fun w => (R w)^2) μ)
    (B : Set W) (hB : MeasurableSet B) :
    (∫ w in B, R w ∂μ) ≤ Real.sqrt (∫ w, (R w)^2 ∂μ)*Real.sqrt (μ.real B) :=
  setIntegral_nonneg_cauchy μ R hR hR0 hRsq B hB

/-- The exact weighted joint tail in the all-prior-scales proof. -/
theorem all_scale_joint_tail_at_cutoff {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L K R : W → ℝ)
    (hL : Measurable L) (hK : Measurable K) (hR : Measurable R)
    (hL0 : ∀ w, 0 ≤ L w) (hR0 : ∀ w, 0 ≤ R w)
    {H n : ℕ} (hn : 0 < n) {R₀ V₀ ω l b : ℝ} (hR₀ : 0 < R₀)
    (hω : 1 ≤ ω) (hl : 0 < l) (hRI : Integrable R μ)
    (hRM : (∫ w, R w ∂μ) ≤ R₀)
    (hRsq : Integrable (fun w => (R w)^2) μ)
    (hV : (∫ w, (R w)^2 ∂μ) ≤ V₀)
    (hTail : ∀ k ≥ 128, μ.real {w | k < K w} ≤ ((H:ℝ)+1)*Real.exp (-ω*k/16))
    (hbCut : allScaleTailCutoff H n R₀ V₀ ≤ b) :
    let t := 2*l/ω
    let F := freeEnergy μ L t
    let u := 2*F+l*b
    (∫ w in {w | u < L w+l*K w/16}, R w ∂gibbs μ L t) ≤ ((n:ℝ)^3)⁻¹ := by
  intro t F u
  have hω0 : 0 < ω := zero_lt_one.trans_le hω
  have ht : 0 < t := by unfold t; positivity
  have hF := freeEnergy_nonneg μ hL hL0 ht
  change 0 ≤ F at hF
  have hb : 16 ≤ b := (le_max_left _ _).trans hbCut
  have hu : 16*l ≤ u := by
    unfold u
    nlinarith only [hF,mul_le_mul_of_nonneg_left hb hl.le]
  have hU128 : 128 ≤ 8*u/l := (le_div_iff₀ hl).2 (by linarith only [hu])
  let G := {w | u < L w+l*K w/16}
  let B := {w | 8*u/l < K w}
  let C := allScaleTailConstant H R₀ V₀
  let z := -ω*u/(4*l)
  have hG : MeasurableSet G := measurableSet_lt measurable_const (hL.add ((hK.const_mul l).div_const 16))
  have hB : MeasurableSet B := measurableSet_lt measurable_const hK
  have hBound (w : W) :
      lossWeight L t w*G.indicator R w ≤ Real.exp z*R w+B.indicator R w := by
    by_cases hw : w ∈ G
    · rw [indicator_of_mem hw]
      by_cases hB' : w ∈ B
      · rw [indicator_of_mem hB']
        have hW : lossWeight L t w ≤ 1 := Real.exp_le_one_iff.mpr
          (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hL0 w)) ht.le)
        exact (mul_le_of_le_one_left (hR0 w) hW).trans
          (le_add_of_nonneg_left (by positivity [hR0 w]))
      · rw [indicator_of_notMem hB',add_zero]
        change ¬ 8*u/l < K w at hB'
        have hK' := (le_div_iff₀ hl).1 (le_of_not_gt hB')
        change u < L w+l*K w/16 at hw
        have hL' : u/2 ≤ L w := by nlinarith only [hw,hK']
        apply mul_le_mul_of_nonneg_right _ (hR0 w)
        unfold lossWeight
        apply Real.exp_le_exp.mpr
        have he : -(u/2)/t = z := by unfold t z; field_simp; ring
        exact (div_le_div_of_nonneg_right (neg_le_neg hL') ht.le).trans_eq he
    · rw [indicator_of_notMem hw,mul_zero]
      exact add_nonneg (by positivity [hR0 w]) (indicator_nonneg (fun _ _ => hR0 _) _)
  let e := Real.exp z
  have hBI : Integrable (B.indicator R) μ := hRI.indicator hB
  have hDom : Integrable (fun w => e*R w+B.indicator R w) μ := (hRI.const_mul e).add hBI
  have hIG : Integrable (fun w => lossWeight L t w*G.indicator R w) μ := by
    apply hDom.mono'
    · exact ((Real.measurable_exp.comp (hL.neg.div_const t)).mul (hR.indicator hG)).aestronglyMeasurable
    · refine ae_of_all _ fun w => ?_
      have hw : 0 ≤ lossWeight L t w := Real.exp_nonneg _
      have hg : 0 ≤ G.indicator R w := indicator_nonneg (fun _ _ => hR0 _) _
      rw [Real.norm_of_nonneg (mul_nonneg hw hg)]
      exact hBound w
  have hBmass : μ.real B ≤ ((H:ℝ)+1)*(Real.exp z)^2 := by
    have he : -ω*(8*u/l)/16 = z*2 := by unfold z; ring
    have h := hTail _ hU128
    rwa [he,Real.exp_mul,Real.rpow_two] at h
  have hV0 : 0 ≤ V₀ := (integral_nonneg (fun w => sq_nonneg (R w))).trans hV
  have hcB := setIntegral_nonneg_cauchy μ R hR hR0 hRsq B hB
  have hBbound : (∫ w, B.indicator R w ∂μ) ≤ Real.sqrt (V₀*((H:ℝ)+1))*e := by
    rw [integral_indicator hB]
    apply hcB.trans
    apply (mul_le_mul (Real.sqrt_le_sqrt hV) (Real.sqrt_le_sqrt hBmass)
      (Real.sqrt_nonneg _) (Real.sqrt_nonneg _)).trans_eq
    rw [Real.sqrt_mul (by positivity : 0 ≤ (H:ℝ)+1), Real.sqrt_sq (Real.exp_nonneg _),
      Real.sqrt_mul hV0]
    ring
  have hNum : (∫ w, lossWeight L t w*G.indicator R w ∂μ) ≤ e*C := by
    have h := integral_mono hIG hDom hBound
    rw [integral_add (hRI.const_mul _) hBI,integral_const_mul] at h
    have hR' := mul_le_mul_of_nonneg_left hRM (Real.exp_nonneg z)
    unfold C allScaleTailConstant
    nlinarith only [h,hBbound,hR']
  have hzPos := partition_pos μ hL hL0 ht
  have heZ : e/partition μ L t = Real.exp (-ω*b/4) := by
    have he : z-Real.log (partition μ L t) = -ω*b/4 := by
      unfold z u F freeEnergy t
      field_simp
      ring
    rw [← Real.exp_log hzPos,← Real.exp_sub,he]
  have hωb : -ω*b/4 ≤ -b/4 := by
    nlinarith only [mul_le_mul_of_nonneg_right hω (show 0 ≤ b by linarith only [hb])]
  have hC : 0 < C := by unfold C allScaleTailConstant; positivity
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hcb : -b/4 ≤ -Real.log (C*(n:ℝ)^3) := by
    have hh : 4*Real.log (C*(n:ℝ)^3) ≤ b := (le_max_right _ _).trans hbCut
    linarith only [hh]
  change (∫ w in G, R w ∂gibbs μ L t) ≤ _
  rw [← integral_indicator hG,integral_gibbs μ hL hL0 ht]
  calc
    _ ≤ e*C/partition μ L t := div_le_div_of_nonneg_right hNum hzPos.le
    _ = Real.exp (-ω*b/4)*C := by rw [mul_comm e C,mul_div_assoc,heZ,mul_comm]
    _ ≤ Real.exp (-Real.log (C*(n:ℝ)^3))*C :=
      mul_le_mul_of_nonneg_right (Real.exp_le_exp.mpr (hωb.trans hcb)) hC.le
    _ = _ := by rw [Real.exp_neg,Real.exp_log (by positivity)]; field_simp

theorem all_scale_joint_tail {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L K R : W → ℝ)
    (hL : Measurable L) (hK : Measurable K) (hR : Measurable R)
    (hL0 : ∀ w, 0 ≤ L w) (hR0 : ∀ w, 0 ≤ R w)
    {H n : ℕ} (hn : 0 < n) {R₀ V₀ ω l : ℝ} (hR₀ : 0 < R₀)
    (hω : 1 ≤ ω) (hl : 0 < l) (hRI : Integrable R μ)
    (hRM : (∫ w, R w ∂μ) ≤ R₀)
    (hRsq : Integrable (fun w => (R w)^2) μ)
    (hV : (∫ w, (R w)^2 ∂μ) ≤ V₀)
    (hTail : ∀ k ≥ 128, μ.real {w | k < K w} ≤ ((H:ℝ)+1)*Real.exp (-ω*k/16)) :
    let t := 2*l/ω
    let F := freeEnergy μ L t
    let b := allScaleTailCutoff H n R₀ V₀
    let u := 2*F+l*b
    (∫ w in {w | u < L w+l*K w/16}, R w ∂gibbs μ L t) ≤ ((n:ℝ)^3)⁻¹ :=
  all_scale_joint_tail_at_cutoff μ L K R hL hK hR hL0 hR0 hn hR₀ hω hl hRI hRM hRsq hV hTail le_rfl

end
end NeuralGeneralization.Agnostic
