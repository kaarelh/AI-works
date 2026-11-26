import NeuralGeneralization.AgnosticGaussianEnergy

/-! Relative entropy of the shifted and narrowed Gaussian comparison law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Filter Set
open scoped NNReal ENNReal BigOperators

noncomputable section

variable {I : Type*} [Fintype I]

/-- The comparison law with independent coordinates and a deterministic center. -/
def gaussianComparison (a : I → ℝ) (v : ℝ≥0) : Measure (I → ℝ) :=
  Measure.pi (fun i => gaussianReal (a i) v)

instance gaussianComparison_probability (a : I → ℝ) (v : ℝ≥0) :
    IsProbabilityMeasure (gaussianComparison a v) := by
  unfold gaussianComparison
  infer_instance

private def comparisonDensity (a : I → ℝ) (v : ℝ≥0) (x : I → ℝ) : ℝ :=
  ∏ i, gaussianPDFReal (a i) v (x i)

private theorem comparisonDensity_nonneg (a : I → ℝ) (v : ℝ≥0) (x : I → ℝ) :
    0 ≤ comparisonDensity a v x :=
  Finset.prod_nonneg (fun _ _ => gaussianPDFReal_nonneg _ _ _)

private theorem comparisonDensity_measurable (a : I → ℝ) (v : ℝ≥0) :
    Measurable (comparisonDensity a v) := by
  unfold comparisonDensity
  exact Finset.measurable_prod _ fun i _ =>
    (measurable_gaussianPDFReal (a i) v).comp (measurable_pi_apply i)

private theorem gaussianComparison_withDensity (a : I → ℝ) (v : ℝ≥0) (hv : v ≠ 0) :
    gaussianComparison a v = volume.withDensity (fun x => ENNReal.ofReal (comparisonDensity a v x)) := by
  apply Measure.pi_eq
  intro s hs
  have hI : Integrable (comparisonDensity a v) volume :=
    Integrable.fintype_prod (fun i => integrable_gaussianPDFReal (a i) v)
  rw [withDensity_apply _ (MeasurableSet.univ_pi hs),
    ← ofReal_integral_eq_lintegral_ofReal hI.restrict (ae_of_all _ (comparisonDensity_nonneg a v))]
  change ENNReal.ofReal (∫ x, comparisonDensity a v x
    ∂(Measure.pi fun _ : I => (volume : Measure ℝ)).restrict (Set.univ.pi s)) = _
  rw [Measure.restrict_pi_pi]
  change ENNReal.ofReal (∫ x, ∏ i, gaussianPDFReal (a i) v (x i)
    ∂Measure.pi fun i => (volume : Measure ℝ).restrict (s i)) = _
  rw [integral_fintype_prod_eq_prod]
  simp_rw [gaussianReal_apply_eq_integral _ hv]
  exact ENNReal.ofReal_prod_of_nonneg (fun i hi => integral_nonneg (gaussianPDFReal_nonneg _ _))

private theorem comparisonDensity_eq (a : I → ℝ) (v : ℝ≥0) (x : I → ℝ) :
    comparisonDensity a v x =
      (Real.sqrt (2*Real.pi*(v:ℝ)))⁻¹ ^ Fintype.card I *
      Real.exp (-squareEnergy (x-a)/(2*v)) := by
  simp only [comparisonDensity, gaussianPDFReal_def]
  rw [Finset.prod_mul_distrib, Finset.prod_const, Finset.card_univ, ← Real.exp_sum]
  rw [← Finset.sum_div, Finset.sum_neg_distrib, squareEnergy]
  rfl

private theorem gaussianComparison_square (a b : I → ℝ) (v : ℝ≥0) :
    Integrable (fun x => squareEnergy (x-b)) (gaussianComparison a v) ∧
      (∫ x, squareEnergy (x-b) ∂gaussianComparison a v) =
        squareEnergy (a-b) + Fintype.card I*(v:ℝ) := by
  have hscalar (i : I) :
      Integrable (fun z => (z-b i)^2) (gaussianReal (a i) v) ∧
      (∫ z, (z-b i)^2 ∂gaussianReal (a i) v) = (a i-b i)^2 + v := by
    let μ := gaussianReal (a i) v
    have h₁ : Integrable (fun z : ℝ => z) μ := by
      simpa [μ] using (integrable_pow_of_mem_interior_integrableExpSet
        (μ := gaussianReal (a i) v) (X := fun z : ℝ => z) (by simp) 1)
    have h₂ : Integrable (fun z : ℝ => z^2) μ :=
      integrable_pow_of_mem_interior_integrableExpSet (by simp [μ]) 2
    have hI (c : ℝ) : Integrable (fun z : ℝ => (z-c)^2) μ := by
      have h : (fun z : ℝ => (z-c)^2) = fun z => z^2 - 2*c*z + c^2 := by
        ext z
        ring
      rw [h]
      exact (h₂.sub (h₁.const_mul (2*c))).add (integrable_const (c^2))
    refine ⟨hI _, ?_⟩
    have hcenter : (∫ z, (z-a i)^2 ∂μ) = v := by
      have h := variance_fun_id_gaussianReal (μ := a i) (v := v)
      rw [variance_eq_integral measurable_id'.aemeasurable, integral_id_gaussianReal] at h
      exact h
    have hlinear : Integrable (fun z : ℝ => 2*(a i-b i)*(z-a i)) μ :=
      (h₁.sub (integrable_const (a i))).const_mul _
    have heq : (fun z : ℝ => (z-b i)^2) = fun z =>
        (z-a i)^2 + 2*(a i-b i)*(z-a i) + (a i-b i)^2 := by
      ext z
      ring
    change (∫ z, (z-b i)^2 ∂μ) = _
    rw [heq]
    have hsplit := integral_add ((hI (a i)).add hlinear) (integrable_const ((a i-b i)^2))
    change (∫ z, (z-a i)^2 + 2*(a i-b i)*(z-a i) + (a i-b i)^2 ∂μ) =
      (∫ z, (z-a i)^2 + 2*(a i-b i)*(z-a i) ∂μ) + (∫ _, (a i-b i)^2 ∂μ) at hsplit
    have hsplit' := integral_add (hI (a i)) hlinear
    change (∫ z, (z-a i)^2 + 2*(a i-b i)*(z-a i) ∂μ) =
      (∫ z, (z-a i)^2 ∂μ) + ∫ z, 2*(a i-b i)*(z-a i) ∂μ at hsplit'
    have hsub := integral_sub h₁ (integrable_const (a i))
    change (∫ z, z-a i ∂μ) = (∫ z, z ∂μ) - ∫ _, a i ∂μ at hsub
    rw [hsplit, hsplit', hcenter, integral_const_mul, hsub]
    simp [μ, add_comm]
  have hcoord (i : I) : Integrable (fun x : I → ℝ => (x i-b i)^2) (gaussianComparison a v) :=
    (measurePreserving_eval (fun i => gaussianReal (a i) v) i).integrable_comp_of_integrable
      (hscalar i).1
  change Integrable (fun x => ∑ i, (x i-b i)^2) (gaussianComparison a v) ∧ _
  refine ⟨integrable_finsetSum _ fun i _ => hcoord i, ?_⟩
  change (∫ x, ∑ i, (x i-b i)^2 ∂gaussianComparison a v) = _
  rw [integral_finsetSum _ (fun i _ => hcoord i)]
  have heval (i : I) : (∫ x, (x i-b i)^2 ∂gaussianComparison a v) = (a i-b i)^2 + v := by
    let h := measurePreserving_eval (fun i => gaussianReal (a i) v) i
    change (∫ x, (x i-b i)^2 ∂Measure.pi (fun i => gaussianReal (a i) v)) = _
    rw [← integral_map h.measurable.aemeasurable
      (f := fun z : ℝ => (z-b i)^2) (by fun_prop), h.map_eq]
    exact (hscalar i).2
  simp [heval, Finset.sum_add_distrib, squareEnergy, nsmul_eq_mul]

/-- The log density ratio of the comparison Gaussian relative to the prior. -/
def gaussianComparisonScore (a : I → ℝ) (v s : ℝ≥0) (x : I → ℝ) : ℝ :=
  squareEnergy x/(2*s) - squareEnergy (x-a)/(2*v) -
    (Fintype.card I : ℝ)*Real.log ((v:ℝ)/s)/2

private theorem gaussianComparison_score_withDensity (a : I → ℝ) (v s : ℝ≥0)
    (hv : 0 < (v:ℝ)) (hs : 0 < (s:ℝ)) :
    gaussianComparison a v = (isotropic s).withDensity
      (fun x => ENNReal.ofReal (Real.exp (gaussianComparisonScore a v s x))) := by
  have hv' : v ≠ 0 := by exact_mod_cast hv.ne'
  have hs' : s ≠ 0 := by exact_mod_cast hs.ne'
  rw [gaussianComparison_withDensity a v hv']
  unfold isotropic
  rw [GaussianProductDensity.gaussianPi_eq_withDensity s hs', ← withDensity_mul volume
    (GaussianProductDensity.measurable_density s).ennreal_ofReal (by
      unfold gaussianComparisonScore squareEnergy
      fun_prop)]
  congr 1
  funext x
  rw [Pi.mul_apply, ← ENNReal.ofReal_mul (GaussianProductDensity.density_nonneg s x),
    comparisonDensity_eq, isotropic_density, gaussianComparisonScore]
  have hC : (Real.sqrt (2*Real.pi*(s:ℝ)))⁻¹ ^ Fintype.card I *
        Real.exp (-((Fintype.card I : ℝ)*Real.log ((v:ℝ)/s)/2)) =
      (Real.sqrt (2*Real.pi*(v:ℝ)))⁻¹ ^ Fintype.card I := by
    rw [show -((Fintype.card I : ℝ)*Real.log ((v:ℝ)/s)/2) =
      (Fintype.card I : ℝ)*(-Real.log ((v:ℝ)/s)/2) by ring,
      Real.exp_nat_mul, neg_div,
      ← Real.log_sqrt (by positivity : 0 ≤ (v:ℝ)/s),
      Real.exp_neg, Real.exp_log (by positivity), ← mul_pow,
      ← mul_inv, ← Real.sqrt_mul (by positivity)]
    congr 3
    field_simp
  congr 1
  rw [mul_assoc ((Real.sqrt (2*Real.pi*(s:ℝ)))⁻¹ ^ Fintype.card I), ← Real.exp_add]
  have he : -squareEnergy x/(2*s) + (squareEnergy x/(2*s) - squareEnergy (x-a)/(2*v) -
      (Fintype.card I : ℝ)*Real.log ((v:ℝ)/s)/2) =
      -((Fintype.card I : ℝ)*Real.log ((v:ℝ)/s)/2) + -squareEnergy (x-a)/(2*v) := by ring
  rw [he, Real.exp_add, ← mul_assoc, hC]

/-- Exact KL cost of the finite-dimensional shifted and narrowed Gaussian
used in the Gaussian prior oracles. The divergence is finite. -/
theorem gaussianComparison_kl (a : I → ℝ) (v s : ℝ≥0)
    (hv : 0 < (v:ℝ)) (hs : 0 < (s:ℝ)) :
    klDiv (gaussianComparison a v) (isotropic s) ≠ ∞ ∧
    (klDiv (gaussianComparison a v) (isotropic s)).toReal =
      (squareEnergy a/(s:ℝ) + Fintype.card I*((v:ℝ)/s-1-Real.log ((v:ℝ)/s)))/2 := by
  let ρ := gaussianComparison a v
  let μ := isotropic (I := I) s
  let F := gaussianComparisonScore a v s
  have hF : Measurable F := by
    unfold F gaussianComparisonScore squareEnergy
    fun_prop
  have hd : ρ = μ.withDensity (fun x => ENNReal.ofReal (Real.exp (F x))) :=
    gaussianComparison_score_withDensity a v s hv hs
  have hAC : ρ ≪ μ := by rw [hd]; exact withDensity_absolutelyContinuous _ _
  have hrn : ρ.rnDeriv μ =ᵐ[μ] fun x => ENNReal.ofReal (Real.exp (F x)) := by
    rw [hd]
    exact Measure.rnDeriv_withDensity _ (Real.measurable_exp.comp hF).ennreal_ofReal
  have hllr : llr ρ μ =ᵐ[ρ] F := by
    filter_upwards [hAC.ae_le hrn] with x hx
    simp [llr, hx, ENNReal.toReal_ofReal (Real.exp_pos _).le]
  have h₀ := gaussianComparison_square a 0 v
  have h₁ := gaussianComparison_square a a v
  have hI₀ : Integrable squareEnergy ρ := by simpa using h₀.1
  have hI : Integrable F ρ := ((hI₀.div_const _).sub (h₁.1.div_const _)).sub (integrable_const _)
  have hllrI : Integrable (llr ρ μ) ρ := hI.congr hllr.symm
  refine ⟨klDiv_ne_top hAC hllrI, ?_⟩
  have hmean₀ : (∫ x, squareEnergy x ∂ρ) = squareEnergy a + Fintype.card I*(v:ℝ) := by
    simpa using h₀.2
  have hmean₁ : (∫ x, squareEnergy (x-a) ∂ρ) = Fintype.card I*(v:ℝ) := by
    simpa [squareEnergy] using h₁.2
  change (klDiv ρ μ).toReal = _
  rw [toReal_klDiv hAC hllrI, probReal_univ, probReal_univ, add_sub_cancel_right,
    integral_congr_ae hllr]
  have hU := hI₀.div_const (2*(s:ℝ))
  have hV := h₁.1.div_const (2*(v:ℝ))
  let c := (Fintype.card I : ℝ)*Real.log ((v:ℝ)/s)/2
  have hsplit := integral_sub (hU.sub hV) (integrable_const c)
  change (∫ x, F x ∂ρ) =
    (∫ x, squareEnergy x/(2*s) - squareEnergy (x-a)/(2*v) ∂ρ) - ∫ _, c ∂ρ at hsplit
  have hsplit' := integral_sub hU hV
  change (∫ x, squareEnergy x/(2*s) - squareEnergy (x-a)/(2*v) ∂ρ) =
    (∫ x, squareEnergy x/(2*s) ∂ρ) - ∫ x, squareEnergy (x-a)/(2*v) ∂ρ at hsplit'
  rw [hsplit, hsplit', integral_div, integral_div, hmean₀, hmean₁, integral_const,
    probReal_univ, one_smul]
  dsimp [c]
  field_simp [hv.ne', hs.ne']
  ring

/-- A Gaussian comparison with standard deviation reduced by `r` pays the
center's energy plus the logarithmic volume penalty in the finite ReLU
and adaptive calibration arguments. -/
theorem gaussianComparison_shrink_kl {a : I → ℝ} {s : ℝ≥0} (hs : 0 < (s:ℝ))
    {r : ℝ≥0} (hr : 0 < (r:ℝ)) (hr₁ : (r:ℝ) ≤ 1) :
    let ρ := gaussianComparison a (r^2*s)
    klDiv ρ (isotropic s) ≠ ∞ ∧
      2*(s:ℝ)*(klDiv ρ (isotropic s)).toReal ≤
        squareEnergy a+2*(s:ℝ)*Fintype.card I*Real.log ((r:ℝ)⁻¹) := by
  intro ρ
  have ht : 0 < (((r^2*s : ℝ≥0):ℝ)) := by
    push_cast
    positivity
  obtain ⟨hfin, hkl⟩ := gaussianComparison_kl a (r^2*s) s ht hs
  refine ⟨hfin, ?_⟩
  change 2*(s:ℝ)*(klDiv (gaussianComparison a (r^2*s)) (isotropic s)).toReal ≤ _
  rw [hkl]
  push_cast
  rw [mul_div_cancel_right₀ _ hs.ne', Real.log_pow, Real.log_inv]
  have hsq : (r:ℝ)^2 ≤ 1 := by
    simpa using pow_le_pow_left₀ hr.le hr₁ 2
  have hcard := mul_le_mul_of_nonneg_left (sub_nonpos.mpr hsq)
    (mul_nonneg hs.le (Nat.cast_nonneg (Fintype.card I)))
  have hcenter : (s:ℝ)*(squareEnergy a/s) = squareEnergy a := by field_simp
  nlinarith only [hcenter, hcard]

end
end NeuralGeneralization.Agnostic
