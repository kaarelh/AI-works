import NeuralGeneralization.AgnosticGammaLaw
import Mathlib.Probability.Moments.MGFAnalytic

/-! Moment factorization between the total gamma mass and statistics that
only depend on the gates through their normalized allocation. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped BigOperators ENNReal Topology

noncomputable section

/-- Any bounded, nonnegative statistic invariant under a common positive
rescaling factors from every integer moment of the total gamma mass. -/
theorem gammaGate_scale_invariant_sum_moment {I : Type*} [Fintype I] [Nonempty I]
    {a : ℝ} (ha : 0 < a) (F : (I → ℝ) → ℝ) (hF : Measurable F)
    (hF0 : ∀ s, 0 ≤ F s) {B : ℝ} (hB : ∀ s, F s ≤ B)
    (hscale : ∀ c : ℝ, 0 < c → ∀ s, F (fun i => c*s i) = F s) (k : ℕ) :
    let μ := Measure.pi (fun _ : I => gammaMeasure a 1)
    (∫ s, F s*(∑ i, s i)^k ∂μ) = (∫ s, F s ∂μ)*
      (Real.Gamma (a*Fintype.card I+k)/Real.Gamma (a*Fintype.card I)) := by
  intro μ
  let U := fun s : I → ℝ => ∑ i, s i
  let V := a*Fintype.card I
  have hV : 0 < V := mul_pos ha (Nat.cast_pos.mpr Fintype.card_pos)
  let ν := μ.withDensity (fun s => ENNReal.ofReal (F s))
  let η := gammaMeasure V 1
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  letI : IsProbabilityMeasure μ := by dsimp [μ]; infer_instance
  letI : IsProbabilityMeasure η := isProbabilityMeasure_gammaMeasure hV (by norm_num)
  have hνlt : ∀ᵐ s ∂μ, ENNReal.ofReal (F s) < ∞ := ae_of_all _ fun _ => ENNReal.ofReal_lt_top
  letI : IsFiniteMeasure ν := isFiniteMeasure_withDensity (ne_of_lt (calc
    (∫⁻ s, ENNReal.ofReal (F s) ∂μ) ≤ ∫⁻ _ : I → ℝ, ENNReal.ofReal B ∂μ :=
      lintegral_mono fun s => ENNReal.ofReal_le_ofReal (hB s)
    _ = ENNReal.ofReal B := by simp
    _ < ∞ := ENNReal.ofReal_lt_top))
  have hνI (t : ℝ) (ht : t < 1) : Integrable (fun s => Real.exp (t*U s)) ν := by
    apply (integrable_withDensity_iff hF.ennreal_ofReal hνlt).mpr
    simp_rw [ENNReal.toReal_ofReal (hF0 _)]
    have hμI := (gammaGate_product_mgf (I := I) ha (by norm_num : (0:ℝ) < 1) ht).1
    have hmeas : Measurable (fun s : I → ℝ => Real.exp (t*U s)) :=
      Real.measurable_exp.comp ((Finset.measurable_sum _ (fun i _ => measurable_pi_apply i)).const_mul t)
    apply (hμI.const_mul B).mono' (hmeas.mul hF).aestronglyMeasurable
    exact ae_of_all _ fun s => by
      change ‖Real.exp (t*U s)*F s‖ ≤ B*Real.exp (t*U s)
      rw [Real.norm_eq_abs, abs_of_nonneg (mul_nonneg (Real.exp_pos _).le (hF0 s)), mul_comm B]
      exact mul_le_mul_of_nonneg_left (hB s) (Real.exp_pos _).le
  have hνN : (0:ℝ) ∈ interior (integrableExpSet U ν) := by
    have h : Iio (1:ℝ) ⊆ integrableExpSet U ν := fun t ht => hνI t ht
    exact interior_mono h (by rw [isOpen_Iio.interior_eq]; norm_num)
  have hηN : (0:ℝ) ∈ interior (integrableExpSet id η) := by
    have h : Iio (1:ℝ) ⊆ integrableExpSet id η :=
      fun t ht => (gammaGate_mgf hV (by norm_num : (0:ℝ) < 1) ht).1
    exact interior_mono h (by rw [isOpen_Iio.interior_eq]; norm_num)
  let C := ∫ s, F s ∂μ
  have hMGF : mgf U ν =ᶠ[𝓝 0] (fun t => C*mgf id η t) := by
    filter_upwards [Iio_mem_nhds (show (0:ℝ) < 1 by norm_num)] with t ht
    let Z := ∫ s, Real.exp (t*U s) ∂μ
    have ht' : t < 1 := ht
    have hc := (gammaGate_product_mgf (I := I) ha (by norm_num : (0:ℝ) < 1) ht').2
    have hZ : 0 < Z := by change 0 < ∫ s : I → ℝ, Real.exp (t*∑ i, s i) ∂μ; rw [hc]; positivity
    have hZη : Z = mgf id η t := hc.trans
      ((gammaGate_mgf hV (by norm_num : (0:ℝ) < 1) ht').2).symm
    have hi : (∫ s, F s ∂μ.tilted (fun s => t*U s)) = C := by
      change (∫ s, F s ∂(Measure.pi (fun _ : I => gammaMeasure a 1)).tilted (fun s => t*∑ i, s i)) = C
      rw [gammaGate_product_tilted ha (by norm_num) ht']
      exact gammaGate_scale_invariant_integral ha (sub_pos.mpr ht') F hF
        (hscale (1-t) (sub_pos.mpr ht'))
    rw [integral_tilted] at hi
    simp only [smul_eq_mul] at hi
    have hsplit (s : I → ℝ) : Real.exp (t*U s)/Z*F s = (Real.exp (t*U s)*F s)/Z := by ring
    change (∫ s, Real.exp (t*U s)/Z*F s ∂μ) = C at hi
    simp_rw [hsplit, integral_div] at hi
    rw [mgf, show ν = μ.withDensity (fun s => ENNReal.ofReal (F s)) from rfl,
      integral_withDensity_eq_integral_toReal_smul hF.ennreal_ofReal hνlt, ← hZη]
    simp only [ENNReal.toReal_ofReal (hF0 _), smul_eq_mul]
    simp_rw [mul_comm (F _)]
    exact (div_eq_iff hZ.ne').mp hi
  have hνm := iteratedDeriv_mgf_zero hνN k
  change iteratedDeriv k (mgf U ν) 0 = ∫ s, (U s)^k ∂ν at hνm
  have hηm := iteratedDeriv_mgf_zero hηN k
  change iteratedDeriv k (mgf id η) 0 = ∫ x : ℝ, x^k ∂η at hηm
  have hm : (∫ s, (U s)^k ∂ν) = C*(∫ x : ℝ, x^k ∂η) := by
    rw [← hνm, hMGF.iteratedDeriv_eq k, iteratedDeriv_const_mul_field, hηm]
  rw [show ν = μ.withDensity (fun s => ENNReal.ofReal (F s)) from rfl,
    integral_withDensity_eq_integral_toReal_smul hF.ennreal_ofReal hνlt] at hm
  simp only [ENNReal.toReal_ofReal (hF0 _), smul_eq_mul] at hm
  have hMoment := (gammaGate_rpow_moment hV (by norm_num : (0:ℝ) < 1)
    (k := (k:ℝ)) (by positivity)).2
  rw [Real.one_rpow, mul_one] at hMoment
  simp only [Real.rpow_natCast] at hMoment
  rw [show (∫ x : ℝ, x^k ∂η) = _ from hMoment] at hm
  exact hm

end
end NeuralGeneralization.Agnostic
