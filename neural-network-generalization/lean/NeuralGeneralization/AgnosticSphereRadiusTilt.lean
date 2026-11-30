import NeuralGeneralization.AgnosticSphereCoordinateChange
import NeuralGeneralization.GaussianProductDensity

/-! The remaining Gaussian radius under the tilt induced by a fixed
normalized first coordinate. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuousSphere
open GaussianConeRadial GaussianProductDensity
open scoped ENNReal NNReal

noncomputable section
set_option maxHeartbeats 6100000
set_option backward.isDefEq.respectTransparency false

theorem sphere_radius_smul {n : ℕ} {a : ℝ} (ha : 0 ≤ a) (x : Fin n → ℝ) :
    radius (a • x) = a*radius x := by
  unfold radius
  rw [squaredRadius_smul,Real.sqrt_mul (sq_nonneg a),Real.sqrt_sq_eq_abs,abs_of_nonneg ha]

theorem sphere_coordinate_tilt_integrable (n : ℕ) (t : ℝ) :
    Integrable (fun x : Fin n → ℝ => radius x*Real.exp (-(sphereCoordinateInverse (radius x) t)^2/2))
      (coordinateGaussian n) := by
  have hMe : Measurable (fun x : Fin n → ℝ => radius x*Real.exp (-(sphereCoordinateInverse (radius x) t)^2/2)) := by
    unfold sphereCoordinateInverse
    exact (measurable_radius n).mul (Real.measurable_exp.comp
      (((((measurable_radius n).mul_const t).div_const _).pow_const 2).neg.div_const 2))
  apply (integrable_radius n).mono' hMe.aestronglyMeasurable
  exact ae_of_all _ fun x => by
    rw [Real.norm_of_nonneg (mul_nonneg (radius_nonneg _) (Real.exp_nonneg _))]
    exact mul_le_of_le_one_right (radius_nonneg _)
      (Real.exp_le_one_iff.mpr (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (sq_nonneg _)) (by norm_num)))

theorem sphere_coordinate_tilt (n : ℕ) {t : ℝ} (ht : t ∈ Ioo (-1:ℝ) 1) :
    (∫ x : Fin n → ℝ, radius x*Real.exp (-(sphereCoordinateInverse (radius x) t)^2/2) ∂coordinateGaussian n) =
      (sphereCoordinateDenominator t)^(n+1)*(∫ x, radius x ∂coordinateGaussian n) := by
  let α := sphereCoordinateDenominator t
  obtain ⟨hα,_,hα₂⟩ := sphereCoordinateDenominator_properties ht
  have hα' : 0 < α := hα
  have hα₂' : α^2 = 1-t^2 := hα₂
  let k := (Real.sqrt (2*Real.pi))⁻¹^n
  let F (x : Fin n → ℝ) := k*Real.exp (-(radius x)^2/2)*radius x
  have hP (x : Fin n → ℝ) : density 1 x = k*Real.exp (-(radius x)^2/2) := by
    rw [standard_density_eq,Fintype.card_fin,radius_sq]
    rfl
  rw [integral_gaussianPi 1 (by norm_num),integral_gaussianPi 1 (by norm_num)]
  simp_rw [hP]
  change (∫ x, k*Real.exp (-(radius x)^2/2)*
    (radius x*Real.exp (-(sphereCoordinateInverse (radius x) t)^2/2))) =
    α^(n+1)*(∫ x, F x)
  have hF (x : Fin n → ℝ) : k*Real.exp (-(radius x)^2/2)*
      (radius x*Real.exp (-(sphereCoordinateInverse (radius x) t)^2/2)) =
      α*F (α⁻¹ • x) := by
    unfold F
    rw [sphere_radius_smul (inv_nonneg.mpr hα.le)]
    have hE : -(radius x)^2/2 + -(sphereCoordinateInverse (radius x) t)^2/2 =
        -(α⁻¹*radius x)^2/2 := by
      unfold sphereCoordinateInverse
      change -(radius x)^2/2 + -(radius x*t/α)^2/2 = _
      field_simp [hα'.ne']
      nlinarith only [congrArg (fun y => (radius x)^2*y) hα₂',hα₂']
    calc
      _ = k*radius x*Real.exp (-(radius x)^2/2 + -(sphereCoordinateInverse (radius x) t)^2/2) := by
        rw [Real.exp_add]
        ring
      _ = _ := by
        rw [hE]
        calc
          _ = (α*α⁻¹)*(k*Real.exp (-(α⁻¹*radius x)^2/2)*radius x) := by
            rw [mul_inv_cancel₀ hα'.ne',one_mul]
            ring
          _ = _ := by ring
  simp_rw [hF]
  rw [integral_const_mul,Measure.integral_comp_inv_smul_of_nonneg volume F hα'.le,Module.finrank_pi,
    Fintype.card_fin,pow_succ]
  simp only [smul_eq_mul]
  ring

theorem sphere_coordinate_gaussian_lintegral (n : ℕ) {t : ℝ} (ht : t ∈ Ioo (-1:ℝ) 1) :
    (∫⁻ x : Fin n → ℝ, ENNReal.ofReal (sphereCoordinateGaussianDensity (radius x) t) ∂coordinateGaussian n) =
      ENNReal.ofReal (((Real.sqrt (2*Real.pi))⁻¹*(∫ x, radius x ∂coordinateGaussian n)) *
        (sphereCoordinateDenominator t)^(n+1)/(sphereCoordinateDenominator t)^3) := by
  let α := sphereCoordinateDenominator t
  let k := (Real.sqrt (2*Real.pi))⁻¹
  have hα := (sphereCoordinateDenominator_properties ht).1
  have hEq (x : Fin n → ℝ) : sphereCoordinateGaussianDensity (radius x) t =
      (k/α^3)*(radius x*Real.exp (-(sphereCoordinateInverse (radius x) t)^2/2)) := by
    unfold sphereCoordinateGaussianDensity k α
    ring
  simp_rw [hEq]
  rw [← ofReal_integral_eq_lintegral_ofReal ((sphere_coordinate_tilt_integrable n t).const_mul (k/α^3))
    (ae_of_all _ (fun x => by positivity [radius_nonneg x])),integral_const_mul,sphere_coordinate_tilt n ht]
  congr 1
  unfold α k
  ring

end
end NeuralGeneralization.Agnostic
