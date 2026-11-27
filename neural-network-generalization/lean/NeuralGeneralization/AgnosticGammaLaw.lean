import Mathlib.Probability.Distributions.Gamma
import Mathlib.Probability.Moments.Basic
import Mathlib.MeasureTheory.Integral.Pi
import Mathlib.MeasureTheory.Measure.Tilted

/-! Exact moments and exponential tilting of the gamma gates of the dense raw prior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped BigOperators ENNReal

noncomputable section

private theorem gamma_pdf_integrable {a r : ℝ} (ha : 0 < a) (hr : 0 < r) :
    Integrable (gammaPDFReal a r) volume := by
  letI := isProbabilityMeasure_gammaMeasure ha hr
  have h := (integrable_withDensity_iff (μ := (volume : Measure ℝ))
    (f := gammaPDF a r) (measurable_gammaPDFReal a r).ennreal_ofReal
    (ae_of_all _ fun _ => ENNReal.ofReal_lt_top) (g := fun _ => (1:ℝ))).mp
      (show Integrable (fun _ : ℝ => (1:ℝ)) (gammaMeasure a r) from integrable_const 1)
  simpa only [gammaPDF, ENNReal.toReal_ofReal (gammaPDFReal_nonneg ha hr _), one_mul] using h

private theorem gamma_weighted_integral {a r a' r' : ℝ} (ha : 0 < a) (hr : 0 < r)
    (ha' : 0 < a') (hr' : 0 < r') (F : ℝ → ℝ) (C : ℝ)
    (h : ∀ᵐ x ∂(volume : Measure ℝ), gammaPDFReal a r x*F x = C*gammaPDFReal a' r' x) :
    Integrable F (gammaMeasure a r) ∧ (∫ x, F x ∂gammaMeasure a r) = C := by
  have hpdf (b q : ℝ) : Measurable (gammaPDF b q) := (measurable_gammaPDFReal b q).ennreal_ofReal
  have hfin (b q : ℝ) : ∀ᵐ x ∂(volume : Measure ℝ), gammaPDF b q x < ∞ :=
    ae_of_all _ fun _ => ENNReal.ofReal_lt_top
  have hi := (gamma_pdf_integrable ha' hr').const_mul C
  have hrhs : Integrable (fun x => F x * (gammaPDF a r x).toReal) volume := by
    apply hi.congr
    filter_upwards [h] with x hx
    rw [gammaPDF, ENNReal.toReal_ofReal (gammaPDFReal_nonneg ha hr x), mul_comm (F x)]
    exact hx.symm
  refine ⟨(integrable_withDensity_iff (hpdf a r) (hfin a r)).mpr hrhs, ?_⟩
  have hC : (∫ x, gammaPDFReal a' r' x) = 1 := by
    letI := isProbabilityMeasure_gammaMeasure ha' hr'
    have hI := integral_withDensity_eq_integral_toReal_smul (μ := (volume : Measure ℝ))
      (hpdf a' r') (hfin a' r') (fun _ => (1:ℝ))
    change (∫ _ : ℝ, (1:ℝ) ∂gammaMeasure a' r') = _ at hI
    simpa only [gammaPDF, ENNReal.toReal_ofReal (gammaPDFReal_nonneg ha' hr' _), smul_eq_mul,
      mul_one, integral_const, probReal_univ, one_smul] using hI.symm
  rw [gammaMeasure, integral_withDensity_eq_integral_toReal_smul (hpdf a r) (hfin a r)]
  simp only [gammaPDF, ENNReal.toReal_ofReal (gammaPDFReal_nonneg ha hr _), smul_eq_mul]
  rw [integral_congr_ae h, integral_const_mul, hC, mul_one]


private theorem gammaGate_density_exp {a r t : ℝ} (ha : 0 < a) (hr : 0 < r) (ht : t < r) (x : ℝ) :
    gammaPDFReal a r x*Real.exp (t*x) = (r/(r-t))^a*gammaPDFReal a (r-t) x := by
  have hrt := sub_pos.mpr ht
  by_cases hx : 0 ≤ x
  · simp only [gammaPDFReal, if_pos hx]
    rw [mul_assoc (r^a / Real.Gamma a * x^(a-1)), ← Real.exp_add,
      show -(r*x)+t*x= -((r-t)*x) by ring, Real.div_rpow hr.le hrt.le]
    field_simp [Real.Gamma_pos_of_pos ha |>.ne', Real.rpow_pos_of_pos hrt a |>.ne']
  · simp [gammaPDFReal, hx]

/-- The gamma gate's exact moment generating function on the full finite
side of its rate threshold. -/
theorem gammaGate_mgf {a r t : ℝ} (ha : 0 < a) (hr : 0 < r) (ht : t < r) :
    Integrable (fun x => Real.exp (t*x)) (gammaMeasure a r) ∧
    (∫ x, Real.exp (t*x) ∂gammaMeasure a r) = (r/(r-t))^a :=
  gamma_weighted_integral ha hr ha (sub_pos.mpr ht) _ _ (ae_of_all _ (gammaGate_density_exp ha hr ht))

/-- Exponential tilting changes the rate while preserving the shape. -/
theorem gammaGate_tilted {a r t : ℝ} (ha : 0 < a) (hr : 0 < r) (ht : t < r) :
    (gammaMeasure a r).tilted (fun x => t*x) = gammaMeasure a (r-t) := by
  let C := (r/(r-t))^a
  have hC : 0 < C := by dsimp [C]; positivity
  change (volume.withDensity (gammaPDF a r)).withDensity
    (fun x => ENNReal.ofReal (Real.exp (t*x)/(∫ y, Real.exp (t*y) ∂gammaMeasure a r))) =
      volume.withDensity (gammaPDF a (r-t))
  rw [(gammaGate_mgf ha hr ht).2]
  have hD : Measurable (gammaPDF a r) := (measurable_gammaPDFReal a r).ennreal_ofReal
  have hW : Measurable (fun x : ℝ => ENNReal.ofReal (Real.exp (t*x)/(r/(r-t))^a)) :=
    ((Real.measurable_exp.comp (measurable_id.const_mul t)).div_const C).ennreal_ofReal
  rw [← withDensity_mul _ hD hW]
  congr 1
  funext x
  simp only [Pi.mul_apply, gammaPDF]
  rw [← ENNReal.ofReal_mul (gammaPDFReal_nonneg ha hr x)]
  congr 1
  rw [← mul_div_assoc, gammaGate_density_exp ha hr ht, mul_div_cancel_left₀ _ hC.ne']

/-- The normalized gamma moment is a ratio of gamma functions, including
the half-integer powers used in the raw supremum argument. -/
theorem gammaGate_rpow_moment {a r k : ℝ} (ha : 0 < a) (hr : 0 < r) (hak : 0 < a+k) :
    Integrable (fun x => x^k) (gammaMeasure a r) ∧
      (∫ x, x^k ∂gammaMeasure a r) = Real.Gamma (a+k)/(Real.Gamma a*r^k) := by
  apply gamma_weighted_integral ha hr hak hr (fun x => x^k) (Real.Gamma (a+k)/(Real.Gamma a*r^k))
  have h0 : ∀ᵐ x : ℝ ∂(volume : Measure ℝ), x ≠ 0 := by
    rw [ae_iff]
    simp
  filter_upwards [h0] with x hx0
  rcases lt_or_gt_of_ne hx0 with hx | hx
  · simp [gammaPDFReal, not_le.mpr hx]
  · simp only [gammaPDFReal, if_pos hx.le]
    calc
      _ = r^a/Real.Gamma a*(x^(a-1)*x^k)*Real.exp (-(r*x)) := by ring
      _ = _ := by
        rw [← Real.rpow_add hx, show a-1+k = a+k-1 by ring, Real.rpow_add hr]
        field_simp [Real.Gamma_pos_of_pos ha |>.ne', Real.Gamma_pos_of_pos hak |>.ne',
          Real.rpow_pos_of_pos hr k |>.ne']

/-- Multiplication by the rate takes an actual gamma variable to unit rate. -/
theorem gammaGate_map_rate {a r : ℝ} (hr : 0 < r) :
    (gammaMeasure a r).map (fun x => r*x) = gammaMeasure a 1 := by
  have hm : Measurable (fun x : ℝ => r*x) := measurable_id.const_mul r
  have hDensity (x : ℝ) : gammaPDF a r x = ENNReal.ofReal r * gammaPDF a 1 (r*x) := by
    rw [gammaPDF, gammaPDF, ← ENNReal.ofReal_mul hr.le]
    congr 1
    by_cases hx : 0 ≤ x
    · simp only [gammaPDFReal, if_pos hx, if_pos (mul_nonneg hr.le hx), Real.one_rpow, one_mul]
      have hpow : r^a = r*r^(a-1) := calc
        _ = r^(1+(a-1)) := congrArg (fun u : ℝ => r^u) (by ring)
        _ = _ := by rw [Real.rpow_add hr, Real.rpow_one]
      rw [Real.mul_rpow hr.le hx, hpow]
      ring
    · have hx' : ¬0 ≤ r*x := not_le.mpr (mul_neg_of_pos_of_neg hr (lt_of_not_ge hx))
      simp [gammaPDFReal, hx, hx']
  apply Measure.ext
  intro S hS
  rw [Measure.map_apply hm hS, gammaMeasure, gammaMeasure, withDensity_apply _ (hm hS),
    withDensity_apply _ hS]
  have hp : Measurable (gammaPDF a 1) := (measurable_gammaPDFReal _ _).ennreal_ofReal
  simp_rw [hDensity]
  have hc : Measurable (fun x : ℝ => gammaPDF a 1 (r*x)) := hp.comp hm
  rw [lintegral_const_mul _ hc, ← setLIntegral_map hS hp hm,
    Real.map_volume_mul_left hr.ne', Measure.restrict_smul, lintegral_smul_measure,
    abs_of_nonneg (inv_nonneg.mpr hr.le), smul_eq_mul, ← mul_assoc,
    ← ENNReal.ofReal_mul hr.le, mul_inv_cancel₀ hr.ne', ENNReal.ofReal_one, one_mul]

/-- At any positive common rate tilt, the normalizing constant of a finite
product of identically shaped gates is the product of the scalar constants. -/
theorem gammaGate_product_mgf {I : Type*} [Fintype I] {a r t : ℝ}
    (ha : 0 < a) (hr : 0 < r) (ht : t < r) :
    Integrable (fun s : I → ℝ => Real.exp (t*∑ i, s i)) (Measure.pi (fun _ : I => gammaMeasure a r)) ∧
      (∫ s : I → ℝ, Real.exp (t*∑ i, s i) ∂Measure.pi fun _ : I => gammaMeasure a r) =
        (r/(r-t))^(a*Fintype.card I) := by
  letI : IsProbabilityMeasure (gammaMeasure a r) := isProbabilityMeasure_gammaMeasure ha hr
  have he (s : I → ℝ) : Real.exp (t*∑ i, s i) = ∏ i, Real.exp (t*s i) := by
    rw [Finset.mul_sum, Real.exp_sum]
  simp_rw [he]
  refine ⟨Integrable.fintype_prod (fun _ => (gammaGate_mgf ha hr ht).1), ?_⟩
  rw [integral_fintype_prod_eq_prod (μ := fun _ : I => gammaMeasure a r)
    (f := fun (_ : I) x => Real.exp (t*x))]
  simp_rw [(gammaGate_mgf ha hr ht).2]
  rw [Finset.prod_const, Finset.card_univ, ← Real.rpow_mul_natCast (by positivity)]

/-- Tilting by the common total changes each rate independently, without
introducing dependence between gates. -/
theorem gammaGate_product_tilted {I : Type*} [Fintype I] {a r t : ℝ}
    (ha : 0 < a) (hr : 0 < r) (ht : t < r) :
    (Measure.pi (fun _ : I => gammaMeasure a r)).tilted (fun s => t*∑ i, s i) =
      Measure.pi (fun _ : I => gammaMeasure a (r-t)) := by
  letI := isProbabilityMeasure_gammaMeasure ha hr
  letI := isProbabilityMeasure_gammaMeasure ha (sub_pos.mpr ht)
  let C := (r/(r-t))^a
  have hC : 0 < C := by dsimp [C]; positivity
  have hZ : (∫ s : I → ℝ, Real.exp (t*∑ i, s i) ∂Measure.pi fun _ : I => gammaMeasure a r) =
      C^Fintype.card I := by
    rw [(gammaGate_product_mgf ha hr ht).2, ← Real.rpow_mul_natCast (by positivity)]
  symm
  apply Measure.pi_eq
  intro S hS
  symm
  rw [tilted_apply_eq_ofReal_integral' _ (MeasurableSet.univ_pi hS), integral_div, hZ]
  have hp (s : I → ℝ) : Real.exp (t*∑ i, s i) = ∏ i, Real.exp (t*s i) := by
    rw [Finset.mul_sum, Real.exp_sum]
  simp_rw [hp]
  rw [Measure.restrict_pi_pi, integral_fintype_prod_eq_prod
    (μ := fun i : I => (gammaMeasure a r).restrict (S i)) (f := fun _ x => Real.exp (t*x))]
  have hi (i : I) : gammaMeasure a (r-t) (S i) =
      ENNReal.ofReal ((∫ x in S i, Real.exp (t*x) ∂gammaMeasure a r)/C) := by
    rw [← gammaGate_tilted ha hr ht, tilted_apply_eq_ofReal_integral' _ (hS i),
      integral_div, (gammaGate_mgf ha hr ht).2]
  simp_rw [hi]
  rw [← ENNReal.ofReal_prod_of_nonneg (fun i _ => div_nonneg (integral_nonneg (fun _ =>
    (Real.exp_pos _).le)) hC.le), Finset.prod_div_distrib, Finset.prod_const, Finset.card_univ]

/-- The common scaling map converts a product of gamma gates to unit rate. -/
theorem gammaGate_product_map_rate {I : Type*} [Fintype I] {a r : ℝ}
    (ha : 0 < a) (hr : 0 < r) :
    (Measure.pi (fun _ : I => gammaMeasure a r)).map (fun s i => r*s i) =
      Measure.pi (fun _ : I => gammaMeasure a 1) := by
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  have hSig : SigmaFinite ((gammaMeasure a r).map (fun x => r*x)) := by
    rw [gammaGate_map_rate hr]
    infer_instance
  rw [Measure.pi_map_pi (f := fun (_ : I) x => r*x) (hμ := fun _ => hSig)
    (fun _ => (measurable_id.const_mul r).aemeasurable)]
  simp_rw [gammaGate_map_rate hr]

/-- A statistic invariant under positive rescaling has identical expectations
under the product gamma laws with different common rates. -/
theorem gammaGate_scale_invariant_integral {I : Type*} [Fintype I] {a r : ℝ}
    (ha : 0 < a) (hr : 0 < r) (F : (I → ℝ) → ℝ) (hF : Measurable F)
    (hscale : ∀ s, F (fun i => r*s i) = F s) :
    (∫ s, F s ∂Measure.pi fun _ : I => gammaMeasure a r) =
      ∫ s, F s ∂Measure.pi fun _ : I => gammaMeasure a 1 := by
  have hm : Measurable (fun (s : I → ℝ) i => r*s i) :=
    measurable_pi_iff.mpr (fun i => (show Measurable (fun s : I → ℝ => s i) from measurable_pi_apply i).const_mul r)
  rw [← gammaGate_product_map_rate ha hr, integral_map hm.aemeasurable hF.aestronglyMeasurable]
  simp_rw [hscale]

end
end NeuralGeneralization.Agnostic
