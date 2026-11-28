import NeuralGeneralization.AgnosticGammaRelativeInterval
import Mathlib.Probability.Moments.ComplexMGF

/-! Independent inactive gamma gates have a gamma total. The moment
calculation identifies the finite law and controls its small-ball cost. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators ENNReal Topology

noncomputable section
set_option maxHeartbeats 3100000
set_option backward.isDefEq.respectTransparency false

private theorem gamma_form_mgf_boundary {Ω : Type*} [MeasurableSpace Ω] (μ : Measure Ω)
    (Z : Ω → ℝ) (hZ : ∀ᵐ z ∂μ, 0 ≤ Z z) {a r t : ℝ} (ha : 0 < a) (hr : 0 < r)
    (h : ∀ u < r, mgf Z μ u = (r/(r-u))^a) (ht : r ≤ t) :
    mgf Z μ t = 0 := by
  by_cases hi : Integrable (fun z => Real.exp (t*Z z)) μ
  · let C := mgf Z μ t
    have hC : 0 ≤ C := integral_nonneg (fun _ => Real.exp_nonneg _)
    let A := (C+1)^(a⁻¹)
    have hA : 0 < A := Real.rpow_pos_of_pos (by linarith only [hC]) _
    let u := r-r/A
    have hu : u < r := sub_lt_self _ (div_pos hr hA)
    have he : r/(r-u) = A := by
      unfold u
      field_simp
      ring
    have heA : A^a = C+1 := by
      unfold A
      rw [← Real.rpow_mul (by linarith only [hC]),inv_mul_cancel₀ ha.ne',Real.rpow_one]
    have hMon : mgf Z μ u ≤ C := integral_mono_of_nonneg
      (ae_of_all _ fun _ => Real.exp_nonneg _) hi (by
        filter_upwards [hZ] with z hz
        exact Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_right (hu.le.trans ht) hz))
    rw [h u hu,he,heA] at hMon
    linarith only [hMon]
  exact integral_undef hi

private theorem gamma_gate_nonnegative_ae (a r : ℝ) : ∀ᵐ z ∂gammaMeasure a r, 0 ≤ z := by
  change gammaMeasure a r {z : ℝ | 0 ≤ z}ᶜ = 0
  rw [show {z : ℝ | 0 ≤ z}ᶜ = Iio 0 by ext z; simp,gammaMeasure,withDensity_apply _ measurableSet_Iio]
  exact lintegral_gammaPDF_of_nonpos le_rfl

theorem gammaGate_sum_map {I : Type*} [Fintype I] [Nonempty I] {a r : ℝ}
    (ha : 0 < a) (hr : 0 < r) :
    (Measure.pi (fun _ : I => gammaMeasure a r)).map (fun s => ∑ i, s i) =
      gammaMeasure (a*Fintype.card I) r := by
  let μ := Measure.pi (fun _ : I => gammaMeasure a r)
  let Z := fun s : I → ℝ => ∑ i, s i
  let A := a*Fintype.card I
  let ν := gammaMeasure A r
  have hA : 0 < A := mul_pos ha (Nat.cast_pos.mpr Fintype.card_pos)
  letI : IsProbabilityMeasure (gammaMeasure a r) := isProbabilityMeasure_gammaMeasure ha hr
  letI : IsProbabilityMeasure μ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure ν := isProbabilityMeasure_gammaMeasure hA hr
  have hZ0 (i : I) : ∀ᵐ s ∂μ, 0 ≤ s i :=
    (measurePreserving_eval (fun _ : I => gammaMeasure a r) i).quasiMeasurePreserving.ae
      (gamma_gate_nonnegative_ae a r)
  have hZ : ∀ᵐ s ∂μ, 0 ≤ Z s := by
    filter_upwards [ae_all_iff.mpr hZ0] with s hs
    exact Finset.sum_nonneg (fun i _ => hs i)
  have hmZ (t : ℝ) (ht : t < r) : mgf Z μ t = (r/(r-t))^A := (gammaGate_product_mgf ha hr ht).2
  have hmν (t : ℝ) (ht : t < r) : mgf id ν t = (r/(r-t))^A := (gammaGate_mgf hA hr ht).2
  have hmgf : mgf Z μ = mgf id ν := by
    funext t
    by_cases ht : t < r
    · exact (hmZ t ht).trans (hmν t ht).symm
    · exact (gamma_form_mgf_boundary μ Z hZ hA hr hmZ (le_of_not_gt ht)).trans
        (gamma_form_mgf_boundary ν id (gamma_gate_nonnegative_ae A r) hA hr hmν (le_of_not_gt ht)).symm
  have hInt : (0:ℝ) ∈ interior (integrableExpSet Z μ) := by
    have hsub : Iio r ⊆ integrableExpSet Z μ := fun t ht => (gammaGate_product_mgf ha hr ht).1
    exact interior_mono hsub (by rw [isOpen_Iio.interior_eq]; exact hr)
  have hMe : Measurable Z := Finset.measurable_sum _ (fun i _ => measurable_pi_apply i)
  change μ.map Z = ν
  apply Measure.ext_of_charFun
  funext t
  have ht : (↑t*(Complex.I:ℂ)).re = 0 := by simp [Complex.mul_re]
  have hMem : (t:ℂ)*Complex.I ∈ {z : ℂ | z.re ∈ interior (integrableExpSet Z μ)} := by
    rw [mem_setOf_eq,ht]
    exact hInt
  have hEq := eqOn_complexMGF_of_mgf hmgf hMem
  rw [complexMGF_mul_I hMe.aemeasurable,complexMGF_id_mul_I] at hEq
  exact hEq

end
end NeuralGeneralization.Agnostic
