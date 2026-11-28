import NeuralGeneralization.AgnosticEntropy
import NeuralGeneralization.BatchTwoGaussianNormMoments
import NeuralGeneralization.GaussianProductDensity
import NeuralGeneralization.GaussianModelRate

/-! Exact exponential moments and changes of variance for the independent
Gaussian parameter law of the agnostic manuscripts. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped NNReal ENNReal BigOperators

noncomputable section

variable {I : Type*} [Fintype I]

def isotropic (v : ℝ≥0) : Measure (I → ℝ) :=
  Measure.pi (fun _ : I => gaussianReal 0 v)

instance isotropic_probability (v : ℝ≥0) : IsProbabilityMeasure (isotropic (I := I) v) := by
  unfold isotropic
  infer_instance

def squareEnergy (w : I → ℝ) : ℝ := ∑ i, (w i)^2

theorem squareEnergy_continuous : Continuous (squareEnergy (I := I)) := by
  unfold squareEnergy
  fun_prop

theorem squareEnergy_nonneg (w : I → ℝ) : 0 ≤ squareEnergy w :=
  Finset.sum_nonneg fun _ _ => sq_nonneg _

theorem isotropic_density (v : ℝ≥0) (x : I → ℝ) :
    GaussianProductDensity.density v x =
      (Real.sqrt (2*Real.pi*(v:ℝ)))⁻¹ ^ Fintype.card I *
      Real.exp (-squareEnergy x/(2*v)) := by
  simp only [GaussianProductDensity.density, gaussianPDFReal_def, sub_zero]
  rw [Finset.prod_mul_distrib, Finset.prod_const, Finset.card_univ, ← Real.exp_sum]
  rw [← Finset.sum_div, Finset.sum_neg_distrib, squareEnergy]

theorem isotropic_quadratic_mgf (v : ℝ≥0) (s : ℝ) (hs : 0 < 1-2*s*(v:ℝ)) :
    Integrable (fun w : I → ℝ => Real.exp (s*squareEnergy w)) (isotropic v) ∧
    (∫ w : I → ℝ, Real.exp (s*squareEnergy w) ∂isotropic v) =
      (Real.sqrt (1-2*s*(v:ℝ)))⁻¹ ^ Fintype.card I :=
  ⟨GaussianNormMoments.gaussian_norm_square_mgf_integrable v s hs,
   GaussianNormMoments.gaussian_norm_square_mgf v s hs⟩

theorem isotropic_quarter_log_mgf (v : ℝ≥0) (hv : 0 < (v:ℝ)) :
    Integrable (fun w : I → ℝ => Real.exp (squareEnergy w/(4*v))) (isotropic v) ∧
    Real.log (∫ w : I → ℝ, Real.exp (squareEnergy w/(4*v)) ∂isotropic v) =
      (Fintype.card I : ℝ)*Real.log 2/2 := by
  have ht : 1-2*(1/(4*(v:ℝ)))*(v:ℝ) = 1/2 := by field_simp; ring
  have h := isotropic_quadratic_mgf (I := I) v (1/(4*(v:ℝ))) (by rw [ht]; norm_num)
  have heq (w : I → ℝ) : 1/(4*(v:ℝ))*squareEnergy w = squareEnergy w/(4*v) := by ring
  simp_rw [heq] at h
  refine ⟨h.1, ?_⟩
  rw [h.2, ht, Real.log_pow, Real.log_inv, Real.log_sqrt (by norm_num : (0:ℝ) ≤ 1/2),
    one_div, Real.log_inv]
  ring

theorem isotropic_power_bound (v : ℝ≥0) (k : ℕ) (hk : 0 < k) :
    Integrable (fun w : I → ℝ => (squareEnergy w)^k) (isotropic v) ∧
    (∫ w : I → ℝ, (squareEnergy w)^k ∂isotropic v) ≤
      ((v:ℝ)*(Fintype.card I + 2*k))^k :=
  GaussianNormMoments.gaussian_norm_power_bound v k hk

theorem isotropic_open_mass_pos (v : ℝ≥0) (hv : 0 < (v:ℝ))
    (S : Set (I → ℝ)) (hS : IsOpen S) (hne : S.Nonempty) :
    0 < (isotropic v).real S := by
  have hv' : v ≠ 0 := by exact_mod_cast hv.ne'
  have hLeb : 0 < (volume : Measure (I → ℝ)) S := hS.measure_pos volume hne
  have hZ : 0 < isotropic v S := by
    apply lt_of_le_of_ne bot_le
    intro hz
    have hAC : (volume : Measure (I → ℝ)) ≪ isotropic v := by
      unfold isotropic
      rw [GaussianProductDensity.gaussianPi_eq_withDensity v hv']
      apply withDensity_absolutelyContinuous'
      · exact (GaussianProductDensity.measurable_density v).ennreal_ofReal.aemeasurable
      · exact Eventually.of_forall fun w => by
          rw [isotropic_density]
          exact (ENNReal.ofReal_pos.mpr (by positivity)).ne'
    exact hLeb.ne' (hAC hz.symm)
  exact ENNReal.toReal_pos hZ.ne' (measure_ne_top _ _)

theorem isotropic_change_variance (v w : ℝ≥0)
    (hv : 0 < (v:ℝ)) (hw : 0 < (w:ℝ)) :
    let a := 1/(2*(v:ℝ))-1/(2*(w:ℝ))
    (isotropic (I := I) v).tilted (fun x => a*squareEnergy x) = isotropic w := by
  intro a
  have hv' : v ≠ 0 := by exact_mod_cast hv.ne'
  have hw' : w ≠ 0 := by exact_mod_cast hw.ne'
  have ha : 1-2*a*(v:ℝ) = (v:ℝ)/w := by
    dsimp [a]
    field_simp [hv.ne', hw.ne']
    ring
  let Z := ∫ x : I → ℝ, Real.exp (a*squareEnergy x) ∂isotropic v
  have hZ : Z = (Real.sqrt ((v:ℝ)/w))⁻¹ ^ Fintype.card I := by
    exact ((isotropic_quadratic_mgf (I := I) v a (by rw [ha]; positivity)).2).trans
      (by rw [ha])
  have hD (x : I → ℝ) :
      GaussianProductDensity.density v x * (Real.exp (a*squareEnergy x)/Z) =
        GaussianProductDensity.density w x := by
    rw [isotropic_density, isotropic_density]
    let C := (Real.sqrt (2*Real.pi*(v:ℝ)))⁻¹ ^ Fintype.card I
    have he : -squareEnergy x/(2*v) + a*squareEnergy x = -squareEnergy x/(2*w) := by
      dsimp [a]
      ring
    have hC : C/Z = (Real.sqrt (2*Real.pi*(w:ℝ)))⁻¹ ^ Fintype.card I := by
      dsimp [C]
      rw [hZ, ← div_pow, inv_div_inv, ← Real.sqrt_div (div_nonneg hv.le hw.le),
        ← Real.sqrt_inv]
      congr 2
      field_simp
    calc
      _ = C/Z * (Real.exp (-squareEnergy x/(2*v)) * Real.exp (a*squareEnergy x)) := by
        dsimp [C]
        ring
      _ = _ := by rw [← Real.exp_add, he, hC]
  change (isotropic v).withDensity (fun x : I → ℝ => ENNReal.ofReal (Real.exp (a*squareEnergy x)/Z)) =
    isotropic w
  unfold isotropic
  rw [GaussianProductDensity.gaussianPi_eq_withDensity v hv',
    GaussianProductDensity.gaussianPi_eq_withDensity w hw',
    ← withDensity_mul (volume : Measure (I → ℝ)) (GaussianProductDensity.measurable_density v).ennreal_ofReal
      (by exact ((Real.measurable_exp.comp (squareEnergy_continuous.measurable.const_mul a)).div_const Z).ennreal_ofReal)]
  apply withDensity_congr_ae
  exact Eventually.of_forall fun x => by
    simp only [Pi.mul_apply, ← ENNReal.ofReal_mul (GaussianProductDensity.density_nonneg v x), hD]

/-- The quadratic moment is independent of the physical units of the
first-layer, hidden-layer and readout coefficients. -/
theorem smallPrior_quadratic_energy_mgf {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (s : ℝ) (hs : 0 < 1-2*s*σ^2) :
    Integrable (fun w => Real.exp (s*ConcreteModel.weightedSquaredNorm w))
      (ConcreteModel.smallPrior d N r σ) ∧
    (∫ w, Real.exp (s*ConcreteModel.weightedSquaredNorm w) ∂ConcreteModel.smallPrior d N r σ) =
      (Real.sqrt (1-2*s*σ^2))⁻¹ ^ Fintype.card (ConcreteModel.WeightIndex d N r) := by
  open ConcreteModel in
  rw [← map_isotropic_eq_smallPrior hd hN hσ]
  let v := (σ^2).toNNReal
  have hv : (v:ℝ) = σ^2 := Real.coe_toNNReal _ (sq_nonneg _)
  have h := isotropic_quadratic_mgf (I := ConcreteModel.WeightIndex d N r) v s (by rw [hv]; exact hs)
  rw [hv] at h
  have he (u : ConcreteModel.Weights d N r) :
      ConcreteModel.weightedSquaredNorm (ConcreteModel.unwhiten u) = squareEnergy u :=
    ConcreteModel.weightedSquaredNorm_unwhiten hd hN u
  have hF : Measurable (fun w : ConcreteModel.Weights d N r => Real.exp (s*ConcreteModel.weightedSquaredNorm w)) := by
    unfold ConcreteModel.weightedSquaredNorm
    fun_prop
  have hm := (ConcreteModel.continuous_unwhiten d N r).measurable
  refine ⟨?_,?_⟩
  · apply (integrable_map_measure hF.aestronglyMeasurable hm.aemeasurable).mpr
    change Integrable (fun w : ConcreteModel.Weights d N r =>
      Real.exp (s*ConcreteModel.weightedSquaredNorm (ConcreteModel.unwhiten w))) (isotropic v)
    simpa only [he] using h.1
  · rw [integral_map hm.aemeasurable hF.aestronglyMeasurable]
    simpa only [he, isotropic, v] using h.2

/-- The log moment used in the entropy estimates is exact for the specified
first-layer, hidden-layer and readout variances. -/
theorem smallPrior_quarter_log_mgf {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) :
    Integrable (fun w => Real.exp (ConcreteModel.weightedSquaredNorm w/(4*σ^2)))
      (ConcreteModel.smallPrior d N r σ) ∧
    Real.log (∫ w, Real.exp (ConcreteModel.weightedSquaredNorm w/(4*σ^2))
      ∂ConcreteModel.smallPrior d N r σ) =
      (Fintype.card (ConcreteModel.WeightIndex d N r) : ℝ)*Real.log 2/2 := by
  open ConcreteModel in
  rw [← map_isotropic_eq_smallPrior hd hN hσ]
  have hσ2 : 0 < σ^2 := by positivity
  let v := (σ^2).toNNReal
  have hv : (v:ℝ) = σ^2 := Real.coe_toNNReal _ hσ2.le
  have h := isotropic_quarter_log_mgf (I := ConcreteModel.WeightIndex d N r) v
    (by rw [hv]; positivity)
  rw [hv] at h
  have heq (u : ConcreteModel.Weights d N r) :
      ConcreteModel.weightedSquaredNorm (ConcreteModel.unwhiten u) = squareEnergy u :=
    ConcreteModel.weightedSquaredNorm_unwhiten hd hN u
  have hF : Measurable (fun w : ConcreteModel.Weights d N r =>
      Real.exp (ConcreteModel.weightedSquaredNorm w/(4*σ^2))) := by
    unfold ConcreteModel.weightedSquaredNorm
    fun_prop
  have hm := (ConcreteModel.continuous_unwhiten d N r).measurable
  have hI : Integrable (fun w : ConcreteModel.Weights d N r =>
      Real.exp (ConcreteModel.weightedSquaredNorm w/(4*σ^2))) ((isotropic v).map ConcreteModel.unwhiten) := by
    apply (integrable_map_measure hF.aestronglyMeasurable hm.aemeasurable).mpr
    change Integrable (fun w : ConcreteModel.Weights d N r =>
      Real.exp (ConcreteModel.weightedSquaredNorm (ConcreteModel.unwhiten w)/(4*σ^2))) (isotropic v)
    simpa only [heq] using h.1

  refine ⟨hI, ?_⟩
  rw [integral_map hm.aemeasurable hF.aestronglyMeasurable]
  simpa only [heq, isotropic, v] using h.2

end
end NeuralGeneralization.Agnostic
