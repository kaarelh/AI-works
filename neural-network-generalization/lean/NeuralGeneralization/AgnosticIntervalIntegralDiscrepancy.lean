import Mathlib.MeasureTheory.Integral.Layercake
import Mathlib.MeasureTheory.Measure.Lebesgue.Basic
import Mathlib.Topology.Order.IntermediateValue
import Mathlib.Topology.Order.Compact

/-! A local empirical CDF bound controls integration of Lipschitz tests. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open scoped ENNReal NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6500000

theorem monotone_interval_strict_superlevel {a b : ℝ} (hab : a ≤ b) (f : ℝ → ℝ)
    (hc : Continuous f) (hm : MonotoneOn f (Icc a b)) {t : ℝ}
    (ht : f a ≤ t) (ht' : t ≤ f b) :
    ∃ u ∈ Icc a b, {x | t < f x} ∩ Ioc a b = Ioc u b := by
  let E := Icc a b ∩ f ⁻¹' {t}
  have hC : IsCompact E := (isCompact_Icc : IsCompact (Icc a b)).inter_right (isClosed_singleton.preimage hc)
  obtain ⟨x,hx,hEq⟩ := intermediate_value_Icc hab hc.continuousOn (show t ∈ Icc (f a) (f b) from ⟨ht,ht'⟩)
  have hNE : E.Nonempty := ⟨x,hx,hEq⟩
  obtain ⟨u,hu,hGreat⟩ := hC.exists_isGreatest hNE
  have hu₁ : u ∈ Icc a b := hu.1
  have huEq : f u = t := hu.2
  refine ⟨u,hu₁,?_⟩
  ext y
  constructor
  · intro hy
    have hy₁ : y ∈ Icc a b := ⟨hy.2.1.le,hy.2.2⟩
    refine ⟨lt_of_not_ge fun h => ?_,hy.2.2⟩
    have hOrd := hm hy₁ hu₁ h
    rw [huEq] at hOrd
    exact (not_lt_of_ge hOrd) hy.1
  · intro hy
    have ha : a < y := hu₁.1.trans_lt hy.1
    have hy₁ : y ∈ Icc a b := ⟨ha.le,hy.2⟩
    have hOrd := hm hu₁ hy₁ hy.1.le
    rw [huEq] at hOrd
    have hNe : f y ≠ t := fun he => (not_le_of_gt hy.1) (hGreat ⟨hy₁,he⟩)
    exact ⟨lt_of_le_of_ne hOrd (Ne.symm hNe),ha,hy.2⟩

theorem monotone_interval_integral_discrepancy (μ ν : Measure ℝ)
    [IsFiniteMeasure μ] [IsFiniteMeasure ν] {a b e : ℝ} (hab : a ≤ b)
    (hCDF : ∀ u ∈ Icc a b, |ν.real (Ioc u b)-μ.real (Ioc u b)| ≤ e)
    (f : ℝ → ℝ) (hc : Continuous f)
    (hm : MonotoneOn f (Icc a b)) (hFa : f a = 0) :
    |(∫ x in Ioc a b,f x ∂ν)-(∫ x in Ioc a b,f x ∂μ)| ≤ e*f b := by
  have hf := hc.measurable
  let I := Ioc a b
  let V := Ioc (0:ℝ) (f b)
  let T (ρ : Measure ℝ) (t : ℝ) := (ρ.restrict I).real {x | t < f x}
  have hFb : 0 ≤ f b := hFa ▸ hm ⟨le_rfl,hab⟩ ⟨hab,le_rfl⟩ hab
  have hBounds (x : ℝ) (hx : x ∈ I) : 0 ≤ f x ∧ f x ≤ f b := by
    have hx' : x ∈ Icc a b := ⟨hx.1.le,hx.2⟩
    exact ⟨hFa ▸ hm ⟨le_rfl,hab⟩ hx' hx.1.le,hm hx' ⟨hab,le_rfl⟩ hx.2⟩
  have hT (ρ : Measure ℝ) [IsFiniteMeasure ρ] : Measurable (T ρ) :=
    (show Antitone (T ρ) from fun _ _ h => measureReal_mono (fun _ hx => h.trans_lt hx)).measurable
  have hTI (ρ : Measure ℝ) [IsFiniteMeasure ρ] : IntegrableOn (T ρ) V := by
    haveI : IsFiniteMeasure (volume.restrict V) := ⟨by
      rw [Measure.restrict_apply_univ,Real.volume_Ioc]
      exact ENNReal.ofReal_lt_top⟩
    exact (integrable_const ((ρ.restrict I).real univ)).mono' (hT ρ).aestronglyMeasurable
      (ae_of_all _ fun t => by
        rw [Real.norm_of_nonneg measureReal_nonneg]
        exact measureReal_mono (subset_univ _))
  have hCake (ρ : Measure ℝ) [IsFiniteMeasure ρ] :
      (∫ x in I, f x ∂ρ) = ∫ t in V,T ρ t := by
    have hAe : ∀ᵐ x ∂ρ.restrict I, x ∈ I := ae_restrict_mem measurableSet_Ioc
    have hFI : IntegrableOn f I ρ := (integrable_const (f b)).mono' hf.aestronglyMeasurable
      (hAe.mono fun x hx => (Real.norm_of_nonneg (hBounds x hx).1).trans_le (hBounds x hx).2)
    rw [hFI.integral_eq_integral_meas_lt (hAe.mono fun x hx => (hBounds x hx).1)]
    change (∫ t in Ioi (0:ℝ),T ρ t) = ∫ t in V,T ρ t
    rw [← integral_indicator measurableSet_Ioi,← integral_indicator measurableSet_Ioc]
    apply integral_congr_ae
    filter_upwards with t
    by_cases ht : 0 < t
    · rw [indicator_of_mem (show t ∈ Ioi (0:ℝ) from ht)]
      by_cases hb : t ≤ f b
      · rw [indicator_of_mem (show t ∈ V from ⟨ht,hb⟩)]
      · rw [indicator_of_notMem (show t ∉ V from fun h => hb h.2)]
        unfold T
        rw [measureReal_restrict_apply (measurableSet_lt measurable_const hf)]
        have hEmpty : {x | t < f x} ∩ I = ∅ := by
          ext x
          exact iff_false_intro (fun h => hb ((show t < f x from h.1).le.trans (hBounds x h.2).2))
        rw [hEmpty,measureReal_empty]
    · rw [indicator_of_notMem (show t ∉ Ioi 0 from ht),
        indicator_of_notMem (show t ∉ V from fun h => ht h.1)]
  rw [hCake ν,hCake μ,← integral_sub (hTI ν) (hTI μ)]
  apply abs_integral_le_integral_abs.trans
  have hDiff : ∀ᵐ t ∂volume.restrict V, |T ν t-T μ t| ≤ e := by
    filter_upwards [ae_restrict_mem (μ := volume) (show MeasurableSet V from measurableSet_Ioc)] with t ht
    obtain ⟨u,hu,hEq⟩ := monotone_interval_strict_superlevel hab f hc hm
      (show f a ≤ t by rw [hFa]; exact ht.1.le) ht.2
    unfold T
    rw [measureReal_restrict_apply (measurableSet_lt measurable_const hf),hEq,
      measureReal_restrict_apply (measurableSet_lt measurable_const hf),hEq]
    exact hCDF u hu
  have h := integral_mono_ae ((hTI ν).sub (hTI μ)).abs (integrable_const e) hDiff
  change (∫ t in V, |T ν t-T μ t|) ≤ _ at h
  apply h.trans_eq
  rw [setIntegral_const,smul_eq_mul,measureReal_def,Real.volume_Ioc,sub_zero,ENNReal.toReal_ofReal hFb,mul_comm]

theorem lipschitz_interval_integral_discrepancy (μ ν : Measure ℝ)
    [IsFiniteMeasure μ] [IsFiniteMeasure ν] {a b e : ℝ} (hab : a ≤ b)
    (hCDF : ∀ u ∈ Icc a b, |ν.real (Ioc u b)-μ.real (Ioc u b)| ≤ e)
    (f : ℝ → ℝ) (hf : Continuous f) {L : ℝ} (hL : 0 ≤ L)
    (hLip : ∀ x ∈ Icc a b, ∀ y ∈ Icc a b, |f x-f y| ≤ L*|x-y|) :
    |(∫ x in Ioc a b,f x ∂ν)-(∫ x in Ioc a b,f x ∂μ)| ≤ e*(|f a|+3*L*(b-a)) := by
  let I := Ioc a b
  let F (x : ℝ) := f x-f a+L*(x-a)
  let G (x : ℝ) := L*(x-a)
  have hF : Continuous F := (hf.sub continuous_const).add ((continuous_id.sub continuous_const).const_mul _)
  have hG : Continuous G := (continuous_id.sub continuous_const).const_mul _
  have hFa : F a = 0 := by unfold F; ring
  have hGa : G a = 0 := by unfold G; ring
  have hFmon : MonotoneOn F (Icc a b) := by
    intro x hx y hy hxy
    have h := (le_abs_self _).trans (hLip x hx y hy)
    rw [abs_of_nonpos (sub_nonpos.mpr hxy)] at h
    unfold F
    linarith only [h]
  have hGmon : MonotoneOn G (Icc a b) := fun _ _ _ _ hxy =>
    mul_le_mul_of_nonneg_left (sub_le_sub_right hxy _) hL
  have h1 := monotone_interval_integral_discrepancy μ ν hab hCDF F hF hFmon hFa
  have h2 := monotone_interval_integral_discrepancy μ ν hab hCDF G hG hGmon hGa
  have ha : a ∈ Icc a b := ⟨le_rfl,hab⟩
  have hb : b ∈ Icc a b := ⟨hab,le_rfl⟩
  have h3 := hCDF a ha
  have he : 0 ≤ e := (abs_nonneg _).trans h3
  have hI (ρ : Measure ℝ) [IsFiniteMeasure ρ] (q : ℝ → ℝ) (hq : Continuous q) :
      IntegrableOn q I ρ := by
    obtain ⟨C,hC⟩ := (isCompact_Icc : IsCompact (Icc a b)).exists_bound_of_continuousOn hq.continuousOn
    apply (integrable_const C).mono' hq.measurable.aestronglyMeasurable
    exact (ae_restrict_mem (μ := ρ) (show MeasurableSet I from measurableSet_Ioc)).mono
      fun x hx => hC x ⟨hx.1.le,hx.2⟩
  have hEq (ρ : Measure ℝ) [IsFiniteMeasure ρ] :
      (∫ x in I,f x ∂ρ) = ρ.real I*f a+(∫ x in I,F x ∂ρ)-(∫ x in I,G x ∂ρ) := by
    have hh : f = fun x => f a+F x-G x := funext fun x => by unfold F G; ring
    conv_lhs => rw [hh]
    rw [integral_sub (f := fun x => f a+F x) (g := G)
      ((integrable_const (f a)).add (hI ρ F hF)) (hI ρ G hG),
      integral_add (f := fun _ => f a) (g := F) (integrable_const (f a)) (hI ρ F hF),
      setIntegral_const,smul_eq_mul]
  change |(∫ x in I,f x ∂ν)-(∫ x in I,f x ∂μ)| ≤ _
  rw [hEq ν,hEq μ]
  let Δ := (ν.real I-μ.real I)*f a
  let dF := (∫ x in I,F x ∂ν)-(∫ x in I,F x ∂μ)
  let dG := (∫ x in I,G x ∂ν)-(∫ x in I,G x ∂μ)
  have hDiff : ν.real I*f a+(∫ x in I,F x ∂ν)-(∫ x in I,G x ∂ν)-
      (μ.real I*f a+(∫ x in I,F x ∂μ)-(∫ x in I,G x ∂μ)) = Δ+dF-dG := by
    unfold Δ dF dG
    ring
  rw [hDiff]
  have hΔ : |Δ| ≤ e*|f a| := by
    unfold Δ
    rw [abs_mul]
    exact mul_le_mul_of_nonneg_right h3 (abs_nonneg _)
  have hB := (le_abs_self _).trans (hLip b hb a ha)
  rw [abs_of_nonneg (sub_nonneg.mpr hab)] at hB
  have hEnd : F b+G b ≤ 3*L*(b-a) := by unfold F G; linarith only [hB]
  calc
    _ ≤ |Δ+dF|+|dG| := abs_sub _ _
    _ ≤ |Δ|+|dF|+|dG| := add_le_add_left (abs_add_le _ _) _
    _ ≤ e*|f a|+e*F b+e*G b := add_le_add (add_le_add hΔ h1) h2
    _ = e*(|f a|+(F b+G b)) := by ring
    _ ≤ _ := mul_le_mul_of_nonneg_left (add_le_add_right hEnd _) he


end
end NeuralGeneralization.Agnostic
